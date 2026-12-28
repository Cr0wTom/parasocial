import SwiftUI

@main
struct ParasocialApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView(state: state)
                .preferredColorScheme(state.appearance.colorScheme)
        }
    }
}

struct RootView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var state: AppState
    @Namespace private var navNamespace

    var body: some View {
        Group {
            if !state.onboardingCompleted {
                OnboardingView(state: state)
                    .transition(.opacity)
            } else {
                mainShell
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.86), value: state.onboardingCompleted)
    }

    private var mainShell: some View {
        ZStack(alignment: .bottom) {
            AmbientTheme.canvas(scheme)
                .ignoresSafeArea()

            // Warm ambient radial wash
            RadialGradient(
                colors: [
                    AmbientTheme.accent.opacity(scheme == .dark ? 0.22 : 0.18),
                    AmbientTheme.accentWarm.opacity(scheme == .dark ? 0.09 : 0.12),
                    .clear
                ],
                center: UnitPoint(x: 0.5, y: 0.14),
                startRadius: 10,
                endRadius: 340
            )
            .ignoresSafeArea()

            Group {
                switch state.selectedTab {
                case .feed:
                    FeedView(state: state)
                case .persona:
                    TuneView(state: state)
                case .system:
                    SystemView(state: state)
                }
            }

            floatingPillNav
                .padding(.bottom, 20)
        }
    }

    @ViewBuilder
    private var floatingPillNav: some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 6) {
                HStack(spacing: 4) {
                    ForEach(AppState.Tab.allCases, id: \.self) { tab in
                        let selected = state.selectedTab == tab
                        Button {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                                state.selectedTab = tab
                            }
                        } label: {
                            HStack(spacing: 6) {
                                if tab == .feed && state.unreadCount > 0 {
                                    Circle()
                                        .fill(AmbientTheme.accent)
                                        .frame(width: 6, height: 6)
                                }
                                Text(tab.rawValue)
                                    .font(AmbientTheme.body(14, weight: selected ? .semibold : .medium))
                            }
                            .foregroundColor(selected ? AmbientTheme.ink(scheme) : AmbientTheme.muted(scheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                        }
                        .glassEffect(
                            selected ? .regular.tint(AmbientTheme.accent.opacity(0.22)).interactive() : .regular.interactive(),
                            in: .capsule
                        )
                        .glassEffectID(tab.rawValue, in: navNamespace)
                    }
                }
                .frame(width: 296)
                .padding(5)
            }
            .glassEffect(.regular, in: .capsule)
        } else {
            legacyPillNav
        }
        #else
        legacyPillNav
        #endif
    }

    private var legacyPillNav: some View {
        HStack(spacing: 4) {
            ForEach(AppState.Tab.allCases, id: \.self) { tab in
                let selected = state.selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                        state.selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 6) {
                        if tab == .feed && state.unreadCount > 0 {
                            Circle()
                                .fill(AmbientTheme.accent)
                                .frame(width: 6, height: 6)
                        }
                        Text(tab.rawValue)
                            .font(AmbientTheme.body(14, weight: selected ? .semibold : .medium))
                    }
                    .foregroundColor(selected ? AmbientTheme.ink(scheme) : AmbientTheme.muted(scheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if selected {
                            Capsule()
                                .fill(scheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.09))
                                .matchedGeometryEffect(id: "navPill", in: navNamespace)
                        }
                    }
                }
            }
        }
        .frame(width: 296)
        .padding(5)
        .floatingGlass(cornerRadius: 999)
    }
}
