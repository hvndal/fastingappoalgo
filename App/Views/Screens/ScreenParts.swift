import SwiftUI

/// The paper screens behind the home screen share this frame: a back button, a tall title and a
/// scrolling column. It works both pushed in a navigation stack and presented as a sheet.
struct ScreenScaffold<Content: View, Footer: View>: View {
    private let title: String
    private let scrollTarget: String?
    private let content: Content
    private let footer: Footer

    init(_ title: String, scrollTarget: String? = nil,
         @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.title = title
        self.scrollTarget = scrollTarget
        self.content = content()
        self.footer = footer()
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeaderBar(title: title)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) { content }
                        .frame(maxWidth: 560, alignment: .leading)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .padding(.bottom, 24)
                }
                .task {
                    guard let scrollTarget else { return }
                    // One turn of the run loop, so the rows exist.
                    try? await Task.sleep(for: .milliseconds(60))
                    proxy.scrollTo(scrollTarget, anchor: .center)
                }
            }
            footer
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// The back button and the tall title.
struct ScreenHeaderBar: View {
    private let title: String

    @Environment(\.dismiss) private var dismiss

    init(title: String) {
        self.title = title
    }

    var body: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Back"))
            Text(title)
                .font(.emberDisplay(30, relativeTo: .title))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}

extension ScreenScaffold where Footer == EmptyView {
    init(_ title: String, scrollTarget: String? = nil, @ViewBuilder content: () -> Content) {
        self.init(title, scrollTarget: scrollTarget, content: content, footer: { EmptyView() })
    }
}

extension View {
    /// Fades a view in as it appears, moving nothing around it, so it is the same with Reduce
    /// Motion. Never for warnings or safety text, which appear at once.
    func screenFadeIn(_ enabled: Bool = true) -> some View {
        modifier(ScreenFadeIn(enabled: enabled))
    }
}

private struct ScreenFadeIn: ViewModifier {
    let enabled: Bool
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || !enabled ? 1 : 0)
            .animation(enabled ? EmberMotion.fading : nil, value: shown)
            .onAppear { shown = true }
    }
}

/// The big pixel buttons: ember for the main action, card for the other one.
struct ScreenButtonStyle: ButtonStyle {
    var primary = true

    func makeBody(configuration: Configuration) -> some View {
        Chrome(configuration: configuration, primary: primary)
    }

    /// A view, so it can read `isEnabled`.
    private struct Chrome: View {
        let configuration: Configuration
        let primary: Bool
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: 10)
            let edge = primary ? Theme.onEmber : Theme.ink
            let pressed = configuration.isPressed
            configuration.label
                .font(.emberPixel(16, bold: true, relativeTo: .headline))
                .multilineTextAlignment(.center)
                .foregroundStyle(primary ? Theme.onEmber : Theme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(primary ? Theme.ember : Theme.card, in: shape)
                .overlay(shape.strokeBorder(edge, lineWidth: 2))
                .background(shape.fill(primary ? edge : .clear).offset(y: pressed ? 0 : 3))
                .offset(y: pressed ? 3 : 0)
                .opacity(isEnabled ? 1 : 0.45)
                .padding(.bottom, 3)
        }
    }
}

struct ScreenCard<Content: View>: View {
    var border: Color = Theme.line
    var borderWidth: CGFloat = 1
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) { content }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(border, lineWidth: borderWidth))
    }
}

/// A red-edged card for "get help" and "check with a doctor".
struct ScreenWarningCard: View {
    let title: String
    let text: String
    /// Small pixel eyebrow instead of a large title.
    var eyebrow = false

    var body: some View {
        ScreenCard(border: Theme.danger, borderWidth: 2) {
            if eyebrow {
                ScreenEyebrow(title, color: Theme.danger)
            } else {
                Text(title)
                    .font(.emberText(20, weight: .semibold, relativeTo: .title3))
                    .foregroundStyle(Theme.danger)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(text).font(.emberText(14))
        }
    }
}

struct ScreenEyebrow: View {
    private let text: String
    private let color: Color

    init(_ text: String, color: Color = Theme.muted) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.emberPixel(11, relativeTo: .caption))
            .kerning(1)
            .foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The one line that goes under every estimate.
struct ScreenCaption: View {
    var text = EmberText.caption

    var body: some View {
        Text(text)
            .font(.emberText(12, relativeTo: .caption))
            .foregroundStyle(Theme.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}

/// A numbered step.
struct ScreenStep: View {
    let number: Int
    let title: String
    var detail: String?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verbatim: "\(number)")
                .font(.emberPixel(11, bold: true, relativeTo: nil))
                .foregroundStyle(Theme.onEmber)
                .frame(width: 26, height: 26)
                .background(Theme.ember, in: RoundedRectangle(cornerRadius: 9))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.emberText(16, weight: .semibold))
                if let detail {
                    Text(detail).font(.emberText(14)).foregroundStyle(Theme.muted)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A sprite on a small square of dark glass.
struct ScreenArtTile: View {
    let rows: [String]
    var size: CGFloat = 48
    var greenScreen = false

    var body: some View {
        PixelGrid(rows: rows, greenScreen: greenScreen)
            .padding(size * 0.08)
            .frame(width: size, height: size)
            .background(Theme.screen(green: greenScreen), in: RoundedRectangle(cornerRadius: size * 0.18))
            .accessibilityHidden(true)
    }
}

/// A wide pane of dark glass that holds the picture at the top of a screen.
struct ScreenGlass<Content: View>: View {
    var height: CGFloat = 130
    var greenScreen = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 8) { content }
            .frame(maxWidth: .infinity, minHeight: height)
            .padding(.vertical, 8)
            .background(Theme.screen(green: greenScreen), in: RoundedRectangle(cornerRadius: 16))
    }
}

/// A list row: optional art on the left, a title and a line under it, something on the right.
struct ScreenRow<Leading: View, Trailing: View>: View {
    private let title: String
    private let detail: String?
    private let highlighted: Bool
    private let leading: Leading
    private let trailing: Trailing

    init(_ title: String, detail: String? = nil, highlighted: Bool = false,
         @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.detail = detail
        self.highlighted = highlighted
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            leading
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.emberText(16, weight: .semibold))
                if let detail {
                    Text(detail).font(.emberText(14)).foregroundStyle(Theme.muted)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .strokeBorder(highlighted ? Theme.ember : Theme.line, lineWidth: highlighted ? 2 : 1))
        .contentShape(Rectangle())
        .foregroundStyle(Theme.ink)
    }
}

extension ScreenRow where Leading == EmptyView {
    init(_ title: String, detail: String? = nil, highlighted: Bool = false,
         @ViewBuilder trailing: () -> Trailing) {
        self.init(title, detail: detail, highlighted: highlighted, leading: { EmptyView() }, trailing: trailing)
    }
}

struct ScreenChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Theme.muted)
            .accessibilityHidden(true)
    }
}

/// The mark on anything that needs the one-time unlock.
struct ScreenLockBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "lock.fill").font(.system(size: 11))
            Text("UNLOCK").font(.emberPixel(11, relativeTo: .caption))
        }
        .foregroundStyle(Theme.muted)
    }
}

/// A text link with a full-size tap target.
struct ScreenLinkLabel: View {
    let title: String

    var body: some View {
        Text(verbatim: "\(title) ›")
            .font(.emberText(16, weight: .semibold))
            .foregroundStyle(Theme.emberText)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
    }
}
