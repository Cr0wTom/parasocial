#if canImport(ParasocialCore)
import ParasocialCore
#endif
import SwiftUI

struct FeedView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var state: AppState
    @State private var draftInput: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Parasocial")
                    .font(AmbientTheme.title(24))
                    .foregroundColor(AmbientTheme.ink(scheme))
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 7, height: 7)
                    Text(state.orbState == .listening ? "Listening" : state.selectedProvider.label)
                        .font(AmbientTheme.body(13, weight: .medium))
                        .foregroundColor(AmbientTheme.ink(scheme))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .floatingGlass(cornerRadius: 999)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    // Breathing Orb Stage
                    VStack(spacing: 12) {
                        BreathingOrbView(state: state.orbState)
                        Text(orbCaption)
                            .font(AmbientTheme.body(13.5))
                            .foregroundColor(AmbientTheme.muted(scheme))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    .padding(.bottom, 8)

                    if let err = state.lastError, !err.isEmpty {
                        Text(err)
                            .font(AmbientTheme.body(13.5))
                            .foregroundColor(AmbientTheme.accent)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .flatSurface(cornerRadius: 18, border: AmbientTheme.accent.opacity(0.4))
                    }

                    if state.messages.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Quiet for now")
                                .font(AmbientTheme.body(15, weight: .medium))
                                .foregroundColor(AmbientTheme.ink(scheme))
                            Text("Tap the mic to speak offline, or type below with Hex.")
                                .font(AmbientTheme.body(14))
                                .foregroundColor(AmbientTheme.muted(scheme))
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .flatSurface(cornerRadius: 20)
                    }

                    // Conversational stream (clean flat hairline surfaces)
                    ForEach(state.messages) { msg in
                        let isAssistant = msg.role != "user"
                        let isCheckIn = isAssistant && (msg.triggerReason == "scheduled_callback" || msg.triggerReason == "onboarding")
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                HStack(spacing: 7) {
                                    if isAssistant {
                                        Circle()
                                            .fill(AmbientTheme.accent)
                                            .frame(width: 7, height: 7)
                                    }
                                    Text(isAssistant ? "Parasocial" : "You")
                                        .font(AmbientTheme.body(13, weight: .medium))
                                        .foregroundColor(isAssistant ? AmbientTheme.ink(scheme) : AmbientTheme.muted(scheme))
                                }
                                Spacer()
                                Text(String(msg.createdAt.prefix(16).replacingOccurrences(of: "T", with: " ")))
                                    .font(AmbientTheme.body(12.5))
                                    .foregroundColor(AmbientTheme.muted(scheme))
                            }
                            Text(msg.content)
                                .font(AmbientTheme.body(15.5))
                                .foregroundColor(AmbientTheme.ink(scheme))
                                .lineSpacing(3)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .flatSurface(
                            cornerRadius: 20,
                            border: (isCheckIn || (isAssistant && msg.unread)) ? AmbientTheme.accent.opacity(0.35) : nil
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 160)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .overlay(alignment: .bottom) {
            composerBar
                .padding(.horizontal, 20)
                .padding(.bottom, 86)
        }
        .onAppear {
            state.markFeedRead()
        }
    }

    private var statusDotColor: Color {
        if state.orbState == .listening {
            return AmbientTheme.accent
        }
        if state.selectedProvider == .apple && LocalIntelligence.appleIntelligenceAvailable {
            return AmbientTheme.accent
        }
        return state.apiKeyMasked.isEmpty ? AmbientTheme.muted(scheme) : AmbientTheme.accent
    }

    private var orbCaption: String {
        switch state.orbState {
        case .idle: return "Ambient presence ready"
        case .listening: return "Listening quietly…"
        case .thinking: return "Thinking…"
        }
    }

    private var composerBar: some View {
        HStack(spacing: 8) {
            Button {
                Task {
                    let wasListening = state.speechService.isListening
                    await state.speechService.toggleListening()
                    if wasListening {
                        let spoken = state.speechService.combinedTranscript
                        if !spoken.isEmpty {
                            draftInput = spoken
                        }
                    }
                }
            } label: {
                Image(systemName: state.speechService.isListening ? "mic.fill" : "mic")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(state.speechService.isListening ? AmbientTheme.accent : AmbientTheme.muted(scheme))
                    .frame(width: 30, height: 30)
            }

            TextField(
                state.speechService.isListening
                    ? (state.speechService.combinedTranscript.isEmpty ? "Listening offline…" : state.speechService.combinedTranscript)
                    : "Ask, tap mic, or Hex…",
                text: $draftInput
            )
            .font(AmbientTheme.body(15))
            .foregroundColor(AmbientTheme.ink(scheme))

            Button {
                let text = draftInput
                draftInput = ""
                Task { await state.submitInput(text) }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(AmbientTheme.accent))
            }
            .glassActionButton(prominent: true)
            .disabled(state.isBusy)
        }
        .padding(.leading, 14)
        .padding(.trailing, 9)
        .padding(.vertical, 8)
        .floatingGlass(cornerRadius: 26)
    }
}
