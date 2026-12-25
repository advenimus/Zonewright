import Arranging
import SwiftUI

/// Says what is wrong, with the way to fix it.
struct PanelBannerView: View {
  let model: PanelModel
  let banner: PanelBanner

  var body: some View {
    let tint = isGoodNews ? Color.zoneAccent : .trouble
    HStack(spacing: 11) {
      Image(systemName: symbol)
        .font(.system(size: 17))
        .foregroundStyle(tint)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 1) {
        Text(PanelText.title(of: banner, in: model.arranger)).fontWeight(.semibold)
        Text(PanelText.text(of: banner, in: model.arranger))
          .font(.callout)
          .foregroundStyle(.secondary)
      }
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityElement(children: .combine)
      Spacer(minLength: 4)
      Button(PanelText.button(of: banner)) { model.press(.banner) }
        .buttonStyle(.borderedProminent)
        .tint(.zoneAccent)
        .foregroundStyle(Color.onZoneAccent)
        .fixedSize()
        .panelSpot(
          .banner, of: model, shape: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 10)
    .background(tint.opacity(0.14), in: .rect(cornerRadius: 14, style: .continuous))
  }

  private var isGoodNews: Bool {
    if case .updateWaiting = banner { true } else { false }
  }

  private var symbol: String {
    switch banner {
    case .accessOff, .accessAsked, .windowNotAllowed: "hand.raised.fill"
    case .libraryProblem, .lostLayout, .lostSpaceLayout, .tilingCompetes:
      "exclamationmark.triangle.fill"
    case .shortcutsPaused: "speaker.wave.2.fill"
    case .updateWaiting: "arrow.down.circle.fill"
    }
  }
}
