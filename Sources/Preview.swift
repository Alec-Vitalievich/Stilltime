import SwiftUI

final class CanvasView: NSView {
    var scene: Scene? { didSet { needsDisplay = true } }
    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        scene?.style.draw(scene?.photo, in: bounds)
    }
}

struct Picture: NSViewRepresentable {
    let stamp: Date
    let scene: Scene
    func makeNSView(context: Context) -> CanvasView { CanvasView() }
    func updateNSView(_ view: CanvasView, context: Context) { view.scene = scene }
}

struct LiveView: View {
    let scene: Scene
    var body: some View {
        TimelineView(.periodic(from: Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / 60) * 60), by: scene.style.seconds ? 1 : 60)) { tick in
            Picture(stamp: tick.date, scene: scene)
        }
    }
}

@MainActor
final class FullScreen: NSObject {
    static let shared = FullScreen()
    private var window: NSWindow?
    private var monitor: Any?
    private var start = Date()
    private var saved: NSApplication.PresentationOptions = []

    func show(_ scene: Scene) {
        guard window == nil, let screen = NSApp.keyWindow?.screen ?? NSScreen.main else { return }
        let panel = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        panel.setFrame(screen.frame, display: false)
        panel.isReleasedWhenClosed = false
        panel.backgroundColor = .black
        panel.contentView = NSHostingView(rootView: LiveView(scene: scene).ignoresSafeArea())
        panel.level = .floating
        panel.acceptsMouseMovedEvents = true
        window = panel
        saved = NSApp.presentationOptions
        NSApp.presentationOptions = [.autoHideDock, .autoHideMenuBar]
        panel.orderFrontRegardless()
        NSCursor.setHiddenUntilMouseMoves(true)
        start = Date()
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .mouseMoved, .scrollWheel]) { [weak self] event in
            guard let self else { return event }
            if event.type == .mouseMoved && Date().timeIntervalSince(self.start) < 0.6 { return event }
            self.dismiss()
            return nil
        }
        NotificationCenter.default.addObserver(self, selector: #selector(dismiss),
            name: NSApplication.didResignActiveNotification, object: nil)
    }

    @objc func dismiss() {
        guard let window else { return }
        NotificationCenter.default.removeObserver(self)
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        NSCursor.setHiddenUntilMouseMoves(false)
        window.close()
        self.window = nil
        NSApp.presentationOptions = saved
    }
}
