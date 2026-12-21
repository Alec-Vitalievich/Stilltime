import AppKit
import ImageIO

enum Face: String, Codable, CaseIterable {
    case modern = "Modern", serif = "Serif", round = "Round", mono = "Mono"

    func font(_ size: CGFloat) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: self == .round ? .bold : .light)
        switch self {
        case .modern: return base
        case .mono: return .monospacedSystemFont(ofSize: size, weight: .regular)
        case .serif: return NSFont(name: "Baskerville", size: size) ?? base
        case .round:
            guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
            return NSFont(descriptor: descriptor, size: size) ?? base
        }
    }
}

struct Style: Codable, Equatable {
    var clock = true
    var military = true
    var seconds = false
    var date = true
    var face = Face.modern
    var size = 0.22
    var rgb = 0xFFFFFF
    var position = 4
    var fill = true
    var dim = 0.10
    var name = "Pacific dusk"

    static func color(_ value: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((value >> 16) & 255) / 255, green: CGFloat((value >> 8) & 255) / 255,
                blue: CGFloat(value & 255) / 255, alpha: 1)
    }

    func time(_ now: Date, calendar: Calendar = .autoupdatingCurrent) -> (String, String) {
        let h = calendar.component(.hour, from: now)
        let hour = military ? String(format: "%02d", h) : String((h + 11) % 12 + 1)
        let minute = String(format: ":%02d", calendar.component(.minute, from: now))
        let second = seconds ? String(format: ":%02d", calendar.component(.second, from: now)) : ""
        return (hour + minute + second, military ? "" : (h < 12 ? "AM" : "PM"))
    }

    func imageRect(_ image: CGSize, in rect: CGRect) -> CGRect {
        let x = rect.width / image.width, y = rect.height / image.height
        let factor = fill ? max(x,y) : min(x,y)
        let w = image.width * factor, h = image.height * factor
        return CGRect(x: rect.midX - w/2, y: rect.midY - h/2, width: w, height: h)
    }

    // Draw into an unflipped AppKit context, in display-relative units.
    func draw(_ image: CGImage?, in rect: CGRect, now: Date = Date()) {
        guard let ctx = NSGraphicsContext.current?.cgContext, rect.width > 0, rect.height > 0 else { return }
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.clip(to: rect)
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fill(rect)
        if let image {
            ctx.interpolationQuality = .high
            ctx.draw(image, in: imageRect(CGSize(width: image.width, height: image.height), in: rect))
            ctx.setFillColor(NSColor.black.withAlphaComponent(dim).cgColor)
            ctx.fill(rect)
        }
        guard clock else { return }
        let (digits, suffix) = time(now)
        let ink = Self.color(rgb)
        let unit = min(rect.height, rect.width)
        let pointSize = unit * size
        let line = NSMutableAttributedString(string: digits, attributes: [
            .font: face.font(pointSize), .foregroundColor: ink
        ])
        if !suffix.isEmpty {
            line.append(NSAttributedString(string: " " + suffix, attributes: [
                .font: NSFont.systemFont(ofSize: pointSize * 0.26, weight: .medium), .foregroundColor: ink
            ]))
        }
        let day = NSAttributedString(string: now.formatted(.dateTime.weekday(.wide).month(.wide).day()),
            attributes: [.font: NSFont.systemFont(ofSize: pointSize * 0.205, weight: .medium),
                         .foregroundColor: ink, .kern: pointSize * 0.004])
        let width = max(line.size().width, date ? day.size().width : 0)
        let extra = date ? day.size().height : 0
        let height = line.size().height + extra
        let pad = unit * 0.075
        let scale = min(1, (rect.width - 2 * pad) / width, (rect.height - 2 * pad) / height)
        let x = CGFloat(position % 3) / 2
        let y = 1 - CGFloat(position / 3) / 2
        ctx.translateBy(x: rect.minX + pad + x * (rect.width - 2*pad - width*scale),
                        y: rect.minY + pad + y * (rect.height - 2*pad - height*scale))
        ctx.scaleBy(x: scale, y: scale)
        ctx.setShadow(offset: CGSize(width: 0, height: -pointSize * 0.012),
                      blur: pointSize * 0.09, color: NSColor.black.withAlphaComponent(0.34).cgColor)
        line.draw(at: CGPoint(x: (width-line.size().width)*x, y: extra))
        if date { day.draw(at: CGPoint(x: (width-day.size().width)*x, y: 0)) }
    }
}

struct Scene {
    var style: Style
    let photo: CGImage

    static func readImage(_ url: URL) throws -> CGImage {
        let options: [CFString:Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 6016,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { throw CocoaError(.fileReadCorruptFile) }
        return image
    }

    static func settings(for saver: URL) -> URL {
        saver.deletingLastPathComponent().appendingPathComponent(".StilltimeData", isDirectory: true)
    }

    static func installed(at saver: URL) throws -> Scene {
        // Read the old in-bundle design first when upgrading from 1.0.
        if let legacy = try? load(saver.appendingPathComponent("Contents/Resources")) { return legacy }
        return try load(settings(for: saver))
    }

    static func load(_ folder: URL) throws -> Scene {
        let data = try Data(contentsOf: folder.appendingPathComponent("Style.json"))
        let style = try JSONDecoder().decode(Style.self, from: data)
        guard (0...8).contains(style.position), (0.05...0.5).contains(style.size), (0...1).contains(style.dim)
        else { throw CocoaError(.fileReadCorruptFile) }
        return Scene(style: style, photo: try readImage(folder.appendingPathComponent("Backdrop.png")))
    }
}
