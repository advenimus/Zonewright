import Foundation
import Library
import ZoneModel

/// What the small picture of an action shows. Parts of a display are given as fractions of it, from
/// its top left.
public enum ActionPicture: Hashable, Sendable {
  /// The zone of this number, in the layout of the display, or of whichever has the window.
  case zone(Int, DisplayID?)
  /// Where the window ends up, and where it was when that says more.
  case place(CGRect, from: CGRect?)
  case step(Direction)
  case swap(Direction)
  case layout(LayoutID)
  case scene(SceneID)
  /// The name of a system symbol, for what has no place to show.
  case symbol(String)

  public init(_ command: Command) {
    self =
      switch command {
      case .moveToZone(let number, let display): .zone(number, display)
      case .step(let direction): .step(direction)
      case .swap(let direction): .swap(direction)
      case .expand(let direction):
        .place(Self.grown(direction), from: Self.middle(direction))
      case .shrink(let direction):
        .place(Self.middle(direction), from: Self.grown(direction))
      case .position(let position): Self.picture(of: position)
      case .switchLayout(let layout, _): .layout(layout)
      case .restoreScene(let scene): .scene(scene)
      case .cycleWindows(let direction):
        .symbol(direction == .left ? "square.on.square.dashed" : "square.on.square")
      case .moveToDisplay(.previous): .symbol("rectangle.lefthalf.inset.filled.arrow.left")
      case .moveToDisplay(.next): .symbol("rectangle.righthalf.inset.filled.arrow.right")
      case .showPalette: .symbol("square.grid.2x2")
      case .cycleLayout: .symbol("arrow.trianglehead.2.clockwise.rotate.90")
      case .resetZoneSizes: .symbol("arrow.counterclockwise")
      case .activateProfile: .symbol("display.2")
      case .fillLayout, .fillDisplay: .symbol("rectangle.split.3x1.fill")
      case .gatherStrays: .symbol("arrow.down.right.and.arrow.up.left")
      case .toggleFocusMode: .symbol("moon")
      // No shortcut runs these.
      case .snap, .snapToPart, .moveToDisplay(.display), .switchSpaceLayout,
        .switchWholeDisplay, .showLayout, .saveScene, .updateScene:
        .symbol("macwindow")
      }
  }

  private static let third = 1.0 / 3

  private static func part(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
    CGRect(x: x, y: y, width: width, height: height)
  }

  /// The third a window starts in before it grows to a side.
  private static func middle(_ direction: Direction) -> CGRect {
    switch direction {
    case .left, .right: part(third, 0, third, 1)
    case .up, .down: part(0, third, 1, third)
    }
  }

  private static func grown(_ direction: Direction) -> CGRect {
    switch direction {
    case .left: part(0, 0, 2 * third, 1)
    case .right: part(third, 0, 2 * third, 1)
    case .up: part(0, 0, 1, 2 * third)
    case .down: part(0, third, 1, 2 * third)
    }
  }

  private static func picture(of position: FixedPosition) -> ActionPicture {
    let narrow = part(0.3, 0.25, 0.4, 0.5)
    let small = part(0.28, 0.26, 0.44, 0.48)
    let large = part(0.15, 0.12, 0.7, 0.76)
    return switch position {
    case .leftHalf: .place(part(0, 0, 0.5, 1), from: nil)
    case .rightHalf: .place(part(0.5, 0, 0.5, 1), from: nil)
    case .topHalf: .place(part(0, 0, 1, 0.5), from: nil)
    case .bottomHalf: .place(part(0, 0.5, 1, 0.5), from: nil)
    case .firstThird: .place(part(0, 0, third, 1), from: nil)
    case .centerThird: .place(part(third, 0, third, 1), from: nil)
    case .lastThird: .place(part(2 * third, 0, third, 1), from: nil)
    case .fill: .place(part(0, 0, 1, 1), from: nil)
    case .center: .place(part(0.25, 0.2, 0.5, 0.6), from: nil)
    case .maximizeHeight: .place(part(0.3, 0, 0.4, 1), from: narrow)
    case .maximizeWidth: .place(part(0, 0.25, 1, 0.5), from: narrow)
    case .almostMaximize: .place(part(0.08, 0.1, 0.84, 0.8), from: nil)
    case .larger: .place(large, from: small)
    case .smaller: .place(small, from: large)
    case .restoreLast: .symbol("arrow.uturn.backward")
    }
  }
}
