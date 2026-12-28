#if canImport(ParasocialCore)
import ParasocialCore
#endif
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct LiquidGlassSlider: View {
    @Environment(\.colorScheme) private var scheme
    let label: String
    @Binding var value: Int
    var onCommit: () -> Void = {}

    @State private var lastHapticValue: Int = -1
    @GestureState private var isDragging: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(label)
                    .font(AmbientTheme.body(15, weight: .medium))
                    .foregroundColor(AmbientTheme.ink(scheme))
                Spacer()
                Text("\(value)")
                    .font(AmbientTheme.telemetryMono(14.5, weight: .medium))
                    .foregroundColor(AmbientTheme.muted(scheme))
            }

            GeometryReader { geo in
                let width = max(1, geo.size.width)
                let thumbWidth: CGFloat = 28
                let ratio = CGFloat(value) / 100.0
                let fillWidth = max(thumbWidth / 2, ratio * width)
                let thumbX = min(max(thumbWidth / 2, ratio * width), width - thumbWidth / 2)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(
                            scheme == .dark
                                ? Color(red: 1.0, green: 0.973, blue: 0.957).opacity(0.10)
                                : Color(red: 0.094, green: 0.086, blue: 0.102).opacity(0.09)
                        )
                        .frame(height: isDragging ? 14 : 10)
                        .overlay(
                            Capsule()
                                .stroke(AmbientTheme.border(scheme), lineWidth: 0.5)
                        )

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [AmbientTheme.accentDeep, AmbientTheme.accentWarm],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: fillWidth, height: isDragging ? 14 : 10)

                    thumbView(thumbWidth: thumbWidth)
                        .scaleEffect(isDragging ? 1.32 : 1.0)
                        .position(x: thumbX, y: 10)
                }
                .animation(.spring(response: 0.24, dampingFraction: 0.78), value: isDragging)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .updating($isDragging) { _, state, _ in
                            state = true
                        }
                        .onChanged { drag in
                            let pct = (drag.location.x / width) * 100.0
                            let snapped = PersonalitySliders.snappedToFive(pct)
                            if snapped != value {
                                value = snapped
                                triggerHaptic(for: snapped)
                            }
                        }
                        .onEnded { _ in
                            onCommit()
                        }
                )
            }
            .frame(height: 22)
        }
    }

    @ViewBuilder
    private func thumbView(thumbWidth: CGFloat) -> some View {
        let base = Capsule()
            .fill(Color.white.opacity(isDragging ? 0.34 : 0.92))
            .frame(width: thumbWidth, height: 18)
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.75), lineWidth: 0.5)
            )
        #if os(iOS)
        if #available(iOS 26.0, *) {
            base.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            base
        }
        #else
        base
        #endif
    }

    private func triggerHaptic(for snappedValue: Int) {
        guard snappedValue != lastHapticValue else { return }
        lastHapticValue = snappedValue
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }
}
