/// Something on screen changed. Take a new snapshot to see the new state.
public enum DesktopEvent: Hashable, Sendable {
  case windowsChanged
  /// macOS also sends this when no display differs from before in a way a snapshot shows.
  case displaysChanged
  case spacesChanged
  /// Access went from one level to another. Choosing other apps does not count.
  case accessChanged
}
