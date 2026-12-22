import SwiftUI

/// Single persistent root view inside NotchPanel's fixed canvasRect.
/// Morphs smoothly between closed, pill, and expanded on the GPU without NSWindow resize stutter.
struct NotchRootView: View {
    @Bindable var appState: AppState

    private var currentWidth: CGFloat {
        switch appState.visualPhase {
        case .closed: return appState.notchWidth + 16
        case .pill: return appState.notchWidth + NotchGeometry.pillExtraWing
        case .expanded: return appState.expandedWidth
        }
    }

    private var currentHeight: CGFloat {
        switch appState.visualPhase {
        case .closed: return max(appState.notchHeight, 28)
        case .pill: return max(appState.notchHeight, 34)
        case .expanded: return appState.expandedHeight
        }
    }

    private var topRadius: CGFloat {
        appState.visualPhase == .expanded ? 11 : 6
    }

    private var bottomRadius: CGFloat {
        switch appState.visualPhase {
        case .closed: return 10
        case .pill: return 13
        case .expanded: return 24
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear

            ZStack(alignment: .top) {
                NotchShape(topCornerRadius: topRadius, bottomCornerRadius: bottomRadius)
                    .fill(appState.visualPhase == .closed ? Color.clear : NotchTheme.shellBackground)
                    .overlay(
                        NotchShape(topCornerRadius: topRadius, bottomCornerRadius: bottomRadius)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(appState.visualPhase == .expanded ? 0.14 : 0.0),
                                        Color.white.opacity(appState.visualPhase == .expanded ? 0.07 : 0.0)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 0.75
                            )
                    )
                    .shadow(
                        color: Color.black.opacity(appState.visualPhase == .expanded ? 0.58 : 0.0),
                        radius: appState.visualPhase == .expanded ? 24 : 0,
                        y: appState.visualPhase == .expanded ? 12 : 0
                    )

                Group {
                    switch appState.visualPhase {
                    case .closed:
                        Color.clear
                    case .pill:
                        ClosedNotchPillView(appState: appState)
                            .transition(.opacity)
                    case .expanded:
                        NotchShellView(appState: appState)
                            .transition(
                                .opacity.combined(with: .scale(scale: 0.96, anchor: .top))
                            )
                    }
                }
                .clipShape(NotchShape(topCornerRadius: topRadius, bottomCornerRadius: bottomRadius))
            }
            .frame(width: currentWidth, height: currentHeight)
            .animation(.spring(response: 0.34, dampingFraction: 0.84), value: appState.expandedHeight)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .preferredColorScheme(.dark)
    }
}
