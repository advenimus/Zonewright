import DesktopKit
import ZoneModel

/// The pointer button held down on a window, and what that does to the window.
struct SimulatedPress {
  let window: WindowID
  let start: ScreenPoint
  let grip: SimulatedGrip
  var pointer: ScreenPoint
  /// With Shift held macOS resizes a window in proportion.
  var keepsProportions = false
  /// The frame that the pointer's way since `origin` is added to.
  private var startFrame: ScreenRect
  private var origin: ScreenPoint

  init(window: WindowID, start: ScreenPoint, startFrame: ScreenRect, grip: SimulatedGrip) {
    self.window = window
    self.start = start
    self.grip = grip
    self.startFrame = startFrame
    pointer = start
    origin = start
  }

  /// The window was given this frame while held. The drag moves it on from there, at that size.
  mutating func carryOn(from frame: ScreenRect) {
    startFrame = frame
    origin = pointer
  }

  /// Where the window belongs now, or nil when this press does not change it.
  var frame: ScreenRect? {
    let right = pointer.x - origin.x
    let down = pointer.y - origin.y
    return switch grip {
    case .title: startFrame.with(x: startFrame.x + right, y: startFrame.y + down)
    case .edges(let edges):
      keepsProportions
        ? startFrame.resizedInProportion(edges, right: right, down: down)
        : startFrame.resized(edges, right: right, down: down)
    case .content: nil
    }
  }
}

/// The part of a window that a press takes hold of.
enum SimulatedGrip: Equatable {
  case title
  case edges(Set<SimulatedEdge>)
  case content
}

enum SimulatedEdge {
  case left, right, top, bottom
}

extension SimulatedWindow {
  private static let titleBarHeight = 28.0
  private static let titleBarButtonsWidth = 70.0

  func grip(at point: ScreenPoint) -> SimulatedGrip {
    if sizing != .fixed, ResizeRim.contains(point, of: frame) { return .edges(edges(at: point)) }
    let isInTitleBar = point.y < frame.y + Self.titleBarHeight
    let isOnButtons = point.x < frame.x + Self.titleBarButtonsWidth
    return isInTitleBar && !isOnButtons ? .title : .content
  }

  /// What its app answers, which is not always true.
  func saysTitleArea(at point: ScreenPoint) -> Bool {
    if quirk == .callsItsRimTitleArea, point.y < frame.y + Self.titleBarHeight { return true }
    return grip(at: point) == .title
  }

  private func edges(at point: ScreenPoint) -> Set<SimulatedEdge> {
    var edges: Set<SimulatedEdge> = []
    if point.x < frame.x + ResizeRim.width { edges.insert(.left) }
    if point.x >= frame.x + frame.width - ResizeRim.width { edges.insert(.right) }
    if point.y < frame.y + ResizeRim.width { edges.insert(.top) }
    if point.y >= frame.y + frame.height - ResizeRim.width { edges.insert(.bottom) }
    guard edges.isEmpty else { return edges }
    // On the rim but on no side of it, so in a rounded corner.
    return [
      point.x < frame.x + frame.width / 2 ? .left : .right,
      point.y < frame.y + frame.height / 2 ? .top : .bottom,
    ]
  }
}

extension ScreenRect {
  private static let smallestSide = 50.0

  func with(
    x: Double? = nil, y: Double? = nil, width: Double? = nil, height: Double? = nil
  ) -> ScreenRect {
    do {
      return try ScreenRect(
        x: x ?? self.x, y: y ?? self.y, width: width ?? self.width, height: height ?? self.height)
    } catch {
      preconditionFailure("A simulated window has a frame that is not valid: \(error)")
    }
  }

  /// A side takes the window along evenly. A corner goes only as far as the pointer went both ways.
  fileprivate func resizedInProportion(
    _ edges: Set<SimulatedEdge>, right: Double, down: Double
  ) -> ScreenRect {
    let free = resized(edges, right: right, down: down)
    let across = edges.isDisjoint(with: [.left, .right]) ? nil : free.width / width
    let along = edges.isDisjoint(with: [.top, .bottom]) ? nil : free.height / height
    let scale = [across, along].compactMap(\.self).min() ?? 1
    let (newWidth, newHeight) = (width * scale, height * scale)
    let left = edges.contains(.left) ? 1 : edges.contains(.right) ? 0 : 0.5
    let top = edges.contains(.top) ? 1 : edges.contains(.bottom) ? 0 : 0.5
    return with(
      x: x + (width - newWidth) * left, y: y + (height - newHeight) * top, width: newWidth,
      height: newHeight)
  }

  fileprivate func resized(
    _ edges: Set<SimulatedEdge>, right: Double, down: Double
  ) -> ScreenRect {
    var result = self
    if edges.contains(.left) {
      let width = max(width - right, Self.smallestSide)
      result = result.with(x: x + self.width - width, width: width)
    }
    if edges.contains(.right) {
      result = result.with(width: max(width + right, Self.smallestSide))
    }
    if edges.contains(.top) {
      let height = max(height - down, Self.smallestSide)
      result = result.with(y: y + self.height - height, height: height)
    }
    if edges.contains(.bottom) {
      result = result.with(height: max(height + down, Self.smallestSide))
    }
    return result
  }
}
