import AppKit
import Arranging
import DesktopKit
import Observation
import SwiftUI

/// The picker by the green button the pointer rests on.
@MainActor
final class PickerPanel: AppPart {
  private let arranger: Arranger
  private let commands: CommandRunner
  private let panel: UnfocusedPanel

  init(arranger: Arranger, commands: CommandRunner) {
    self.arranger = arranger
    self.commands = commands
    // Above menus, so that none that is still open can cover it.
    let aboveMenus = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
    panel = UnfocusedPanel(contentRect: .zero, level: aboveMenus)
    panel.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle, .fullScreenNone]
    panel.animationBehavior = .utilityWindow
  }

  func start() {
    Task {
      for await picker in Observations({ [arranger] in arranger.greenPicker }) { show(picker) }
    }
  }

  private func show(_ picker: GreenPicker?) {
    guard let picker, let frame = NSRect(picker.frame) else { return panel.orderOut(nil) }
    let view = PickerView(
      zones: picker.zones, mapSize: CGSize(width: picker.mapWidth, height: picker.mapHeight)
    ) { [arranger, commands] choice in
      commands.perform(loggedAs: "greenButton") { await arranger.pickFromGreenPicker(choice) }
    }
    panel.contentView = PickerHost(view, arranger: arranger)
    panel.setFrame(frame, display: true)
    panel.orderFrontRegardless()
  }
}

/// Takes the first click, and tells when the pointer leaves.
private final class PickerHost: NSHostingView<PickerView> {
  private let arranger: Arranger

  init(_ view: PickerView, arranger: Arranger) {
    self.arranger = arranger
    super.init(rootView: view)
    // The panel's size comes from the picker, never from what is in it.
    sizingOptions = []
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
  }

  required init(rootView: PickerView) {
    fatalError("Made only with an Arranger.")
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { nil }

  /// Zonewright is never the app in front, so every click is the first.
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

  override func mouseExited(with event: NSEvent) {
    super.mouseExited(with: event)
    if event.trackingArea?.owner === self, let point = event.screenPoint {
      arranger.leaveGreenPicker(at: point)
    }
  }
}
