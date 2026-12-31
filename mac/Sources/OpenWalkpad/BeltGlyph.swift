import AppKit
import PadSession

enum BeltGlyph {
    static func menuBarImage(state: MenuBarIconState) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            drawBelt(in: rect.insetBy(dx: 1.2, dy: 3.2), lineWidth: 1.4)
            if state == .disconnected {
                let slash = NSBezierPath()
                slash.move(to: NSPoint(x: 3, y: 3.2))
                slash.line(to: NSPoint(x: 15, y: 14.8))
                slash.lineWidth = 1.5
                slash.lineCapStyle = .round
                slash.stroke()
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    static func headerImage(fill: NSColor, glyph: NSColor) -> NSImage {
        let size = NSSize(width: 28, height: 28)
        let image = NSImage(size: size, flipped: false) { rect in
            let path = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
            fill.setFill()
            path.fill()
            glyph.setStroke()
            glyph.setFill()
            drawBelt(in: rect.insetBy(dx: 6, dy: 8), lineWidth: 1.5)
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func drawBelt(in rect: NSRect, lineWidth: CGFloat) {
        let belt = NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2)
        belt.lineWidth = lineWidth
        belt.stroke()

        let handleWidth = rect.width * 0.28
        let handle = NSBezierPath(
            roundedRect: NSRect(
                x: rect.maxX - handleWidth - 1,
                y: rect.maxY - 0.4,
                width: handleWidth,
                height: 3.2
            ),
            xRadius: 1.2,
            yRadius: 1.2
        )
        handle.lineWidth = lineWidth
        handle.stroke()
    }
}
