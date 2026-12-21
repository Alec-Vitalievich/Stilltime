import AppKit

func color(_ n: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(n >> 16)/255, green: CGFloat(n >> 8 & 255)/255, blue: CGFloat(n & 255)/255, alpha: 1)
}
for base in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = base * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: rep)!
        NSGraphicsContext.current = context
        let ctx = context.cgContext
        ctx.scaleBy(x: CGFloat(n)/1024, y: CGFloat(n)/1024)
        let tile = NSBezierPath(roundedRect: NSRect(x: 100,y: 100,width: 824,height: 824), xRadius: 190, yRadius: 190)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -CGFloat(n)*0.012), blur: CGFloat(n)*0.025,
                      color: NSColor.black.withAlphaComponent(0.3).cgColor)
        color(0x18274C).setFill()
        tile.fill()
        ctx.restoreGState()
        tile.addClip()
        NSGradient(colors: [0xFFA67C,0xE99AA5,0x747ED9,0x244DAF].map(color))!.draw(in: tile, angle: 90)
        let clock = NSBezierPath(ovalIn: NSRect(x: 243, y: 254, width: 538, height: 538))
        NSColor.white.setStroke()
        clock.lineWidth = 43
        clock.stroke()
        let hands = NSBezierPath()
        hands.move(to: CGPoint(x: 397, y: 594))
        hands.line(to: CGPoint(x: 512, y: 523))
        hands.line(to: CGPoint(x: 639, y: 665))
        hands.lineWidth = 46
        hands.lineCapStyle = .round
        hands.lineJoinStyle = .round
        hands.stroke()
        for (i, tint) in [0x565994,0x3E4883,0x222F65].enumerated() {
            let hill = NSBezierPath()
            hill.move(to: .zero)
            hill.line(to: CGPoint(x:0, y:[290,510,240][i]))
            hill.curve(to: CGPoint(x:1024, y:[570,245,450][i]),
                       controlPoint1: CGPoint(x:450, y:[280,410,190][i]),
                       controlPoint2: CGPoint(x:650, y:[470,200,350][i]))
            hill.line(to: CGPoint(x:1024,y:0))
            hill.close()
            color(tint).setFill()
            hill.fill()
        }
        NSGraphicsContext.current = nil
        let name = "icon_\(base)x\(base)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/Icon.iconset/" + name))
    }
}
