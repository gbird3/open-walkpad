import SwiftUI

enum LedgerColor {
    static func hex(_ value: String) -> Color {
        var hex = value.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if hex.count == 6 { hex += "FF" }
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a = Double(int & 0xFF) / 255
        let b = Double((int >> 8) & 0xFF) / 255
        let g = Double((int >> 16) & 0xFF) / 255
        let r = Double((int >> 24) & 0xFF) / 255
        return Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

struct LedgerPalette {
    let bg: Color
    let surface: Color
    let raised: Color
    let ink: Color
    let muted: Color
    let line: Color
    let controlBorder: Color
    let running: Color
    let runningSoft: Color
    let paused: Color
    let pausedSoft: Color
    let stopped: Color
    let stoppedSoft: Color
    let disconnected: Color
    let disconnectedSoft: Color
    let danger: Color
    let primary: Color
    let onPrimary: Color
    let focus: Color
    let material: Color
    let stopFill: Color
    let stopFillHover: Color
    let stopFillPressed: Color
    let stopFillDisabled: Color
    let stopBorder: Color
    let stopBorderPressed: Color
    let stopHighlight: Color
    let stopLabel: Color
    let stopHint: Color
    let stopDisabledLabel: Color
    let stopSolidFallback: Color
    let controlGlassFill: Color
    let controlGlassHover: Color
    let controlGlassPressed: Color
    let controlGlassBorder: Color
    let startGlassFill: Color
    let startGlassFillHover: Color
    let startGlassFillPressed: Color
    let startGlassBorder: Color
    let startGlassLabel: Color
    let startGlassSolidFallback: Color
    let groupFill: Color

    static let light = LedgerPalette(
        bg: LedgerColor.hex("#EFEBE2"),
        surface: LedgerColor.hex("#F7F5EF"),
        raised: LedgerColor.hex("#E7E2D7"),
        ink: LedgerColor.hex("#211F1B"),
        muted: LedgerColor.hex("#575249"),
        line: LedgerColor.hex("#CDC6B8"),
        controlBorder: LedgerColor.hex("#867F72"),
        running: LedgerColor.hex("#176B45"),
        runningSoft: LedgerColor.hex("#D9E9DF"),
        paused: LedgerColor.hex("#8A5100"),
        pausedSoft: LedgerColor.hex("#F2E3C4"),
        stopped: LedgerColor.hex("#575249"),
        stoppedSoft: LedgerColor.hex("#E7E2D7"),
        disconnected: LedgerColor.hex("#465366"),
        disconnectedSoft: LedgerColor.hex("#E0E3E6"),
        danger: LedgerColor.hex("#C22E1C"),
        primary: LedgerColor.hex("#211F1B"),
        onPrimary: LedgerColor.hex("#F7F5EF"),
        focus: LedgerColor.hex("#1D5CB8"),
        material: LedgerColor.hex("#F7F5EFE0"),
        stopFill: LedgerColor.hex("#C22E1C1C"),
        stopFillHover: LedgerColor.hex("#C22E1C2B"),
        stopFillPressed: LedgerColor.hex("#C22E1C3D"),
        stopFillDisabled: LedgerColor.hex("#C22E1C0D"),
        stopBorder: LedgerColor.hex("#B52A19BF"),
        stopBorderPressed: LedgerColor.hex("#921F12"),
        stopHighlight: LedgerColor.hex("#FFFFFFB3"),
        stopLabel: LedgerColor.hex("#86190E"),
        stopHint: LedgerColor.hex("#86190E"),
        stopDisabledLabel: LedgerColor.hex("#574B45"),
        stopSolidFallback: LedgerColor.hex("#F1DFD8"),
        controlGlassFill: LedgerColor.hex("#FFFFFF8C"),
        controlGlassHover: LedgerColor.hex("#FFFFFFCC"),
        controlGlassPressed: LedgerColor.hex("#211F1B1A"),
        controlGlassBorder: LedgerColor.hex("#211F1B40"),
        startGlassFill: LedgerColor.hex("#4DC57785"),
        startGlassFillHover: LedgerColor.hex("#4DC577A3"),
        startGlassFillPressed: LedgerColor.hex("#30B163B8"),
        startGlassBorder: LedgerColor.hex("#18774266"),
        startGlassLabel: LedgerColor.hex("#0B4A29"),
        startGlassSolidFallback: LedgerColor.hex("#D5EEDB"),
        groupFill: Color.white.opacity(0.55)
    )

    static let dark = LedgerPalette(
        bg: LedgerColor.hex("#171614"),
        surface: LedgerColor.hex("#262420"),
        raised: LedgerColor.hex("#35322C"),
        ink: LedgerColor.hex("#F5F2EA"),
        muted: LedgerColor.hex("#B7B1A4"),
        line: LedgerColor.hex("#464239"),
        controlBorder: LedgerColor.hex("#8D8678"),
        running: LedgerColor.hex("#63CF9A"),
        runningSoft: LedgerColor.hex("#1D3C2D"),
        paused: LedgerColor.hex("#EBB75C"),
        pausedSoft: LedgerColor.hex("#42341B"),
        stopped: LedgerColor.hex("#B7B1A4"),
        stoppedSoft: LedgerColor.hex("#35322C"),
        disconnected: LedgerColor.hex("#AAB6C8"),
        disconnectedSoft: LedgerColor.hex("#2A313B"),
        danger: LedgerColor.hex("#C22E1C"),
        primary: LedgerColor.hex("#F5F2EA"),
        onPrimary: LedgerColor.hex("#171614"),
        focus: LedgerColor.hex("#8DB9FF"),
        material: LedgerColor.hex("#262420E0"),
        stopFill: LedgerColor.hex("#FF5A4526"),
        stopFillHover: LedgerColor.hex("#FF5A4538"),
        stopFillPressed: LedgerColor.hex("#FF5A454A"),
        stopFillDisabled: LedgerColor.hex("#FF5A450F"),
        stopBorder: LedgerColor.hex("#FF8C7ABF"),
        stopBorderPressed: LedgerColor.hex("#FFB0A3"),
        stopHighlight: LedgerColor.hex("#FFFFFF24"),
        stopLabel: LedgerColor.hex("#FFC4B9"),
        stopHint: LedgerColor.hex("#F5B3A7"),
        stopDisabledLabel: LedgerColor.hex("#B7B1A4"),
        stopSolidFallback: LedgerColor.hex("#462C26"),
        controlGlassFill: LedgerColor.hex("#FFFFFF14"),
        controlGlassHover: LedgerColor.hex("#FFFFFF24"),
        controlGlassPressed: LedgerColor.hex("#FFFFFF30"),
        controlGlassBorder: LedgerColor.hex("#FFFFFF38"),
        startGlassFill: LedgerColor.hex("#2FA05E57"),
        startGlassFillHover: LedgerColor.hex("#2FA05E70"),
        startGlassFillPressed: LedgerColor.hex("#24854F85"),
        startGlassBorder: LedgerColor.hex("#84E5A57A"),
        startGlassLabel: LedgerColor.hex("#E0FFEA"),
        startGlassSolidFallback: LedgerColor.hex("#204B31"),
        groupFill: Color.white.opacity(0.055)
    )

    static func current(_ scheme: ColorScheme) -> LedgerPalette {
        scheme == .dark ? .dark : .light
    }
}

enum LedgerSize {
    static let popoverWidth: CGFloat = 316
    static let compactWidth: CGFloat = 292
    static let popoverRadius: CGFloat = 22
    static let groupRadius: CGFloat = 12
    static let stopHeight: CGFloat = 52
    static let splitGap: CGFloat = 8
    static let stepper: CGFloat = 38
    static let compactStepper: CGFloat = 32
    static let padding: CGFloat = 12
    static let sectionGap: CGFloat = 10
}
