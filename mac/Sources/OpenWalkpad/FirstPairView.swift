import SwiftUI

struct FirstPairView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(model.onboardingStep) of 3")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
            switch model.onboardingStep {
            case 1:
                Text("Your walking pad, in the menu bar").font(.title2.weight(.semibold))
                Text("Free, with no account. Open Walkpad connects directly over Bluetooth and keeps your walks on this Mac.")
                    .foregroundStyle(.secondary)
                Text("macOS will ask for Bluetooth access next. Stop is always one click away.")
                    .font(.caption)
                Button("Allow Bluetooth") { model.onboardingStep = 2 }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Allow Bluetooth")
            case 2:
                Text("Choose your walking pad").font(.title2.weight(.semibold))
                Text("Turn on your pad. Close other apps that may be connected to it.")
                    .foregroundStyle(.secondary)
                if model.nearbyPads.isEmpty {
                    Text(model.bluetoothAvailable ? "Scanning…" : "Bluetooth unavailable.")
                        .foregroundStyle(.secondary)
                }
                ForEach(model.nearbyPads) { pad in
                    Button {
                        model.selectPad(pad)
                        model.onboardingStep = 3
                    } label: {
                        HStack {
                            Text(pad.name)
                            Spacer()
                            Text(pad.rssi >= -60 ? "Strong signal" : "Weak signal")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                Button("Scan") { model.startPairing() }
            default:
                Text("You're ready to walk").font(.title2.weight(.semibold))
                Text("\(model.savedPadName ?? "The pad") is saved. The belt stays off until you press Start.")
                    .foregroundStyle(.secondary)
                Text("Stop from any app: ⌃⌥S")
                Toggle("Launch at login", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.setLaunchAtLogin($0) }
                ))
                Button("Done") { model.finishOnboarding() }
                    .buttonStyle(.borderedProminent)
            }
            HStack {
                Button("Settings") { model.openSettings() }
                    .accessibilityLabel("Settings")
                Spacer()
                Button("Quit") { model.requestQuit() }
                    .accessibilityLabel("Quit Open Walkpad")
            }
            .buttonStyle(.plain)
            .font(.caption)
        }
        .padding(16)
        .frame(width: 300)
        .onAppear {
            if model.onboardingStep == 2 { model.startPairing() }
        }
    }
}
