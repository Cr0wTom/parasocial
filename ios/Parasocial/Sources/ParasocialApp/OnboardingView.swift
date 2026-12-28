import SwiftUI
#if canImport(UserNotifications)
import UserNotifications
#endif

struct OnboardingView: View {
    enum Step: Int, CaseIterable {
        case arrival = 0
        case identity = 1
        case calibration = 2
        case intelligence = 3
        case awakening = 4
    }

    enum CalibrationBeat: Int, CaseIterable {
        case voice = 0
        case boundaries = 1
        case warmth = 2
    }

    @Environment(\.colorScheme) private var scheme
    @ObservedObject var state: AppState
    @Namespace private var navNamespace

    @State private var step: Step = .arrival
    @State private var calibrationBeat: CalibrationBeat = .voice
    @State private var profile: OnboardingProfile = OnboardingProfile()
    @State private var draftApiKey: String = ""
    @State private var pulseActive: Bool = false
    @State private var micEnabled: Bool = false
    @State private var notificationsGranted: Bool = false
    @State private var isAwakening: Bool = false

    private var currentCalibration: CalibratedSetup {
        OnboardingCalibrator.calibrate(
            voice: profile.voiceVibe,
            boundaries: profile.boundariesVibe,
            warmth: profile.warmthVibe,
            name: profile.preferredName
        )
    }

    private var orbState: OrbState {
        if isAwakening { return .thinking }
        if pulseActive || step == .arrival || step == .calibration { return .listening }
        return .idle
    }

    private var unselectedRadioStroke: Color {
        scheme == .light
            ? Color(red: 0.094, green: 0.086, blue: 0.102).opacity(0.24)
            : Color(red: 1.0, green: 0.961, blue: 0.941).opacity(0.20)
    }

    private var backPillBorder: Color {
        scheme == .light
            ? Color(red: 0.094, green: 0.086, blue: 0.102).opacity(0.20)
            : AmbientTheme.border(scheme)
    }

    var body: some View {
        ZStack {
            AmbientTheme.canvas(scheme)
                .ignoresSafeArea()

            RadialGradient(
                colors: [
                    AmbientTheme.accent.opacity(scheme == .dark ? 0.25 : 0.20),
                    AmbientTheme.accentWarm.opacity(scheme == .dark ? 0.10 : 0.13),
                    .clear
                ],
                center: UnitPoint(x: 0.5, y: 0.16),
                startRadius: 12,
                endRadius: 360
            )
            .ignoresSafeArea()

            mainOnboardingColumn
                .onboardingFooterBar {
                    bottomControls
                        .padding(.horizontal, 22)
                        .padding(.top, 8)
                        .padding(.bottom, 12)
                }
        }
        .onAppear {
            profile = state.onboardingProfile
            micEnabled = state.speechService.assetState == .installed
        }
    }

