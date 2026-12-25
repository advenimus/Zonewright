import DesktopKit
import ZoneModel

/// A window for tests, with the ways real windows misbehave.
public struct SimulatedWindow: Sendable {
  public enum Sizing: Hashable, Sendable {
    case any
    case atLeast(width: Double, height: Double)
    case fixed
    /// In steps, as terminals do, and never more than was asked.
    case steps(width: Double, height: Double)
  }

  public enum Kind: Hashable, Sendable {
    case ordinary
    /// Floats above every ordinary window and does not take focus, as Picture in Picture does.
    case panel
    /// A panel that lets the pointer through.
    case clickThroughPanel
  }

  /// What an ordinary window counts as when its app opens it.
  public enum Role: Hashable, Sendable {
    case standard
    /// As sheets and palettes are, which macOS lists among the ordinary windows too.
    case dialog
    case tab
  }

  public enum Quirk: Hashable, Sendable {
    /// Will not move at all, as when its app hangs.
    case refuses
    /// Closes just as it is asked to move.
    case closesWhenPlaced
    /// On screen, though its app does not count it among its windows, as with some unseen ones.
    case unlisted
    /// Takes a size when it is asked to, and its place only once it has settled.
    case movesLate
    /// Stays in place while it is dragged and moves only a moment after the button is let go.
    case reportsNoMotion
    /// Moves itself to where it was dropped a moment later, even if it was placed elsewhere since.
    case finishesMoveLate
    /// Keeps sliding for a moment after the button is let go, whatever else it is told meanwhile.
    case slidesAfterRelease
    /// Draws its own title bar and says that it reaches into the rim that resizes the window.
    case callsItsRimTitleArea
    /// Takes another size as soon as it is dragged, as windows tiled by macOS do.
    case takesSizeWhenDragged(width: Double, height: Double)
    /// Is resized at a divider only a moment after its app has answered.
    case resizesLate
    /// Takes any size at a divider, then grows back to its smallest one a moment later.
    case correctsSizeLate
  }

  public let id: WindowID
  public let app: AppID?
  public internal(set) var frame: ScreenRect
  var isOnScreen = true
  let isFullScreen: Bool
  let kind: Kind
  let role: Role
  let sizing: Sizing
  var quirk: Quirk?
  /// How often the frame is read before a late move is over. Reads stand for time, so tests do not
  /// depend on a clock.
  let lateness: Int
  /// What the next reads of the frame find while a late move goes on.
  private(set) var comingFrames: [ScreenRect] = []

  public init(
    id: WindowID, app: AppID?, frame: ScreenRect, kind: Kind = .ordinary, role: Role = .standard,
    sizing: Sizing = .any, quirk: Quirk? = nil, lateness: Int = 3, isFullScreen: Bool = false
  ) {
    self.id = id
    self.app = app
    self.frame = frame
    self.kind = kind
    self.role = role
    self.sizing = sizing
    self.quirk = quirk
    self.lateness = lateness
    self.isFullScreen = isFullScreen
  }

  /// Where macOS puts it on a title bar of the usual height.
  var greenButton: ScreenRect {
    frame.with(x: frame.x + 47, y: frame.y + 7).with(width: 14, height: 14)
  }

  func dragged(to frame: ScreenRect, with grip: SimulatedGrip) -> ScreenRect {
    guard case .takesSizeWhenDragged(let width, let height) = quirk, grip == .title else {
      return frame
    }
    return frame.with(width: width, height: height)
  }

  /// The button was let go after a drag that would take the window to `dropped`.
  mutating func letGo(at dropped: ScreenRect) {
    let waiting = Array(repeating: frame, count: lateness - 1)
    switch quirk {
    case .reportsNoMotion: comingFrames = waiting + [dropped]
    case .finishesMoveLate: comingFrames = waiting + [frame]
    case .slidesAfterRelease:
      comingFrames = (1...lateness).map { frame.with(x: frame.x + Double($0)) }
    default: break
    }
  }

  /// What the app answers at once for a window at a divider that changes only afterwards. Nil for one
  /// that does not.
  mutating func resizeLate(to asked: ScreenRect) -> PlacementResult? {
    switch quirk {
    case .resizesLate:
      // The app was asked to move from where the window kept its old size, so that it did not move.
      let resized = frame.with(width: asked.width, height: asked.height)
      comingFrames =
        Array(repeating: frame, count: lateness - 1) + [resized == frame ? asked : resized]
      return frame == asked ? .placed : .adjusted(frame)
    case .correctsSizeLate:
      frame = asked
      comingFrames = Array(repeating: asked, count: lateness - 1) + [frame(whenAskedFor: asked)]
      return .placed
    default: return nil
    }
  }

  mutating func readFrame() -> ScreenRect {
    if !comingFrames.isEmpty { frame = comingFrames.removeFirst() }
    return frame
  }

  /// The frame the window takes when asked for another, before it is kept on screen.
  func frame(whenAskedFor asked: ScreenRect) -> ScreenRect {
    switch sizing {
    case .any: asked
    case .atLeast(let width, let height):
      asked.with(width: max(asked.width, width), height: max(asked.height, height))
    case .fixed: frame.moved(toOriginOf: asked)
    case .steps(let width, let height):
      asked.with(
        width: (asked.width / width).rounded(.down) * width,
        height: (asked.height / height).rounded(.down) * height)
    }
  }
}
