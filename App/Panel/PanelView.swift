import Arranging
import SwiftUI

/// All of the panel: a banner when something is wrong, the display as a picture, the layouts, the
/// window actions and the scenes, and the ways into the window.
struct PanelView: View {
  static let width = 364.0
  private static let side = 16.0
  private static let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)

  let model: PanelModel
  /// Longer than this, what is under the picture scrolls.
  let tallest: Double
  let resize: (CGSize) -> Void
  @Environment(\.accessibilityReduceTransparency) private var reducesTransparency
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    PanelStack(tallest: tallest) {
      top
        .padding(.horizontal, Self.side)
        .padding(.top, 16)
        .padding(.bottom, 7)
      choices
      PanelFooter(model: model)
    }
    .frame(width: Self.width + 2 * Self.side)
    // Behind and not around it, as glass changes the colours of what is in it.
    .background {
      Self.shape.fill(PageGrey.page.opacity(reducesTransparency ? 1 : 0.8))
        .glassEffect(.regular, in: Self.shape)
    }
    .overlay {
      Self.shape.strokeBorder(.primary.opacity(contrast == .increased ? 1 : 0.12), lineWidth: 0.5)
        .allowsHitTesting(false)
    }
    .clipShape(Self.shape)
    .fixedSize()
    .onGeometryChange(for: CGSize.self, of: \.size) { resize($0) }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    // Glass and controls dim in an app that is not active, as Zonewright is not.
    .environment(\.appearsActive, true)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Zonewright")
    .accessibilityAction(.escape) { model.press(.cancel) }
  }

  private var top: some View {
    VStack(spacing: 14) {
      if let banner = model.banner { PanelBannerView(model: model, banner: banner) }
      if model.arranger.displays.count > 1 { PanelDisplays(model: model) }
      VStack(spacing: 9) {
        PanelPicture(model: model)
        PanelCaption(caption: PanelText.caption(in: model))
      }
    }
  }

  private var choices: some View {
    ScrollViewReader { scroller in
      ScrollView {
        VStack(spacing: 14) {
          PanelLayouts(model: model)
          PanelActions(model: model)
          if !model.library.scenes.isEmpty { PanelScenes(model: model) }
        }
        .padding(.horizontal, Self.side)
        .padding(.top, 7)
        .padding(.bottom, 10)
      }
      .scrollBounceBehavior(.basedOnSize)
      .onChange(of: model.panel?.spot) { _, spot in
        if let spot, model.panel?.isSpotFromKeys == true {
          scroller.scrollTo(spot, anchor: .center)
        }
      }
    }
  }
}

/// Stands three views on each other. The middle one gives way when they are too tall together.
private struct PanelStack: Layout {
  let tallest: CGFloat

  func sizeThatFits(
    proposal: ProposedViewSize, subviews: Subviews, cache: inout Void
  ) -> CGSize {
    CGSize(
      width: proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0,
      height: heights(of: subviews, width: proposal.width).reduce(0, +))
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void
  ) {
    var top = bounds.minY
    for (view, height) in zip(subviews, heights(of: subviews, width: bounds.width)) {
      view.place(
        at: CGPoint(x: bounds.minX, y: top),
        proposal: ProposedViewSize(width: bounds.width, height: height))
      top += height
    }
  }

  private func heights(of subviews: Subviews, width: CGFloat?) -> [CGFloat] {
    var heights = subviews.map {
      $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
    }
    let tooMuch = heights.reduce(0, +) - tallest
    if tooMuch > 0 { heights[1] = max(heights[1] - tooMuch, 0) }
    return heights
  }
}
