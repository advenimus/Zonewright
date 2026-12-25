/// What the live picture of the snapping settings shows. Zones count from 0.
public struct SnapDemo: Hashable, Sendable {
  public enum Step: Sendable {
    case loose, holding, over, spanning, dropped

    public var holdsSnapKey: Bool { self == .holding || self == .over || self == .spanning }
    public var holdsSpanKey: Bool { self == .spanning }

    public var targets: Set<Int> {
      switch self {
      case .loose, .holding, .dropped: []
      case .over: [1]
      case .spanning: [0, 1]
      }
    }
  }

  /// A step, and how long it is shown before the next one.
  public struct Beat: Equatable, Sendable {
    public let step: Step
    public let seconds: Double
  }

  /// After the setting that was changed last.
  private enum Subject {
    case drag, highlight, room
  }

  /// Where the picture rests: mid-drag, which shows the keys, the zones and the highlight.
  private static let rest = Beat(step: .spanning, seconds: 0)

  private var subject = Subject.drag
  private var isRoomHeld = false
  /// Counted, so that a change like the one before starts over too.
  private var shows = 0

  public init() {}

  public mutating func playDrag() {
    show(.drag)
  }

  public mutating func showHighlight() {
    show(.highlight)
  }

  public mutating func showRoom() {
    show(.room)
  }

  /// A slider for the gap or the margin was taken hold of, or let go.
  public mutating func holdRoomSlider(_ isHeld: Bool) {
    isRoomHeld = isHeld
    show(.room)
  }

  /// The zones the dropped window fills. For the room around windows it takes one, so that the gap to
  /// its neighbor shows.
  public var landing: Set<Int> { subject == .room ? [0] : [0, 1] }

  /// The last beat lasts until something is changed. Only the landed windows show the room around
  /// them, so they stay while its slider is held. While motion is reduced no drag is played.
  public func beats(reducingMotion: Bool) -> [Beat] {
    switch subject {
    case .room where isRoomHeld: [Beat(step: .dropped, seconds: 0)]
    case .room: [Beat(step: .dropped, seconds: 1.2), Self.rest]
    case .drag where !reducingMotion:
      [
        Beat(step: .loose, seconds: 0.7), Beat(step: .holding, seconds: 0.7),
        Beat(step: .over, seconds: 1.1), Beat(step: .spanning, seconds: 1.2),
        Beat(step: .dropped, seconds: 1.2), Self.rest,
      ]
    case .drag, .highlight: [Self.rest]
    }
  }

  private mutating func show(_ subject: Subject) {
    self.subject = subject
    shows += 1
  }
}
