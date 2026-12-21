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
        if let scene = try? Scene.installed(at: destination) {
            return (scene, FileManager.default.fileExists(atPath: destination.path))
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
        var keepBackup = false
        defer { if !keepBackup { try? fm.removeItem(at: staging) } }
        let temp = staging.appendingPathComponent("Stilltime.saver")
        try fm.copyItem(at: source, to: temp)
        // Keep the signed module byte-for-byte intact. Swap the private design
        // directory as a unit and restore it if module installation fails.
        let resources = staging.appendingPathComponent("design")
        try fm.createDirectory(at: resources, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        try JSONEncoder().encode(scene.style).write(to: resources.appendingPathComponent("Style.json"))
        try savePNG(scene.photo, to: resources.appendingPathComponent("Backdrop.png"))
        let data = Scene.settings(for: target)
        let backup = staging.appendingPathComponent("previous")
        let hadDesign = fm.fileExists(atPath: data.path)
        if hadDesign {
            guard try data.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true,
                  fm.fileExists(atPath: data.appendingPathComponent("Style.json").path),
                  fm.fileExists(atPath: data.appendingPathComponent("Backdrop.png").path)
            else { throw Problem("Move the existing .StilltimeData folder aside before installing.") }
            try fm.moveItem(at: data, to: backup)
        }
        do {
            try fm.moveItem(at: resources, to: data)
            if exists {
                _ = try fm.replaceItemAt(target, withItemAt: temp, options: .usingNewMetadataOnly)
            } else {
                try fm.moveItem(at: temp, to: target)
            }
        } catch {
            if !fm.fileExists(atPath: resources.path) { try? fm.moveItem(at: data, to: resources) }
            if hadDesign {
                keepBackup = true
                try fm.moveItem(at: backup, to: data)
                keepBackup = false
            }
            throw error
        }
    }
}
