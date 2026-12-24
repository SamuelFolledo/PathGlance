import SwiftUI
import UIKit

/* TODO: iOS-69 IssueBanner and IssueBannerStack become FolledoUI's banner and paged banner stack (UsualSpots has UI.Banner, a
   capsule that leaves by itself: a different thing; ask the owner which name each keeps). They take IssueBannerItem (id, symbol,
   colour, title, subtitle, time) and know nothing of issues despite the name; rename on the way up. */
// TODO: iOS-65 The defaults "Hide until tomorrow" and "Notice" are app strings in the design system: the package version takes them as parameters with no default, or as built-in actions.
/// One banner that says something is up: an icon, a title, a line under it, the time, and
/// an X that puts it away. Tapping anywhere but the X opens it, when there is something
/// to open. The Widget tab's legend is the same banner in grey, with nothing behind it.
struct IssueBanner: View {
    let item: IssueBannerItem
    /// `nil` when the banner says all there is: it is then text, not a button.
    var open: (() -> Void)?
    /// What the X does, for VoiceOver.
    var dismissLabel = "Hide until tomorrow"
    /// For UI tests: the banner is `<name>` and its X `<name>Dismiss`.
    var name = "issueBanner"
    /// How many lines the text under the title may take.
    var subtitleLines = 2
    /// The colour of what the banner stands on: the page's by default, a sheet's own
    /// inside a sheet. The fill is opaque (`BannerSurface`).
    var surface = Color(uiColor: .systemGroupedBackground)
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if let open {
                Button(action: open) { text }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Shows the details")
                    .accessibilityIdentifier(name)
            } else {
                text
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(name)
            }

            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 40, height: 40)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(dismissLabel)
            .accessibilityIdentifier("\(name)Dismiss")
        }
        .bannerSurface(item.color, over: surface)
    }

    private var text: some View {
                HStack(alignment: .top, spacing: Theme.Spacing.md) {
                    Image(systemName: item.symbol)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(item.color)
                        .frame(width: 24)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                            Text(item.title)
                                .font(.subheadline.weight(.bold))
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if !item.time.isEmpty {
                                Text(item.time)
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        if !item.subtitle.isEmpty {
                            Text(item.subtitle)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(subtitleLines)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding(.leading, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.compactRow)
                .contentShape(.rect)
    }
}

/// Banners one at a time, a full width each: swipe sideways for the next, with dots under
/// them saying how many there are. Nothing shows when there are none.
///
/// A banner's fill is as high as its own words and no higher, with dots or without:
/// the dots stand under the banner, outside its fill, in room of their own
/// (`BannerPaging.dotsRoom`). The stack is as high as its tallest banner, so paging
/// moves nothing under it; a shorter banner leaves the rest of that height empty.
struct IssueBannerStack: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let items: [IssueBannerItem]
    /// `nil` when the banners have nothing to open.
    var onOpen: ((IssueBannerItem) -> Void)?
    var dismissLabel = "Hide until tomorrow"
    var name = "issueBanner"
    var noun = "Notice"
    var subtitleLines = 2
    /// Keeps the dots' room under a single banner too, so what lies under the stack
    /// stands at the same height whether one banner shows or several.
    var reservesDots = false
    /// The colour of what the banners stand on (`IssueBanner.surface`).
    var surface = Color(uiColor: .systemGroupedBackground)
    /// Whether the banners leave with the header's title (`BannerHiding`): never, by
    /// default. `titleIsShown` is what the header says of its title.
    var hiding = BannerHiding.never
    var titleIsShown = true
    /// Called after the X is tapped. The owner drops the item from `items`.
    let onDismiss: (IssueBannerItem) -> Void

    @State private var page: String?
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var isHidden: Bool {
        hiding.hides(
            titleIsShown: titleIsShown,
            compactHeight: verticalSizeClass == .compact,
            isPhone: UIDevice.current.userInterfaceIdiom == .phone
        )
    }

    private var index: Int {
        items.firstIndex { $0.id == page } ?? 0
    }

    var body: some View {
        if !items.isEmpty, !isHidden {
            VStack(spacing: 0) {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(items) { item in
                            IssueBanner(
                                item: item,
                                open: onOpen.map { open in { open(item) } },
                                dismissLabel: dismissLabel,
                                name: name,
                                subtitleLines: subtitleLines,
                                surface: surface
                            ) { dismiss(item) }
                                .containerRelativeFrame(.horizontal)
                                .id(item.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $page)
                .scrollIndicators(.hidden)
                .scrollDisabled(items.count < 2)
                // No margin above or below the banners, whatever a page around the stack
                // sets for its own scroll view: a content margin reaches every scroll view
                // inside the view it is set on, and the Widget tab's bottom room grew under
                // its preset strip that way (2026-12-24, as `Carousel`).
                // TODO: iOS-65 FolledoUI's sideways strips set their own content margins on every edge; inherited ones never reach them.
                .contentMargins(.vertical, 0, for: .scrollContent)
                // As tall as the tallest banner and no taller; each banner keeps its own height.
                .fixedSize(horizontal: false, vertical: true)

                PageDots(count: items.count, index: index, noun: noun)
                    .accessibilityIdentifier("\(name)Dots")
                    .frame(
                        height: BannerPaging.dotsRoom(count: items.count, reserves: reservesDots),
                        alignment: .bottom
                    )
            }
            .animation(reduceMotion ? nil : Theme.Motion.content, value: items)
            .onChange(of: items.map(\.id)) { _, ids in
                let kept = BannerPaging.page(keeping: page, in: ids)
                if kept != page { page = kept }
            }
        }
    }

    /// The one after it takes its place, or the one before when it was the last.
    private func dismiss(_ item: IssueBannerItem) {
        if items.contains(item) {
            page = BannerPaging.page(afterDismissing: item.id, in: items.map(\.id))
        }
        onDismiss(item)
    }
}

extension View {
    /// A banner's solid fill and outline: `surface` opaque, `color` over it at
    /// `BannerSurface.tint`, and the outline in `color` at `BannerSurface.border`.
    func bannerSurface(
        _ color: Color,
        over surface: Color = Color(uiColor: .systemGroupedBackground)
    ) -> some View {
        background {
            ZStack {
                surface.opacity(BannerSurface.base)
                color.opacity(BannerSurface.tint)
            }
            .clipShape(.rect(cornerRadius: Theme.Radius.banner))
        }
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.banner)
                .strokeBorder(color.opacity(BannerSurface.border), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}
