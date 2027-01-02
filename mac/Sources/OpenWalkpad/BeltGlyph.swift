import AppKit
import PadSession

enum BeltGlyph {
    static func menuBarImage(state: MenuBarIconState) -> NSImage {
        let name: String
        switch state {
        case .paused:
            name = "side-profile-paused"
        case .disconnected:
            name = "side-profile-disconnected"
        case .idle, .connecting, .running:
            name = "side-profile"
        }
        let image = loadTemplate(named: name) ?? fallbackImage(state: state)
        image.isTemplate = true
        return image
    }

    static func headerImage(fill: NSColor, glyph: NSColor, side: CGFloat = 22) -> NSImage {
        let size = NSSize(width: side, height: side)
        let image = NSImage(size: size, flipped: false) { rect in
            let radius = side * 8 / 28
            let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
            fill.setFill()
            path.fill()
            if let icon = loadTemplate(named: "side-profile") {
                let tinted = tintedImage(icon, color: glyph)
                let inset = side * 5 / 28
                let iconSide = side - inset * 2
                let iconRect = NSRect(x: inset, y: inset, width: iconSide, height: iconSide)
                tinted.draw(in: iconRect, from: .zero, operation: .sourceOver, fraction: 1)
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func loadTemplate(named name: String) -> NSImage? {
        for url in candidateURLs(named: name) {
            if let image = NSImage(contentsOf: url) {
                image.isTemplate = true
                return image
            }
        }
        return nil
    }

    private static func candidateURLs(named name: String) -> [URL] {
        var urls: [URL] = []
        if let bundled = Bundle.main.url(forResource: name, withExtension: "svg") {
            urls.append(bundled)
        }
        let executable = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
        urls.append(executable.deletingLastPathComponent().appendingPathComponent("../Resources/\(name).svg"))
        // Debug fallback when the binary is run outside the .app bundle.
        var dir = executable.deletingLastPathComponent()
        for _ in 0..<6 {
            urls.append(dir.appendingPathComponent("Resources/\(name).svg"))
            urls.append(dir.appendingPathComponent("docs/design/icons/\(name).svg"))
            dir.deleteLastPathComponent()
        }
        return urls
    }

    private static func tintedImage(_ image: NSImage, color: NSColor) -> NSImage {
        let size = image.size
        let tinted = NSImage(size: size, flipped: false) { rect in
            image.draw(in: rect)
            color.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        tinted.isTemplate = false
        return tinted
    }

    private static func fallbackImage(state: MenuBarIconState) -> NSImage {
        let width: CGFloat = state == .paused ? 26 : 18
        let image = NSImage(size: NSSize(width: width, height: 18), flipped: false) { _ in
            NSColor.black.setStroke()
            let belt = NSBezierPath(roundedRect: NSRect(x: 1.25, y: 2.75, width: 15.5, height: 4.5), xRadius: 2.25, yRadius: 2.25)
            belt.lineWidth = 1.5
            belt.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }
}
