import SwiftUI
import PadSession

struct MenuBarLabel: View {
    @ObservedObject var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 4) {
            Image(nsImage: BeltGlyph.menuBarImage(state: model.menuBarState))
            trailing
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Open Walkpad, \(accessibilityState)")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    @ViewBuilder
    private var trailing: some View {
        switch model.menuBarState {
        case .idle, .disconnected:
            EmptyView()
        case .connecting:
            Text("···")
                .font(.system(size: 13, weight: .medium).monospacedDigit())
                .opacity(reduceMotion ? 1 : (pulse ? 0.35 : 1))
        case .running:
            Text(model.menuBarSpeedText ?? "")
                .font(.system(size: 13, weight: .medium).monospacedDigit())
        case .paused:
            Image(systemName: "pause.fill")
                .font(.system(size: 9, weight: .bold))
        }
    }

    private var accessibilityState: String {
        switch model.menuBarState {
        case .idle: return "idle"
        case .connecting: return "connecting"
        case .running: return "running at \(model.menuBarSpeedText ?? "unknown speed")"
        case .paused: return "paused"
        case .disconnected: return "disconnected"
        }
    }
}
