import AppKit
import SwiftUI

struct NeutralGlassButton: View {
    let title: String
    let systemImage: String
    let enabled: Bool
    let palette: LedgerPalette
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(palette.ink.opacity(enabled ? 1 : 0.45))
            .frame(maxWidth: .infinity, minHeight: LedgerSize.stopHeight)
            .background(fill)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(palette.stopHighlight)
                    .frame(height: 1)
                    .padding(.horizontal, 10)
                    .padding(.top, 1)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(palette.controlGlassBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
        .disabled(!enabled)
        .onHover { hovering = $0 }
        .accessibilityLabel(title)
    }

    private var fill: Color {
        if !enabled { return palette.controlGlassFill.opacity(0.55) }
        return hovering ? palette.controlGlassHover : palette.controlGlassFill
    }
}

struct StopGlassButton: View {
    let enabled: Bool
    let pending: Bool
    let reduceTransparency: Bool
    let palette: LedgerPalette
    var showsHint = true
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            ZStack {
                HStack(spacing: 6) {
                    if pending {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(labelColor)
                            .frame(width: 9, height: 9)
                    }
                    Text(pending ? "Stopping" : "Stop")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(labelColor)

                if showsHint {
                    HStack {
                        Spacer()
                        Text("⌃⌥S")
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(enabled ? palette.stopHint : palette.stopDisabledLabel)
                            .padding(.trailing, 10)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: LedgerSize.stopHeight)
            .background(fill)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(palette.stopHighlight)
                    .frame(height: 1)
                    .padding(.horizontal, 10)
                    .padding(.top, 1)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(enabled ? palette.stopBorder : palette.controlGlassBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
        .disabled(!enabled)
        .onHover { hovering = $0 }
        .accessibilityLabel("Stop")
    }

    private var labelColor: Color {
        enabled ? palette.stopLabel : palette.stopDisabledLabel
    }

    private var fill: Color {
        if reduceTransparency {
            return enabled ? palette.stopSolidFallback : palette.stopSolidFallback.opacity(0.7)
        }
        if !enabled { return palette.stopFillDisabled }
        return hovering ? palette.stopFillHover : palette.stopFill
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
