import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "System"
    case dark = "Dark"
    case light = "Bright"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

enum AmbientTheme {
    static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.067, green: 0.063, blue: 0.078) // #111014
            : Color(red: 0.984, green: 0.969, blue: 0.957) // #FBF7F4
    }

    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 1.0, green: 0.973, blue: 0.957).opacity(0.035)
            : Color.white.opacity(0.86)
    }

    static func surfaceElevated(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 1.0, green: 0.973, blue: 0.957).opacity(0.065)
            : Color.white.opacity(0.95)
    }

    static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 1.0, green: 0.961, blue: 0.941).opacity(0.10)
            : Color(red: 0.094, green: 0.086, blue: 0.102).opacity(0.09)
    }

    static func ink(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.961, green: 0.949, blue: 0.941) // #F5F2F0
            : Color(red: 0.094, green: 0.086, blue: 0.102) // #18161A
    }

    static func muted(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.651, green: 0.635, blue: 0.667) // #A6A2AA
            : Color(red: 0.431, green: 0.416, blue: 0.451) // #6E6A73
    }

    static let accent = Color(red: 0.941, green: 0.443, blue: 0.329)     // #F07154
    static let accentDeep = Color(red: 0.910, green: 0.365, blue: 0.271) // #E85D45
    static let accentWarm = Color(red: 0.961, green: 0.639, blue: 0.424) // #F5A36C

    static func telemetryMono(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced).monospacedDigit()
    }

    static func body(_ size: CGFloat = 15.5, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func title(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }
}

/// Clean flat hairline-bordered surface for scrolling Feed, Persona, and System cards (never glass-on-glass).
struct FlatSurfaceModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var cornerRadius: CGFloat = 20
    var borderColor: Color? = nil
    var elevated: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(elevated ? AmbientTheme.surfaceElevated(scheme) : AmbientTheme.surface(scheme))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor ?? AmbientTheme.border(scheme), lineWidth: 0.5)
            )
    }
}

/// Native iOS 26 Liquid Glass strictly for floating navigation, composer, and chrome controls.
struct FloatingGlassModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var cornerRadius: CGFloat = 999

    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            fallbackView(content)
        }
        #else
        fallbackView(content)
        #endif
    }

    @ViewBuilder
    private func fallbackView(_ content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AmbientTheme.surfaceElevated(scheme))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AmbientTheme.border(scheme), lineWidth: 0.5)
            )
    }
}

extension View {
    func flatSurface(cornerRadius: CGFloat = 20, border: Color? = nil, elevated: Bool = false) -> some View {
        modifier(FlatSurfaceModifier(cornerRadius: cornerRadius, borderColor: border, elevated: elevated))
    }

    func floatingGlass(cornerRadius: CGFloat = 999) -> some View {
        modifier(FloatingGlassModifier(cornerRadius: cornerRadius))
    }

    @ViewBuilder
    func glassActionButton(prominent: Bool = false) -> some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent).tint(AmbientTheme.accent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            self
        }
        #else
        self
        #endif
    }
}
