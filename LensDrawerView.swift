import SwiftUI

/// Collapsible glassmorphic lens drawer anchored to the right edge.
struct LensDrawerView: View {

    @Environment(CameraState.self) private var state

    private let drawerWidth: CGFloat  = 120
    private let handleWidth: CGFloat  = 32
    private let lenses: [Int] = [50, 100, 400]

    var body: some View {
        HStack(spacing: 0) {
            Spacer()

            ZStack(alignment: .leading) {
                // Handle (always visible)
                handleView
                    .offset(x: state.showLensDrawer ? -handleWidth : 0)

                // Expanded drawer
                if state.showLensDrawer {
                    drawerContent
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: state.showLensDrawer)
    }

    // MARK: - Handle

    private var handleView: some View {
        Button {
            state.showLensDrawer.toggle()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: state.showLensDrawer ? "chevron.right" : "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))

                Text("LENS")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .frame(width: handleWidth, height: 90)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.3), radius: 4, x: -2, y: 0)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Drawer Content

    private var drawerContent: some View {
        VStack(spacing: 12) {
            Text("FOCAL LENGTH")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.top, 12)

            ForEach(lenses, id: \.self) { mm in
                lensButton(mm)
            }

            Spacer()
        }
        .frame(width: drawerWidth)
        .frame(maxHeight: 260)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.4), radius: 8, x: -4, y: 0)
        )
        .padding(.trailing, 4)
        .padding(.vertical, 20)
    }

    // MARK: - Lens Button

    private func lensButton(_ mm: Int) -> some View {
        let isSelected = state.selectedLens == mm
        return Button {
            state.selectLens(mm)
        } label: {
            VStack(spacing: 2) {
                Text("\(mm)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.7))
                Text("mm")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .white.opacity(0.4))
            }
            .frame(width: 80, height: 56)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected
                          ? Color.white.opacity(0.2)
                          : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected
                                    ? Color.white.opacity(0.4)
                                    : Color.white.opacity(0.1),
                                    lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
