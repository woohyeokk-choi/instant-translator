import SwiftUI

private struct OverlayPointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct TranslationOverlayView: View {
    @ObservedObject var viewModel: TranslationOverlayViewModel
    let onCopy: () -> Void

    private let bubbleColor = Color(red: 0.05, green: 0.06, blue: 0.10)
    private let borderColor = Color.white.opacity(0.12)
    private let accentColor = Color(red: 0.96, green: 0.54, blue: 0.20)
    private let bodyColor = Color.white
    private let secondaryColor = Color.white.opacity(0.68)

    var body: some View {
        VStack(spacing: 0) {
            OverlayPointerShape()
                .fill(bubbleColor)
                .frame(width: 18, height: 10)
                .overlay(alignment: .top) {
                    OverlayPointerShape()
                        .stroke(borderColor, lineWidth: 1)
                        .frame(width: 18, height: 10)
                }

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    Circle()
                        .fill(accentColor)
                        .frame(width: 10, height: 10)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(viewModel.title)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(bodyColor)
                        Text(viewModel.subtitle)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(secondaryColor)
                    }

                    Spacer()

                    if viewModel.state == .loading {
                        ProgressView()
                            .controlSize(.small)
                            .tint(bodyColor)
                    }
                }

                Group {
                    switch viewModel.state {
                    case .loading:
                        Text("Translating your selected text into \(viewModel.targetLanguage).")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                    case .result:
                        Text(viewModel.message)
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                    case .error:
                        Text(viewModel.message)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                    }
                }
                .foregroundStyle(bodyColor)
                .lineLimit(4)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 18)
            .frame(width: 340, height: 166, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(bubbleColor)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if viewModel.state == .result {
                onCopy()
            }
        }
    }
}
