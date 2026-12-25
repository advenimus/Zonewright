import SwiftUI
import ZoneModel

/// What a key asks of the card that the keyboard is at.
enum CardKey {
  case use, edit, delete
}

/// Cards of one size in rows, as many beside each other as fit. The arrow keys go from card to card.
/// Where the order can be changed, a card can be dragged to another place, or taken there with Option
/// and the arrow keys.
struct CardGrid<Item: Identifiable, Card: View>: View {
  private struct Drag {
    let item: Item.ID
    let offset: CGSize
    /// The place it would get when let go of now.
    let target: Int?
  }

  private static var spacing: Double { 12 }

  let name: String
  let all: [Item]
  let narrowest: Double
  /// Leaves out all but the first row.
  var showsOneRow = false
  /// Whether the keyboard is here when the page comes up.
  var hasFocusAtFirst = false
  /// The card that the arrow keys start from.
  var start: Item.ID?
  /// Returns whether the key means something here.
  let press: (CardKey, Item) -> Bool
  /// Gives a card another place in the order. Nil where the order is fixed.
  var move: ((Item, Int) -> Void)?
  /// Hears where the keyboard goes, to scroll there.
  var reach: (Item) -> Void = { _ in }
  @ViewBuilder let card: (Item) -> Card

  @State private var area = CGSize.zero
  @State private var cursor: Item.ID?
  /// Only once the keyboard is used. A click needs no ring.
  @State private var showsCursor = false
  @State private var drag: Drag?
  @FocusState private var isFocused: Bool
  @Environment(\.accessibilityReduceMotion) private var reducesMotion
  @Namespace private var space

  private var columns: Int {
    CardRows.columns(across: area.width, narrowest: narrowest, spacing: Self.spacing)
  }

  private var items: [Item] { showsOneRow ? Array(all.prefix(columns)) : all }

  private var rows: CardRows { CardRows(count: items.count, columns: columns) }

  var body: some View {
    LazyVGrid(
      columns: Array(
        repeating: GridItem(.flexible(), spacing: Self.spacing, alignment: .top),
        count: columns),
      spacing: Self.spacing
    ) {
      ForEach(items) { cell(of: $0) }
    }
    .onGeometryChange(for: CGSize.self, of: \.size) { area = $0 }
    .coordinateSpace(.named(space))
    .focusable()
    .focused($isFocused)
    .focusEffectDisabled()
    .onChange(of: isFocused) { if isFocused { cameIntoFocus() } }
    .task { if hasFocusAtFirst { isFocused = true } }
    .onKeyPress(phases: [.down, .repeat], action: handle)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(name)
  }

  private func cell(of item: Item) -> some View {
    let isDragged = drag?.item == item.id
    return card(item)
      .background {
        // Else what it passes over shows through it.
        if isDragged { PageShape.card.fill(PageGrey.page) }
      }
      .keyboardRing(isFocused && showsCursor && cursor == item.id, on: PageShape.card)
      .overlay { dropMark(on: item) }
      .shadow(color: .black.opacity(isDragged ? 0.25 : 0), radius: 12, y: 5)
      .offset(isDragged ? drag?.offset ?? .zero : .zero)
      .zIndex(isDragged ? 1 : 0)
      .simultaneousGesture(TapGesture().onEnded { clicked(item) })
      .highPriorityGesture(reordering(item), isEnabled: move != nil)
  }

  // MARK: Keyboard

  private func cameIntoFocus() {
    if cursor == nil { cursor = start ?? items.first?.id }
    showsCursor = NSApp.currentEvent?.type == .keyDown
  }

  private func clicked(_ item: Item) {
    cursor = item.id
    isFocused = true
    showsCursor = false
  }

  private func handle(_ press: KeyPress) -> KeyPress.Result {
    guard let index = items.firstIndex(where: { $0.id == cursor }) ?? items.indices.first else {
      return .ignored
    }
    let arrows: [KeyEquivalent: Direction] = [
      .leftArrow: .left, .rightArrow: .right, .upArrow: .up, .downArrow: .down,
    ]
    if let direction = arrows[press.key] {
      guard press.modifiers.isDisjoint(with: [.command, .control, .shift]) else { return .ignored }
      return go(direction, from: index, carrying: press.modifiers.contains(.option))
    }
    guard press.phase == .down, let key = key(of: press) else { return .ignored }
    showsCursor = true
    return self.press(key, items[index]) ? .handled : .ignored
  }

  private func key(of press: KeyPress) -> CardKey? {
    if press.modifiers.contains(.command) { return press.key == "e" ? .edit : nil }
    guard press.modifiers.isDisjoint(with: [.option, .control]) else { return nil }
    if press.key == .return || press.key == .space { return .use }
    // The key above Return types a delete character, which `KeyEquivalent.delete` is not.
    let isDelete =
      press.key == .delete || press.key == .deleteForward || press.characters == "\u{7F}"
    return isDelete ? .delete : nil
  }

  private func go(
    _ direction: Direction, from index: Int, carrying isCarrying: Bool
  ) -> KeyPress.Result {
    showsCursor = true
    let item = items[index]
    cursor = item.id
    guard let next = rows.card(direction, from: index) else { return .ignored }
    if isCarrying {
      guard let move else { return .ignored }
      withAnimation(motion) { move(item, next) }
      reach(item)
    } else {
      cursor = items[next].id
      reach(items[next])
    }
    return .handled
  }

  // MARK: Dragging

  private var motion: Animation? { reducesMotion ? nil : .easeOut(duration: 0.18) }

  private func reordering(_ item: Item) -> some Gesture {
    DragGesture(minimumDistance: 8, coordinateSpace: .named(space))
      .onChanged {
        drag = Drag(item: item.id, offset: $0.translation, target: place(at: $0.location))
      }
      .onEnded { value in
        let target = place(at: value.location)
        withAnimation(motion) {
          drag = nil
          if let target, target != items.firstIndex(where: { $0.id == item.id }) {
            move?(item, target)
          }
        }
      }
  }

  private func place(at point: CGPoint) -> Int? {
    rows.card(
      at: ScreenPoint(x: point.x, y: point.y), width: area.width, height: area.height,
      spacing: Self.spacing)
  }

  /// A line at the side of the card whose place the dragged one would take.
  @ViewBuilder private func dropMark(on item: Item) -> some View {
    if let drag, let target = drag.target, items.indices.contains(target),
      items[target].id == item.id, item.id != drag.item,
      let from = items.firstIndex(where: { $0.id == drag.item })
    {
      Capsule().fill(Color.zoneAccent)
        .frame(width: 4)
        .frame(maxWidth: .infinity, alignment: target < from ? .leading : .trailing)
        .padding(.horizontal, -Self.spacing / 2 - 2)
        .allowsHitTesting(false)
    }
  }
}
