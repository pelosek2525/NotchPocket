import SwiftUI

/// Fixed-frame GPU transform root view — zero per-frame layout passes and zero dynamic path shadow rasterization!
struct NotchRootView: View {
    @Bindable var appState: AppState

    var body: some View {
        let palette = appState.palette
        let isExpanded = (appState.visualPhase == .expanded)
        let isPill = (appState.visualPhase == .pill)
        let closedScaleX = max(0.24, appState.notchWidth / max(1, appState.expandedWidth))

        ZStack(alignment: .top) {
            Color.clear

            // Closed live-activity pill (separate lightweight layer)
            if isPill {
                ZStack {
                    NotchShape(topCornerRadius: 6, bottomCornerRadius: 13)
                        .fill(palette.shellTop)
                    ClosedNotchPillView(appState: appState)
                }
                .frame(width: appState.notchWidth + NotchGeometry.pillExtraWing, height: max(appState.notchHeight, 34))
                .transition(.opacity)
            }

            // Expanded panel rendered at fixed final frame; ONLY GPU scaleEffect + opacity animate!
            NotchShellView(appState: appState)
                .frame(width: appState.expandedWidth, height: appState.expandedHeight)
                .background(
                    NotchShape(topCornerRadius: 11, bottomCornerRadius: 24)
                        .fill(palette.shellGradient)
                )
                .overlay(
                    NotchShape(topCornerRadius: 11, bottomCornerRadius: 24)
                        .stroke(palette.specularStroke, lineWidth: 0.75)
                )
                .clipShape(NotchShape(topCornerRadius: 11, bottomCornerRadius: 24))
                .compositingGroup()
                .shadow(color: Color.black.opacity(isExpanded ? 0.30 : 0.0), radius: 8, y: 4)
                .scaleEffect(
                    x: isExpanded ? 1.0 : closedScaleX,
                    y: isExpanded ? 1.0 : 0.06,
                    anchor: .top
                )
                .opacity(isExpanded ? 1.0 : 0.0)
                .allowsHitTesting(isExpanded)
                .animation(.easeOut(duration: 0.14), value: appState.expandedHeight)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.notchPalette, palette)
        .preferredColorScheme(.dark)
    }
}
