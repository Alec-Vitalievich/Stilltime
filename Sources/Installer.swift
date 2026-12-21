import AppKit
import UniformTypeIdentifiers

enum Installer {
    static let destination = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Screen Savers/Stilltime.saver", isDirectory: true)
    static let identifier = "local.stilltime.saver"
    static var template: URL { Bundle.main.builtInPlugInsURL!.appendingPathComponent("Stilltime.saver") }

    struct Problem: LocalizedError {
        var errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }

    static func initialScene() throws -> (Scene, Bool) {
        if let scene = try? Scene.load(destination.appendingPathComponent("Contents/Resources")) {
            return (scene, true)
        }
        guard let url = Bundle.main.url(forResource: "Coast", withExtension: "png")
        else { throw Problem("The starter photo is missing. Please rebuild Stilltime.") }
        return (Scene(style: Style(), photo: try Scene.readImage(url)), false)
    }

    static func savePNG(_ photo: CGImage, to url: URL) throws {
        guard let out = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw Problem("Couldn't create the image file.") }
        CGImageDestinationAddImage(out, photo, nil)
        if !CGImageDestinationFinalize(out) { throw Problem("Couldn't save the image. Check available disk space.") }
    }

    static func install(_ scene: Scene, from source: URL = template, at target: URL = destination) throws {
        let fm = FileManager.default
        let parent = target.deletingLastPathComponent()
        try fm.createDirectory(at: parent, withIntermediateDirectories: true)
        let exists = fm.fileExists(atPath: target.path)
        if exists {
            let info = try Data(contentsOf: target.appendingPathComponent("Contents/Info.plist"))
            let plist = try PropertyListSerialization.propertyList(from: info, format: nil) as? [String:Any]
            guard plist?["CFBundleIdentifier"] as? String == identifier,
                  try target.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true
            else { throw Problem("A different Stilltime.saver already exists. Move it out of your Screen Savers folder first.") }
        }

        // Prepare the whole bundle beside its destination, preserving the installed copy on failure.
        let staging = parent.appendingPathComponent(".stilltime-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: staging, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: staging) }
        let temp = staging.appendingPathComponent("Stilltime.saver")
        try fm.copyItem(at: source, to: temp)
        let resources = temp.appendingPathComponent("Contents/Resources")
        try fm.createDirectory(at: resources, withIntermediateDirectories: true)
        try JSONEncoder().encode(scene.style).write(to: resources.appendingPathComponent("Style.json"))
        try savePNG(scene.photo, to: resources.appendingPathComponent("Backdrop.png"))
        try thumbnail(scene, in: resources)
        let sign = Process()
        sign.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        sign.arguments = ["--force", "--sign", "-", "--timestamp=none", temp.path]
        try sign.run()
        sign.waitUntilExit()
        guard sign.terminationStatus == 0 else { throw Problem("macOS couldn't sign the local screen saver.") }
        if exists {
            _ = try fm.replaceItemAt(target, withItemAt: temp, options: .usingNewMetadataOnly)
        } else {
            try fm.moveItem(at: temp, to: target)
        }
    }

    static func thumbnail(_ scene: Scene, in folder: URL) throws {
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 640, pixelsHigh: 400,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        scene.style.draw(scene.photo, in: CGRect(x: 0, y: 0, width: 640, height: 400))
        NSGraphicsContext.restoreGraphicsState()
        if let data = bitmap.tiffRepresentation {
            try data.write(to: folder.appendingPathComponent("thumbnail.tiff"))
        }
    }
}
