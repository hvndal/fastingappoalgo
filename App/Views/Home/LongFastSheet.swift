import SwiftUI

/// The only way the app ends a fast of 24 hours or more from home: press and hold.
/// "Go back" or a swipe down changes nothing. Present it with `.sheet`.
struct LongFastSheet: View {
    let hours: Int
    let isDry: Bool
    let confirm: () -> Void
    let goBack: () -> Void

    @State private var height: CGFloat = 420

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Rectangle()
                    .fill(Theme.trackBorder)
                    .frame(width: 36, height: 6)
                    .accessibilityHidden(true)
                Text(EmberText.endLongTitle)
                    .font(.emberDisplay(30, relativeTo: .title))
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(EmberText.endLongBody(hours: hours, isDry: isDry))
                    .font(.emberText(16))
                    .frame(maxWidth: .infinity, alignment: .leading)
                HoldToConfirmButton(title: String(localized: "HOLD TO END · I ATE"),
                                    accessibilityTitle: String(localized: "End fast, I ate"),
                                    action: confirm)
                Text("Press and hold. Letting go early cancels.")
                    .font(.emberText(12, relativeTo: .caption))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                Button(action: goBack) {
                    Text("GO BACK")
                        .font(.emberPixel(16, bold: true, relativeTo: .headline))
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .contentShape(Rectangle())
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.ink, lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 24)
            .foregroundStyle(Theme.ink)
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { height = proxy.size.height }
                        .onChange(of: proxy.size.height) { _, new in height = new }
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(height), .large])
        .presentationCornerRadius(24)
        .presentationBackground(Theme.card)
        .presentationDragIndicator(.hidden)
    }
}
