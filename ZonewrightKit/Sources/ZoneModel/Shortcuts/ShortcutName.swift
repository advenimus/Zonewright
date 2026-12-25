/// The names shortcuts are saved under, so none may ever change. None holds a dot.
public enum ShortcutName {
  private static let zonePrefix = "moveToZone"

  public static func moveToZone(_ number: Int) -> String {
    "\(zonePrefix)\(number)"
  }

  public static func moveToZone(_ number: Int, on display: DisplayID) -> String {
    "\(moveToZone(number))-\(withoutDots(display.rawValue))"
  }

  public static func switchLayout(_ layout: LayoutID) -> String {
    "switchLayout-\(layout.rawValue.uuidString)"
  }

  /// The zone and display of a name made by `moveToZone(_:on:)`, or nil for any other name.
  public static func displayZone(in name: String) -> (number: Int, display: DisplayID)? {
    guard name.hasPrefix(zonePrefix) else { return nil }
    let parts = name.dropFirst(zonePrefix.count).split(separator: "-", maxSplits: 1)
    guard parts.count == 2, let number = Int(parts[0]) else { return nil }
    return (number, DisplayID(rawValue: String(parts[1])))
  }

  private static func withoutDots(_ text: String) -> String {
    String(text.map { $0 == "." ? "_" : $0 })
  }
}
