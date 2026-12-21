import ScreenSaver

@objc(StilltimeSaverView)
final class StilltimeSaverView: ScreenSaverView {
    private var scene: Scene?
    private var lastTick = -1
    private var resources: URL? { Bundle(for: Self.self).resourceURL }

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        refresh()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        refresh()
    }

    private func refresh() {
        if let resources, let current = try? Scene.load(resources) { scene = current }
        animationTimeInterval = scene?.style.seconds == true ? 0.25 : 1
        lastTick = -1
        needsDisplay = true
    }

    override func startAnimation() {
        refresh()
        super.startAnimation()
    }

    override func stopAnimation() {
        super.stopAnimation()
        if !isPreview { scene = nil }
    }

    override func animateOneFrame() {
        guard let style = scene?.style, style.clock else { return }
        let tick = Int(Date().timeIntervalSince1970) / (style.seconds ? 1 : 60)
        if tick != lastTick {
            lastTick = tick
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        (scene?.style ?? Style()).draw(scene?.photo, in: bounds)
    }
}