    private var mainOnboardingColumn: some View {
        VStack(spacing: 0) {
            topProgressBar
                .opacity(step == .arrival ? 0 : 1)
                .animation(.easeInOut(duration: 0.3), value: step)
                .padding(.horizontal, 24)
                .padding(.top, 14)

            BreathingOrbView(state: orbState)
                .frame(height: step == .arrival ? 172 : 112)
                .scaleEffect(step == .arrival ? 1.24 : (pulseActive ? 1.06 : 0.94))
                .animation(.spring(response: 0.5, dampingFraction: 0.78), value: step)
                .animation(.spring(response: 0.35, dampingFraction: 0.72), value: pulseActive)
                .padding(.top, step == .arrival ? 96 : 8)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    switch step {
                    case .arrival:
                        arrivalContent
                    case .identity:
                        identityContent
                    case .calibration:
                        calibrationContent
                    case .intelligence:
                        intelligenceContent
                    case .awakening:
                        awakeningContent
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var topProgressBar: some View {
        HStack(spacing: 6) {
            ForEach(Step.allCases, id: \.rawValue) { item in
                let filled = item.rawValue <= step.rawValue
                Capsule()
                    .fill(filled ? AmbientTheme.accent : AmbientTheme.border(scheme))
                    .frame(height: 3)
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: step)
            }
        }
    }

    private var arrivalContent: some View {
        VStack(spacing: 14) {
            Text("Parasocial")
                .font(AmbientTheme.title(32))
                .foregroundColor(AmbientTheme.ink(scheme))
                .padding(.top, 12)

            Text("Always listening. $0/mo.\nLike real friends do.")
                .font(AmbientTheme.body(16))
                .foregroundColor(AmbientTheme.muted(scheme))
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .frame(maxWidth: 260)
        }
    }

    private var identityContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What should I call you?")
                .font(AmbientTheme.title(23))
                .foregroundColor(AmbientTheme.ink(scheme))

            TextField("First name or nickname", text: $profile.preferredName)
                .font(AmbientTheme.body(16))
                .foregroundColor(AmbientTheme.ink(scheme))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .flatSurface(cornerRadius: 18)

            VStack(alignment: .leading, spacing: 8) {
                Text("What's one thing on your mind lately?")
                    .font(AmbientTheme.body(15, weight: .medium))
                    .foregroundColor(AmbientTheme.ink(scheme))

                TextField("Optional — e.g. marathon prep or dentist at 3pm", text: $profile.currentFocus)
                    .font(AmbientTheme.body(15))
                    .foregroundColor(AmbientTheme.ink(scheme))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .flatSurface(cornerRadius: 18)

                Text("Seeds your local Living User Profile. Leave blank to skip.")
                    .font(AmbientTheme.body(12.5))
                    .foregroundColor(AmbientTheme.muted(scheme))
            }
        }
    }

