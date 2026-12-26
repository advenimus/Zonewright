import AppKit
import Arranging
import DesktopKit
import SwiftUI
import ZoneModel

/// Shows the name of a layout for a moment on a display, once it was switched or its Space changed.
/// A name that comes while one still shows there changes that card and starts its time over.
@MainActor
final class LayoutNamePanels: AppPart {
  private static let timeShown = Duration.milliseconds(1200)
  private static let fadeTime = Duration.milliseconds(250)

  private struct Card {
    let panel: UnfocusedPanel
    let content: NSHostingView<LayoutNameCard>
    var ending: Task<Void, Never>?
  }

  private let arranger: Arranger
  private var cards: [DisplayID: Card] = [:]

  init(arranger: Arranger) {
    self.arranger = arranger
  }

  func start() {
    arranger.onLayoutToName = { [weak self] display, layout in
      if let layout { self?.show(layout, on: display) } else { self?.close(display.id) }
    }
  }

  private func show(_ layout: ZoneModel.Layout, on display: Display) {
    guard let area = NSRect(display.usableArea) else { return }
    var card = cards[display.id] ?? Self.newCard(of: layout)
    card.ending?.cancel()
    card.content.rootView = LayoutNameCard(layout: layout)
    Self.centre(card, in: area)
    // With no duration, this also takes over from a fade that is running.
    Self.fade(card.panel, to: 1, over: .zero)
    card.panel.orderFrontRegardless()
    AccessibilityNotification.Announcement("Layout \(layout.name)").post()
    card.ending = ending(of: card.panel, on: display.id)
    cards[display.id] = card
  }

  private static func newCard(of layout: ZoneModel.Layout) -> Card {
    let content = NSHostingView(rootView: LayoutNameCard(layout: layout))
    let panel = UnfocusedPanel(contentRect: .zero, level: .statusBar)
    panel.ignoresMouseEvents = true
    panel.collectionBehavior.formUnion([.stationary, .ignoresCycle])
    panel.contentView = content
    return Card(panel: panel, content: content)
  }

  private static func centre(_ card: Card, in area: NSRect) {
    let size = card.content.fittingSize
    card.panel.setFrame(
      NSRect(
        x: area.midX - size.width / 2, y: area.midY - size.height / 2,
        width: size.width, height: size.height),
      display: true)
  }

  private func ending(of panel: NSPanel, on display: DisplayID) -> Task<Void, Never> {
    Task { [weak self] in
      do {
        // A sleep that is already over does not throw when cancelled, so each is checked.
        try await Task.sleep(for: Self.timeShown)
        try Task.checkCancellation()
        Self.fade(panel, to: 0, over: Self.fadeTime)
        // Not left to the end of the animation, which never comes while the display is asleep.
        try await Task.sleep(for: Self.fadeTime)
        try Task.checkCancellation()
      } catch { return }
      self?.close(display)
    }
  }

  private static func fade(_ panel: NSPanel, to opacity: Double, over time: Duration) {
    NSAnimationContext.runAnimationGroup { context in
      context.duration = time / .seconds(1)
      panel.animator().alphaValue = opacity
    }
  }

  private func close(_ display: DisplayID) {
    guard let card = cards.removeValue(forKey: display) else { return }
    card.ending?.cancel()
    card.panel.close()
  }
}
