import AppKit
import SwiftUI

enum GlassControlTone {
    case neutral
    case start
    case stop
}

struct GlassActionButton: View {
    let title: String
    let systemImage: String
    let enabled: Bool
    let pending: Bool
    let tone: GlassControlTone
    let reduceTransparency: Bool
    let palette: LedgerPalette
    var showsHint = false
    let action: () -> Void

    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            ZStack {
                HStack(spacing: 6) {
                    if pending {
                        ProgressView()
                            .controlSize(.small)
                    } else if tone == .stop {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(labelColor)
                            .frame(width: 9, height: 9)
                    } else {
                        Image(systemName: systemImage)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    Text(pending && tone == .stop ? "Stopping" : title)
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(labelColor)

                if showsHint {
                    HStack {
                        Spacer()
                        Text("⌃⌥S")
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(enabled ? palette.stopHint : palette.stopDisabledLabel)
                            .padding(.trailing, 12)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: LedgerSize.stopHeight)
            .background(fallbackFill)
            .overlay(alignment: .top) {
                Capsule()
                    .fill(palette.stopHighlight)
                    .frame(height: 1)
                    .padding(.horizontal, 14)
                    .padding(.top, 1)
            }
            .overlay(
                Capsule()
                    .stroke(borderColor, lineWidth: 1)
            )
            .clipShape(Capsule())
            .shadow(color: Color.black.opacity(enabled ? 0.10 : 0.04), radius: 6, y: 2)
            .modifier(LiquidGlassModifier(
                enabled: enabled && !reduceTransparency,
                tone: tone,
                palette: palette
            ))
        }
        .buttonStyle(PressScaleStyle())
        .disabled(!enabled)
        .onHover { hovering = $0 }
        .accessibilityLabel(title)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: hovering)
    }

    private var labelColor: Color {
        switch tone {
        case .stop:
            return enabled ? palette.stopLabel : palette.stopDisabledLabel
        case .start:
            return enabled ? palette.startGlassLabel : palette.muted
        case .neutral:
            return palette.ink.opacity(enabled ? 1 : 0.45)
        }
    }

    private var borderColor: Color {
        switch tone {
        case .stop:
            return enabled ? palette.stopBorder : palette.controlGlassBorder
        case .start:
            return enabled ? palette.startGlassBorder : palette.controlGlassBorder
        case .neutral:
            return palette.controlGlassBorder
        }
    }

    private var fallbackFill: Color {
        if reduceTransparency {
            switch tone {
            case .stop:
                return enabled ? palette.stopSolidFallback : palette.stopSolidFallback.opacity(0.7)
            case .start:
                return enabled ? palette.startGlassSolidFallback : palette.startGlassSolidFallback.opacity(0.7)
            case .neutral:
                return palette.surface
            }
        }
        switch tone {
        case .stop:
            if !enabled { return palette.stopFillDisabled }
            return hovering ? palette.stopFillHover : palette.stopFill
        case .start:
            if !enabled { return palette.startGlassFill.opacity(0.55) }
            return hovering ? palette.startGlassFillHover : palette.startGlassFill
        case .neutral:
            if #available(macOS 26.0, *), enabled {
                return Color.clear
            }
            if !enabled { return palette.controlGlassFill.opacity(0.55) }
            return hovering ? palette.controlGlassHover : palette.controlGlassFill
        }
    }
}

private struct LiquidGlassModifier: ViewModifier {
    let enabled: Bool
    let tone: GlassControlTone
    let palette: LedgerPalette

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *), enabled {
            content.glassEffect(glass, in: Capsule())
        } else {
            content
        }
    }

    @available(macOS 26.0, *)
    private var glass: Glass {
        switch tone {
        case .stop:
            return .regular.tint(palette.danger.opacity(0.42)).interactive()
        case .start:
            return .regular.tint(palette.running.opacity(0.55)).interactive()
        case .neutral:
            return .regular.interactive()
        }
    }
}

struct NeutralGlassButton: View {
    let title: String
    let systemImage: String
    let enabled: Bool
    let palette: LedgerPalette
    let action: () -> Void

    var body: some View {
        GlassActionButton(
            title: title,
            systemImage: systemImage,
            enabled: enabled,
            pending: false,
            tone: .neutral,
            reduceTransparency: false,
            palette: palette,
            action: action
        )
    }
}

struct StopGlassButton: View {
    let enabled: Bool
    let pending: Bool
    let reduceTransparency: Bool
    let palette: LedgerPalette
    var showsHint = true
    let action: () -> Void

    var body: some View {
        GlassActionButton(
            title: "Stop",
            systemImage: "stop.fill",
            enabled: enabled,
            pending: pending,
            tone: .stop,
            reduceTransparency: reduceTransparency,
            palette: palette,
            showsHint: showsHint,
            action: action
        )
    }
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        configuration.label
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

struct PopoverGlassBackground: View {
    let palette: LedgerPalette
    let reduceTransparency: Bool
    let colorScheme: ColorScheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: LedgerSize.popoverRadius, style: .continuous)
        Group {
            if reduceTransparency {
                palette.surface
            } else if #available(macOS 26.0, *) {
                Color.clear
                    .glassEffect(.regular.tint(palette.material), in: shape)
            } else {
                palette.material
                    .background(.ultraThinMaterial)
            }
        }
        .overlay(
            shape.stroke(Color.white.opacity(colorScheme == .dark ? 0.18 : 0.72), lineWidth: 0.5)
        )
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.38 : 0.16), radius: 22, y: 10)
    }
}
