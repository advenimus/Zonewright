import ZoneModel

/// What the Arranger remembers about the displays in order to keep up with them and switch profiles.
struct DisplayWatch {
  /// Those connected when the displays last settled, in this run of the app or an earlier one.
  var settled: Set<DisplayID>?
  /// The wait for them to settle again. Nil when none is under way.
  var settling: Task<Void, Never>?
  private var lastBegun = 0
  private var lastAccepted = 0

  mutating func beginReading() -> Int {
    lastBegun += 1
    return lastBegun
  }

  /// False for a reading that comes in after one begun later, as what it says is out of date.
  mutating func accept(_ reading: Int) -> Bool {
    guard reading > lastAccepted else { return false }
    lastAccepted = reading
    return true
  }
}
