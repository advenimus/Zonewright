import AppKit
import Arranging
import Observation
import SwiftUI

/// Shows the snap palette while the Arranger has one open.
@MainActor
final class PaletteWindow: AppPart {
  private let arranger: Arranger
  private let commands: CommandRunner
  private var panel: KeyPanel?
  private var shown: UUID?

  init(arranger: Arranger, commands: CommandRunner) {
    self.arranger = arranger
    self.commands = commands
  }

  func start() {
    Task {
      for await palette in Observations({ [arranger] in arranger.palette }) { show(palette) }
    }
  }

  /// A moved highlight redraws the view by itself, so only a new opening makes a panel.
  private func show(_ palette: SnapPalette?) {
    guard palette?.id != shown else { return }
    shown = palette?.id
    panel?.close()
    panel = nil
    guard let palette else { return }
    let content = FirstClickHostingView(
      rootView: PaletteContent(arranger: arranger) { [weak self] in self?.choose($0) })
    let size = content.fittingSize
    guard let place = palette.panelFrame(width: size.width, height: size.height),
      let frame = NSRect(place)
    else { return arranger.closePalette() }
    let panel = KeyPanel(title: "Snap Window")
    panel.contentView = content
    panel.setFrame(frame, display: false)
    panel.onKey = { [weak self] event in
      guard let self, let key = PaletteKey(event) else { return false }
      press(key)
      return true
    }
    panel.onResignKey = { [arranger] in
      // Closing the panel of an earlier opening must not close this one.
      if arranger.palette?.id == palette.id { arranger.closePalette() }
    }
    panel.orderFrontRegardless()
    panel.makeKey()
    self.panel = panel
  }

  private func press(_ key: PaletteKey) {
    if let command = arranger.pressInPalette(key) { perform(command) }
  }

  private func choose(_ choice: PaletteChoice) {
    if let command = arranger.takeFromPalette(choice) { perform(command) }
  }

  private func perform(_ command: Command) {
    commands.perform(command, loggedAs: "snapPalette")
  }
}

extension PaletteKey {
  fileprivate init?(_ event: NSEvent) {
    self.init(
      keyCode: event.keyCode, typed: event.charactersIgnoringModifiers,
      isChord: !event.modifierFlags.isDisjoint(with: [.command, .control, .option]))
  }
}
