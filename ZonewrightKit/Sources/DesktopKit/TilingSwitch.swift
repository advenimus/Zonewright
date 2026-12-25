/// The switches of macOS for placing a window by dragging it, which does not go together with
/// Zonewright doing the same.
public enum TilingSwitch: CaseIterable, Hashable, Sendable {
  /// Dragging a window to the left or right edge of the screen.
  case sideEdges
  /// Dragging a window to the menu bar.
  case topEdge
  /// Holding Option while dragging a window.
  case optionKey
}
