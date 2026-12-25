import Library

/// What the iCloud part of the General section says.
enum SyncText {
  static let explanation = """
    Keeps your layouts, scenes, app rules and shortcuts the same on every Mac that uses your iCloud \
    account. The newest change wins. Display profiles and the layouts of your Spaces stay on this Mac.
    """
  static let newerItems = """
    A newer Zonewright made some of what is in iCloud. Update Zonewright on this Mac to use it here.
    """

  static func title(of state: SyncState) -> String {
    switch state {
    case .off: "Off"
    case .notSignedIn: "Not signed in"
    case .waiting: "Waiting"
    case .upToDate: "Up to date"
    case .storageFull: "Storage full"
    case .notSaved: "Not synced"
    }
  }

  /// What to do about a state, or nil when it needs nothing.
  static func advice(on state: SyncState) -> String? {
    switch state {
    case .off, .waiting, .upToDate: nil
    case .notSignedIn:
      "Sign in to iCloud in System Settings and turn on iCloud Drive. Nothing on this Mac is lost."
    case .storageFull(let unsent, .size):
      "\(leftHere(unsent)) Delete layouts or scenes you no longer need, then choose Sync Now."
    case .storageFull(let unsent, .items):
      """
      \(leftHere(unsent)) It holds only so many layouts, scenes, app rules and shortcuts. Delete some \
      you no longer need. That makes room 90 days later.
      """
    case .notSaved:
      "Your library on this Mac could not be read or changed. The Layouts tab may say why."
    }
  }

  private static func leftHere(_ unsent: Int) -> String {
    switch unsent {
    case 0: "iCloud has no room for more from Zonewright, so new changes stay on this Mac."
    case 1: "1 change is only on this Mac, as iCloud has no room for more from Zonewright."
    default:
      "\(unsent) changes are only on this Mac, as iCloud has no room for more from Zonewright."
    }
  }
}
