#if canImport(ParasocialCore)
import ParasocialCore
#endif
import SwiftUI

struct TuneView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var state: AppState

    private let presets: [(key: String, label: String)] = [
        ("DISTANT", "Distant"),
        ("INTERN", "Intern"),
        ("CRITIC", "Critic"),
        ("OBSESSED", "Obsessed")
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Persona")
                    .font(AmbientTheme.title(24))
                    .foregroundColor(AmbientTheme.ink(scheme))
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(AmbientTheme.ink(scheme).opacity(0.7))
                        .frame(width: 7, height: 7)
                    Text("On-Device")
                        .font(AmbientTheme.body(13, weight: .medium))
                        .foregroundColor(AmbientTheme.ink(scheme))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .floatingGlass(cornerRadius: 999)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        ForEach(presets, id: \.key) { preset in
                            let isSelected = PersonalitySliders.presets[preset.key] == state.sliders
                            Button {
                                state.applyPreset(preset.key)
                            } label: {
                                Text(preset.label)
                                    .font(AmbientTheme.body(13.5, weight: .medium))
                                    .foregroundColor(AmbientTheme.ink(scheme))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(
                                        Capsule()
                                            .fill(isSelected ? AmbientTheme.accent.opacity(0.18) : Color.clear)
                                    )
                                    .flatSurface(
                                        cornerRadius: 999,
                                        border: isSelected ? AmbientTheme.accent.opacity(0.55) : nil
                                    )
                            }
                        }
                    }

                    VStack(spacing: 15) {
                        LiquidGlassSlider(label: "Verbosity", value: $state.sliders.verbosity) {
                            state.savePersona()
                        }
                        LiquidGlassSlider(label: "Snark", value: $state.sliders.snark) {
                            state.savePersona()
                        }
                        LiquidGlassSlider(label: "Proactivity", value: $state.sliders.proactivity) {
                            state.savePersona()
                        }
                        LiquidGlassSlider(label: "Warmth", value: $state.sliders.warmth) {
                            state.savePersona()
                        }
                    }
                    .padding(18)
                    .flatSurface(cornerRadius: 22)

                    TextField("Test scenario…", text: $state.previewScenario)
                        .font(AmbientTheme.body(14))
                        .foregroundColor(AmbientTheme.ink(scheme))
                        .padding(14)
                        .flatSurface(cornerRadius: 18)

                    Button {
                        Task { await state.testVoice() }
                    } label: {
                        Text(state.isBusy ? "Sampling voice…" : "Test voice")
                            .font(AmbientTheme.body(15, weight: .medium))
                            .foregroundColor(AmbientTheme.ink(scheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .flatSurface(cornerRadius: 18, elevated: true)
                    }
                    .glassActionButton(prominent: false)
                    .disabled(state.isBusy)

                    if !state.previewReply.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Preview response")
                                .font(AmbientTheme.body(13, weight: .semibold))
                                .foregroundColor(AmbientTheme.accentWarm)
                            Text(state.previewReply)
                                .font(AmbientTheme.body(15))
                                .foregroundColor(AmbientTheme.ink(scheme))
                                .lineSpacing(3)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .flatSurface(cornerRadius: 20, border: AmbientTheme.accent.opacity(0.35), elevated: true)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 110)
            }
        }
    }
}
