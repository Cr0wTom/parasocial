import SwiftUI

enum OrbState: Equatable {
    case idle
    case listening
    case thinking
}

struct BreathingOrbView: View {
    let state: OrbState
    @State private var pulse = false
    @State private var spin = false

    var body: some View {
        ZStack {
            if state != .idle {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                AmbientTheme.accent.opacity(0.38),
                                AmbientTheme.accentWarm.opacity(0.12),
                                .clear
                            ],
                            center: .center,
                            startRadius: 10,
                            endRadius: 56
                        )
                    )
                    .frame(width: 112, height: 112)
                    .scaleEffect(pulse ? 1.10 : 0.96)

                Circle()
                    .stroke(AmbientTheme.accent.opacity(0.22), lineWidth: 0.5)
                    .frame(width: 94, height: 94)
                    .scaleEffect(pulse ? 1.08 : 0.96)
            }

            if state == .thinking {
                Circle()
                    .trim(from: 0.0, to: 0.42)
                    .stroke(
                        LinearGradient(
                            colors: [AmbientTheme.accentWarm, AmbientTheme.accent.opacity(0.2)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                    )
                    .frame(width: 66, height: 66)
                    .rotationEffect(.degrees(spin ? 360 : 0))
            } else if state == .listening {
                Circle()
                    .stroke(AmbientTheme.accentWarm.opacity(0.45), lineWidth: 0.5)
                    .frame(width: 72, height: 72)
            }

            Circle()
                .fill(coreGradient)
                .frame(width: 56, height: 56)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(state == .idle ? 0.18 : 0.30), lineWidth: 0.5)
                )
                .scaleEffect(state == .listening && pulse ? 1.06 : 1.0)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
            withAnimation(.linear(duration: 2.2).repeatForever(autoreverses: false)) {
                spin = true
            }
        }
    }

    private var coreGradient: RadialGradient {
        switch state {
        case .idle:
            return RadialGradient(
                colors: [
                    AmbientTheme.accentWarm.opacity(0.65),
                    AmbientTheme.accentDeep.opacity(0.45),
                    Color.white.opacity(0.06)
                ],
                center: UnitPoint(x: 0.35, y: 0.30),
                startRadius: 2,
                endRadius: 34
            )
        case .listening, .thinking:
            return RadialGradient(
                colors: [
                    Color(red: 1.0, green: 0.72, blue: 0.56),
                    AmbientTheme.accent,
                    Color(red: 0.65, green: 0.21, blue: 0.13)
                ],
                center: UnitPoint(x: 0.35, y: 0.30),
                startRadius: 2,
                endRadius: 34
            )
        }
    }
}
