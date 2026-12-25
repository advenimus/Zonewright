/// Which held keys make a press take hold of the window under it, rather than of something in it.
public struct GrabKeys: Hashable, Sendable {
  public let chord: ModifierKeys
  /// These may be down as well. With any other key it is a press like any other.
  public let others: ModifierKeys

  public init(chord: ModifierKeys, others: ModifierKeys = []) {
    self.chord = chord
    self.others = others
  }

  func match(_ held: ModifierKeys) -> Bool {
    !chord.isEmpty && held.isSuperset(of: chord) && held.isSubset(of: chord.union(others))
  }
}