    private var calibrationContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(calibrationQuestionTitle)
                    .font(AmbientTheme.title(22))
                    .foregroundColor(AmbientTheme.ink(scheme))
                Spacer()
                Text("\(calibrationBeat.rawValue + 1)/3")
                    .font(AmbientTheme.telemetryMono(13, weight: .medium))
                    .foregroundColor(AmbientTheme.muted(scheme))
            }

            switch calibrationBeat {
            case .voice:
                ForEach(VoiceVibe.allCases) { vibe in
                    vibeRow(
                        title: vibe.title,
                        subtitle: vibe.subtitle,
                        selected: profile.voiceVibe == vibe
                    ) {
                        profile.voiceVibe = vibe
                        triggerOrbPulse()
                    }
                }
            case .boundaries:
                ForEach(BoundariesVibe.allCases) { vibe in
                    vibeRow(
                        title: vibe.title,
                        subtitle: vibe.subtitle,
                        selected: profile.boundariesVibe == vibe
                    ) {
                        profile.boundariesVibe = vibe
                        triggerOrbPulse()
                    }
                }
            case .warmth:
                ForEach(WarmthVibe.allCases) { vibe in
                    vibeRow(
                        title: vibe.title,
                        subtitle: vibe.subtitle,
                        selected: profile.warmthVibe == vibe
                    ) {
                        profile.warmthVibe = vibe
                        triggerOrbPulse()
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Live calibration preview")
                    .font(AmbientTheme.body(12, weight: .medium))
                    .foregroundColor(AmbientTheme.accentWarm)
                Text(currentCalibration.previewLine)
                    .font(AmbientTheme.body(14.5))
                    .foregroundColor(AmbientTheme.ink(scheme))
                    .lineSpacing(3)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .flatSurface(cornerRadius: 18, elevated: true)
        }
    }

    private var calibrationQuestionTitle: String {
        switch calibrationBeat {
        case .voice: return "How should I sound?"
        case .boundaries: return "When should I speak up?"
        case .warmth: return "How warm or blunt?"
        }
    }

    private var intelligenceContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How should I think?")
                .font(AmbientTheme.title(22))
                .foregroundColor(AmbientTheme.ink(scheme))

            Text("Zero-backend ready on iPhone, or plug in your own key.")
                .font(AmbientTheme.body(14))
                .foregroundColor(AmbientTheme.muted(scheme))

            // Apple Intelligence On-Device option
            Button {
                state.selectedProvider = .apple
                triggerOrbPulse()
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Apple Intelligence (On-Device, $0)")
                            .font(AmbientTheme.body(15, weight: .medium))
                            .foregroundColor(AmbientTheme.ink(scheme))
                        Text(LocalIntelligence.availabilityStatus.label)
                            .font(AmbientTheme.body(12.5))
                            .foregroundColor(
                                LocalIntelligence.appleIntelligenceAvailable
                                    ? AmbientTheme.muted(scheme)
                                    : AmbientTheme.accent
                            )
                    }
                    Spacer()
                    Circle()
                        .strokeBorder(
                            state.selectedProvider == .apple ? AmbientTheme.accent : unselectedRadioStroke,
                            lineWidth: state.selectedProvider == .apple ? 5 : 1.5
                        )
                        .frame(width: 20, height: 20)
                }
                .padding(15)
                .flatSurface(
                    cornerRadius: 18,
                    border: state.selectedProvider == .apple ? AmbientTheme.accent.opacity(0.65) : nil
                )
            }

            // BYO Cloud API Keys
            VStack(alignment: .leading, spacing: 11) {
                Text("Or bring your own API key")
                    .font(AmbientTheme.body(13, weight: .medium))
                    .foregroundColor(AmbientTheme.muted(scheme))

                HStack(spacing: 8) {
                    ForEach([AppState.AIProviderPreset.openai, .claude, .gemini]) { preset in
                        let active = state.selectedProvider == preset
                        Button {
                            state.selectedProvider = preset
                            triggerOrbPulse()
                        } label: {
                            Text(preset.label)
                                .font(AmbientTheme.body(13.5, weight: .medium))
                                .foregroundColor(AmbientTheme.ink(scheme))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(active ? AmbientTheme.accent.opacity(0.18) : Color.clear)
                                )
                                .flatSurface(
                                    cornerRadius: 999,
                                    border: active ? AmbientTheme.accent.opacity(0.55) : nil
                                )
                        }
                    }
                }

                if state.selectedProvider != .apple {
                    SecureField(
                        state.apiKeyMasked.isEmpty ? "Paste \(state.selectedProvider.label) key" : "Saved (\(state.apiKeyMasked))",
                        text: $draftApiKey
                    )
                    .font(AmbientTheme.body(14.5))
                    .foregroundColor(AmbientTheme.ink(scheme))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .flatSurface(cornerRadius: 14, elevated: true)
                }
            }
            .padding(15)
            .flatSurface(
                cornerRadius: 20,
                border: state.selectedProvider != .apple ? AmbientTheme.accent.opacity(0.4) : nil
            )

            Button {
                draftApiKey = ""
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    step = .awakening
                }
            } label: {
                Text("Configure later")
                    .font(AmbientTheme.body(13, weight: .medium))
                    .foregroundColor(AmbientTheme.muted(scheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
        }
    }

    private var awakeningContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Presence & Check-Ins")
                .font(AmbientTheme.title(22))
                .foregroundColor(AmbientTheme.ink(scheme))

            Text("Optional permissions for voice dictation and timely nudges.")
                .font(AmbientTheme.body(14))
                .foregroundColor(AmbientTheme.muted(scheme))

            // Microphone & Apple Speech
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Microphone & Apple Speech")
                        .font(AmbientTheme.body(15, weight: .medium))
                        .foregroundColor(AmbientTheme.ink(scheme))
                    Text("Offline on-device speech assets")
                        .font(AmbientTheme.body(12.5))
                        .foregroundColor(AmbientTheme.muted(scheme))
                }
                Spacer()
                Button {
                    Task {
                        await state.speechService.installSpeechAssets()
                        micEnabled = true
                    }
                } label: {
                    Text(micEnabled || state.speechService.assetState == .installed ? "Ready" : "Enable")
                        .font(AmbientTheme.body(13.5, weight: .semibold))
                        .foregroundColor(
                            micEnabled || state.speechService.assetState == .installed
                                ? AmbientTheme.muted(scheme)
                                : AmbientTheme.accent
                        )
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .flatSurface(cornerRadius: 999)
                }
            }
            .padding(16)
            .flatSurface(cornerRadius: 20)

            // Local Notifications
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Local Notifications")
                        .font(AmbientTheme.body(15, weight: .medium))
                        .foregroundColor(AmbientTheme.ink(scheme))
                    Text("Up to \(currentCalibration.dailyNudgeBudget)/day within quiet hours")
                        .font(AmbientTheme.body(12.5))
                        .foregroundColor(AmbientTheme.muted(scheme))
                }
                Spacer()
                Button {
                    Task {
                        await requestNotificationPermission()
                    }
                } label: {
                    Text(notificationsGranted ? "Allowed" : "Enable")
                        .font(AmbientTheme.body(13.5, weight: .semibold))
                        .foregroundColor(notificationsGranted ? AmbientTheme.muted(scheme) : AmbientTheme.accent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .flatSurface(cornerRadius: 999)
                }
            }
            .padding(16)
            .flatSurface(cornerRadius: 20)
        }
    }

    @ViewBuilder
    private func vibeRow(title: String, subtitle: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(AmbientTheme.body(15.5, weight: .medium))
                        .foregroundColor(AmbientTheme.ink(scheme))
                    Text(subtitle)
                        .font(AmbientTheme.body(13))
                        .foregroundColor(AmbientTheme.muted(scheme))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Circle()
                    .strokeBorder(
                        selected ? AmbientTheme.accent : unselectedRadioStroke,
                        lineWidth: selected ? 5 : 1.5
                    )
                    .frame(width: 20, height: 20)
            }
            .padding(15)
            .flatSurface(
                cornerRadius: 18,
                border: selected ? AmbientTheme.accent.opacity(0.65) : nil
            )
        }
    }

    @ViewBuilder
    private var bottomControls: some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 10) {
                controlPillRow
            }
        } else {
            controlPillRow
        }
        #else
        controlPillRow
        #endif
    }

    private var controlPillRow: some View {
        HStack(spacing: 10) {
            if step != .arrival {
                Button {
                    goBack()
                } label: {
                    Text("Back")
                        .font(AmbientTheme.body(15.5, weight: .medium))
                        .foregroundColor(AmbientTheme.ink(scheme))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .flatSurface(cornerRadius: 999, border: backPillBorder, elevated: true)
                }
                .glassActionButton(prominent: false)
                .frame(maxWidth: 112)
            }

            Button {
                goForward()
            } label: {
                Text(primaryButtonTitle)
                    .font(AmbientTheme.body(16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(AmbientTheme.accent))
            }
            .disabled(isAwakening)
            .glassActionButton(prominent: true)
        }
    }

    private var primaryButtonTitle: String {
        switch step {
        case .arrival: return "Begin"
        case .awakening: return isAwakening ? "Waking up…" : "Meet Parasocial"
        default: return "Continue"
        }
    }

    private func goBack() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            if step == .calibration, let prevBeat = CalibrationBeat(rawValue: calibrationBeat.rawValue - 1) {
                calibrationBeat = prevBeat
                return
            }
            if let prevStep = Step(rawValue: step.rawValue - 1) {
                step = prevStep
            }
        }
    }

    private func goForward() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            switch step {
            case .arrival:
                step = .identity
            case .identity:
                calibrationBeat = .voice
                step = .calibration
            case .calibration:
                if let nextBeat = CalibrationBeat(rawValue: calibrationBeat.rawValue + 1) {
                    calibrationBeat = nextBeat
                } else {
                    step = .intelligence
                }
            case .intelligence:
                if !draftApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    state.saveOnboardingAPIKey(draftApiKey.trimmingCharacters(in: .whitespacesAndNewlines))
                }
                step = .awakening
            case .awakening:
                isAwakening = true
                Task {
                    await state.completeOnboarding(with: profile)
                    isAwakening = false
                }
            }
        }
    }

    private func triggerOrbPulse() {
        pulseActive = true
        Task {
            try? await Task.sleep(nanoseconds: 550_000_000)
            pulseActive = false
        }
    }

    private func requestNotificationPermission() async {
        #if canImport(UserNotifications) && os(iOS)
        let center = UNUserNotificationCenter.current()
        notificationsGranted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        #else
        notificationsGranted = true
        #endif
    }
}

private extension View {
    @ViewBuilder
    func onboardingFooterBar<BarContent: View>(
        @ViewBuilder _ bar: () -> BarContent
    ) -> some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            self.safeAreaBar(edge: .bottom, content: bar)
        } else {
            self.safeAreaInset(edge: .bottom, spacing: 0, content: bar)
        }
        #else
        self.safeAreaInset(edge: .bottom, spacing: 0, content: bar)
        #endif
    }
}
