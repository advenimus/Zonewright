import DesktopKit
import ZoneModel

extension Arranger {
  /// Opens the snap palette for the focused window, showing the display the pointer is on.
  func openPalette() async -> Outcome {
    await actOnFocusedWindow { window, snapshot in
      let pointer = await desktop.pointerLocation()
      let underPointer = snapshot.displays.first { display in
        pointer.map(display.bounds.contains) == true
      }
      guard let display = underPointer ?? snapshot.displays.display(holding: window.frame) else {
        return .nothingToDo(.noSuchDisplay)
      }
      guard let layout = layout(for: display) else { return .nothingToDo(.fullScreenSpace) }
      closeGreenPicker()
      palette = SnapPalette(
        window: window.id, display: display.id, layout: layout,
        usableArea: display.usableArea, anchor: pointer ?? display.usableArea.center)
      return .done
    }
  }

  /// Does what a key asks of the open palette, and gives the command when it chose something.
  public func pressInPalette(_ key: PaletteKey) -> Command? {
    switch key {
    case .number(let number): return takeFromPalette(.zone(number))
    case .confirm: return takeFromPalette()
    case .arrow(let direction): movePaletteHighlight(direction)
    case .cancel: closePalette()
    }
    return nil
  }

  public func movePaletteHighlight(_ direction: Direction) {
    palette?.moveHighlight(direction)
  }

  /// Closes the palette and gives the command for a choice, by default the highlighted one. Nil when
  /// there is no palette, or it does not offer the choice, and then it stays open.
  public func takeFromPalette(_ choice: PaletteChoice? = nil) -> Command? {
    guard let palette, let command = palette.command(for: choice ?? palette.highlight) else {
      return nil
    }
    closePalette()
    return command
  }

  public func closePalette() {
    if palette != nil { palette = nil }
  }
}
