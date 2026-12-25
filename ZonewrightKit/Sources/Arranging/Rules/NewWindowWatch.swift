import DesktopKit
import ZoneModel

/// What the Arranger keeps to place new windows.
struct NewWindowWatch {
  /// The windows an app opened as it started. They are kept after that, for one that comes late.
  struct StartingApp {
    var windows: Set<WindowID> = []
    /// Nil once no more came for a while.
    var settling: Task<Void, Never>?
  }

  /// Reads the windows that apps open for as long as some of them have a place to go.
  var openings: Task<Void, Never>?
  var starting: [AppID?: StartingApp] = [:]
  /// Those still to be placed, with whether their app opened them as it started.
  var waiting: [WindowID: Bool] = [:]
}
