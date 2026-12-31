import CoreGraphics

/// Places the menu bar panel directly under the status item.
public enum PopoverPlacement {
    /// `statusItemFrame` and the returned frame use AppKit screen coordinates (origin bottom-left).
    /// The panel's top edge sits on the status item's bottom edge, with no gap.
    public static func frame(
        statusItemFrame: CGRect,
        panelSize: CGSize,
        screenFrame: CGRect,
        margin: CGFloat = 8
    ) -> CGRect {
        var x = statusItemFrame.midX - panelSize.width / 2
        let minX = screenFrame.minX + margin
        let maxX = screenFrame.maxX - panelSize.width - margin
        if maxX >= minX {
            x = min(max(x, minX), maxX)
        }
        let y = statusItemFrame.minY - panelSize.height
        return CGRect(x: x, y: y, width: panelSize.width, height: panelSize.height)
    }

    public static func gapBelowStatusItem(statusItemFrame: CGRect, panelFrame: CGRect) -> CGFloat {
        statusItemFrame.minY - panelFrame.maxY
    }
}
