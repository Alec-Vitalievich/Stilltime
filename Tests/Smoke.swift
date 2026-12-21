import SwiftUI
import ScreenSaver

@main
struct Smoke {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let source = root.appendingPathComponent("Stilltime.app/Contents/PlugIns/Stilltime.saver")
        let target = root.appendingPathComponent(".build/Tests/Stilltime.saver")
        let resources = Scene.settings(for: target)
        let coast = try Scene.readImage(root.appendingPathComponent("Assets/Coast.png"))
        var scene = Scene(style: Style(), photo: coast)
        let jpeg = root.appendingPathComponent(".build/Portrait.jpg")
        let encoder = CGImageDestinationCreateWithURL(jpeg as CFURL, "public.jpeg" as CFString, 1, nil)!
        CGImageDestinationAddImage(encoder, coast, [kCGImagePropertyOrientation: 6] as CFDictionary)
        precondition(CGImageDestinationFinalize(encoder))
        let portrait = try Scene.readImage(jpeg)
        precondition(portrait.width == coast.height && portrait.height == coast.width)
        precondition((try? Scene.readImage(root.appendingPathComponent("Tools/App.plist"))) == nil)
        print("PASS oriented JPEG, PNG, unreadable photo")
        let start = Date(timeIntervalSince1970: 0)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        precondition(scene.style.time(start, calendar: calendar) == ("00:00", ""))
        scene.style.military = false
        scene.style.seconds = true
        precondition(scene.style.time(start, calendar: calendar) == ("12:00:00", "AM"))
        precondition(scene.style.time(start + 43265, calendar: calendar) == ("12:01:05", "PM"))
        scene.style.position = 8
        scene.style.face = .serif
        scene.style.fill = false
        let box = CGRect(x: 0, y: 0, width: 100, height: 100)
        let size = CGSize(width: 50, height: 100)
        precondition(scene.style.imageRect(size, in: box) == CGRect(x:25,y:0,width:50,height:100))
        scene.style.clock = false
        try Installer.install(scene, from: source, at: target)
        precondition(FileManager.default.contentsEqual(atPath: source.path, andPath: target.path))
        let legacy = root.appendingPathComponent(".build/Tests/Legacy.saver")
        let legacyData = legacy.appendingPathComponent("Contents/Resources")
        if FileManager.default.fileExists(atPath: legacy.path) { try FileManager.default.removeItem(at: legacy) }
        try FileManager.default.createDirectory(at: legacy.appendingPathComponent("Contents"), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: resources, to: legacyData)
        let saved = try Scene.installed(at: target)
        precondition(saved.style == scene.style && saved.photo.width == coast.width)
        scene.style = Style()
        precondition(scene.style.imageRect(size, in: box) == CGRect(x:-0.0,y:-50,width:100,height:200))
        try Installer.install(scene, from: source, at: target)
        precondition(FileManager.default.contentsEqual(atPath: source.path, andPath: target.path))
        let updated = try Scene.installed(at: target)
        precondition(updated.style == scene.style)
        let migrated = try Scene.installed(at: legacy)
        precondition(migrated.style == saved.style && migrated.style != updated.style)
        do {
            try Installer.install(scene, from: root.appendingPathComponent("missing"), at: target)
            fatalError("Missing template accepted")
        } catch {}
        let preserved = try Scene.load(resources)
        precondition(preserved.style == scene.style)
        print("PASS time, fit/fill, photo and style round trip, replacement and failed update")
        let bundle = Bundle(url: target)!
        try bundle.loadAndReturnError()
        let cls = bundle.principalClass as! ScreenSaverView.Type
        let frame = CGRect(x:0,y:0,width:960,height:600)
        let instance = cls.perform(NSSelectorFromString("alloc")).takeUnretainedValue() as! ScreenSaverView
        // ScreenSaverView's designated initializer isn't required in Swift. Use its Objective-C entry point.
        let selector = NSSelectorFromString("initWithFrame:isPreview:")
        typealias Init = @convention(c) (AnyObject,Selector,NSRect,Bool) -> AnyObject
        let initialize = unsafeBitCast(instance.method(for: selector), to: Init.self)
        let saver = initialize(instance,selector,frame,false) as! ScreenSaverView
        saver.startAnimation()
        saver.animateOneFrame()
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 960, pixelsHigh: 600, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        saver.draw(frame)
        NSGraphicsContext.restoreGraphicsState()
        saver.stopAnimation()
        precondition(bitmap.colorAt(x: 20, y: 20)!.blueComponent > 0.1)
        try bitmap.representation(using: .png, properties: [:])!.write(to: root.appendingPathComponent(".build/Screen.png"))
        print("PASS loaded, started, drew and stopped the signed module")
        func render(_ settings: Style, _ time: Date) -> Data {
            NSGraphicsContext.saveGraphicsState()
            defer { NSGraphicsContext.restoreGraphicsState() }
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
            settings.draw(portrait, in: frame, now: time)
            return bitmap.representation(using: .png, properties: [:])!
        }
        var options = Style()
        options.clock = false
        let baseline = render(options, start)
        precondition(baseline == render(options, start + 3600))
        options.clock = true
        options.size = 0.34
        options.seconds = true
        options.military = false
        var positions = Set<Data>()
        for i in 0..<9 {
            options.position = i
            options.face = Face.allCases[i % Face.allCases.count]
            let first = render(options, start)
            precondition(first != baseline && first != render(options, start + 1))
            positions.insert(first)
        }
        precondition(positions.count == 9)
        print("PASS clock off, seconds tick, all typefaces and positions")
        let view = NSHostingView(rootView: Editor(scene: scene, installed: false))
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: view.fittingSize), styleMask: [.borderless], backing:.buffered, defer:false)
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date()+0.3)
        let shot = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: shot)
        try shot.representation(using: .png, properties: [:])!.write(to: root.appendingPathComponent(".build/Editor.png"))
        print("PASS editor rendered at",view.bounds)
    }
}
