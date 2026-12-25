import AppKit
import CoreGraphics

enum PersonError: Error, CustomStringConvertible {
  case present(secondsAgo: Int, counters: String)
  case locked
  case cameBack(counters: String)

  var description: String {
    switch self {
    case .present(let seconds, let counters):
      "someone used this Mac \(seconds) seconds ago, and it must be left alone for "
        + "\(Int(PersonWatch.neededQuiet)) seconds first (seconds since each input: \(counters))"
    case .locked: "the screen is locked"
    case .cameBack(let counters):
      "someone is using this Mac again (seconds since each input: \(counters))"
    }
  }
}

/// Makes sure nobody is using the Mac while the pointer is moved for them.
///
/// It asks when the keyboard, mouse or trackpad itself was last used. Events that this process posts
/// to the session do not come from there.
struct PersonWatch {
  static let neededQuiet = 300.0
  /// The two clocks are not read at the same instant.
  private static let allowance = 0.25

  /// Everything a person can cause. macOS also counts input of any kind, but it resets that count
  /// without a person too, such as soon after events that a process posts.
  private static let inputs: [(name: String, type: NSEvent.EventType)] = [
    ("key down", .keyDown), ("key up", .keyUp), ("modifier key", .flagsChanged),
    ("system key", .systemDefined), ("move", .mouseMoved), ("left down", .leftMouseDown),
    ("left up", .leftMouseUp), ("left drag", .leftMouseDragged), ("right down", .rightMouseDown),
    ("right up", .rightMouseUp), ("right drag", .rightMouseDragged),
    ("other down", .otherMouseDown), ("other up", .otherMouseUp),
    ("other drag", .otherMouseDragged), ("scroll", .scrollWheel), ("tablet point", .tabletPoint),
    ("tablet proximity", .tabletProximity), ("gesture", .gesture), ("gesture begin", .beginGesture),
    ("gesture end", .endGesture), ("magnify", .magnify), ("rotate", .rotate), ("swipe", .swipe),
  ]

  private let lastUse: Double

  /// Throws unless nobody has touched the Mac for long enough.
  init() throws(PersonError) {
    let quiet = Self.secondsSinceUse
    guard quiet >= Self.neededQuiet else {
      throw .present(secondsAgo: Int(quiet), counters: Self.counters)
    }
    guard !Self.isLocked else { throw .locked }
    lastUse = Self.now - quiet
  }

  /// Throws as soon as someone has touched the Mac since the watch began.
  func requireNobody() throws(PersonError) {
    guard Self.now - Self.secondsSinceUse <= lastUse + Self.allowance else {
      throw .cameBack(counters: Self.counters)
    }
    guard !Self.isLocked else { throw .locked }
  }

  private static var now: Double { ProcessInfo.processInfo.systemUptime }

  private static var secondsSinceUse: Double {
    inputs.map { seconds(since: $0.type.rawValue) }.min() ?? 0
  }

  /// For whoever reads why a run stopped.
  private static var counters: String {
    let anyInput = ("any", seconds(since: UInt(UInt32.max)))
    return (inputs.map { ($0.name, seconds(since: $0.type.rawValue)) } + [anyInput])
      .map { "\($0.0) \(($0.1 * 10).rounded() / 10)" }.joined(separator: ", ")
  }

  /// Zero, as if just used, for a kind that macOS does not know.
  private static func seconds(since type: UInt) -> Double {
    guard let type = CGEventType(rawValue: UInt32(type)) else { return 0 }
    return CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: type)
  }

  private static var isLocked: Bool {
    let session = CGSessionCopyCurrentDictionary() as? [String: Any]
    return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
  }
}
