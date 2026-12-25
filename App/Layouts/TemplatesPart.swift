import DesktopKit
import SwiftUI
import ZoneModel

/// Ready-made layouts. A click adds a copy, which the display then uses.
struct TemplatesPart: View {
  let model: EditorModel
  let display: Display?
  @State private var showsAll = false
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  var body: some View {
    let all = LayoutTemplate.allCases
    PagePart("Templates", note: "Click one to add your own copy and use it.") {
      CardGrid(
        name: "Templates", all: all, narrowest: 186, showsOneRow: !showsAll
      ) { key, template in
        guard key == .use, model.canEdit else { return false }
        model.use(template, on: display)
        return true
      } card: { template in
        TemplateCard(template: template, shape: display?.usableArea.shape ?? 1.6) {
          model.use(template, on: display)
        }
      }
      .disabled(!model.canEdit)
    } trailing: {
      Button(showsAll ? "Show fewer" : "Show all \(all.count)") {
        withAnimation(reducesMotion ? nil : .easeOut(duration: 0.18)) { showsAll.toggle() }
      }
    }
  }
}

extension LayoutTemplate: @retroactive Identifiable {
  public var id: Self { self }
}

private struct TemplateCard: View {
  /// As for the cards of the layouts.
  private static let flattest = 2.1

  let template: LayoutTemplate
  let shape: Double
  let add: () -> Void
  @State private var isHovered = false

  var body: some View {
    let zones = template.zones()
    Button(action: add) {
      VStack(alignment: .leading, spacing: 9) {
        FittedLayoutPicture(zones: zones, shape: shape)
          .aspectRatio(max(shape, Self.flattest), contentMode: .fit)
        Text(template.name).font(.callout).lineLimit(1)
      }
      .padding(10)
      .background(isHovered ? PageGrey.raisedCard : .clear, in: PageShape.card)
      .overlay { PageShape.card.strokeBorder(PageGrey.hairline, lineWidth: 1) }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .onHover { isHovered = $0 }
    .accessibilityLabel("Add \(template.name) and use it")
    .accessibilityValue(EditorText.zoneCount(zones.count))
  }
}
