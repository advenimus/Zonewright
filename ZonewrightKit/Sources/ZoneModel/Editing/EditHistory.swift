/// A value being edited, with the values it can go back and forward to.
public struct EditHistory<Value: Equatable>: Equatable {
  /// The most changes that can be undone.
  private static var longestPast: Int { 100 }

  public private(set) var present: Value
  private var past: [Value] = []
  /// The next one to redo is last.
  private var future: [Value] = []

  public init(_ present: Value) {
    self.present = present
  }

  public var canUndo: Bool { !past.isEmpty }
  public var canRedo: Bool { !future.isEmpty }

  /// `continuing` makes the change part of the last one, so that one undo takes both back.
  public mutating func record(_ value: Value, continuing: Bool = false) {
    guard value != present else { return }
    if !(continuing && canUndo) {
      past = (past + [present]).suffix(Self.longestPast)
    }
    present = value
    future = []
  }

  public mutating func undo() {
    guard let value = past.popLast() else { return }
    future.append(present)
    present = value
  }

  public mutating func redo() {
    guard let value = future.popLast() else { return }
    past.append(present)
    present = value
  }

  /// The same history with every value changed, for a change that undoing is not to take back.
  public func map(_ transform: (Value) -> Value) -> EditHistory {
    var changed = EditHistory(transform(present))
    changed.past = past.map(transform)
    changed.future = future.map(transform)
    return changed
  }
}
