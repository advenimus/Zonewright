import DesktopKit
import Foundation
import ZoneModel

/// One press of the pointer on a window, followed until the button is let go.
///
/// This only decides. It is told what the person does and where the window is, and says which zones
/// to show, where the window should land, and when it gets its free size back.
struct WindowDrag {
  /// Nearly every app reports that its window moved long before the pointer has come this far and
  /// this much time has passed. Only for the others does it matter where the drag began.
  private static let distanceWithoutMotion = 24.0
  static let timeWithoutMotion = Duration.milliseconds(250)

  /// Often enough that zones appear within two frames of a 60 Hz display.
  private static let timeBetweenLooks = Duration.milliseconds(30)

  struct Stage {
    let display: Display
    /// Nil in full screen.
    let layout: Layout?
    let spacing: Spacing

    var area: SpacedArea { SpacedArea(display.usableArea, spacing: spacing) }
  }

  struct Drop: Equatable {
    /// What becomes of the window.
    enum Landing: Equatable {
      case zones(ZoneTarget)
      case edge(EdgeTarget)
      /// Dragged out of its zones, it gets its free size back where it is let go.
      case freeSize
    }

    let window: WindowID
    let landing: Landing
    /// Where the window still is when its app has yet to show that it moved. Nil once it has.
    let frameBeforeMove: ScreenRect?
  }

  /// Of a window that was grabbed by any part, and so does not move by itself.
  private struct Grab {
    /// Where the window was when the pointer was at `pointer`.
    var origin: ScreenPoint
    var pointer: ScreenPoint
    /// The keys it was grabbed with, for as long as they stay down. They mean nothing else until
    /// they are pressed anew.
    var keys: ModifierKeys
  }

  /// How far this drag is with giving the window its free size back, which it does at most once.
  private enum Unsnap {
    case possible
    /// Its turn may come later, after other commands.
    case inLine
    /// Its app has been asked and has yet to answer.
    case underWay
    case over
  }

  /// Tells this drag from a later one of the same window.
  let id = UUID()
  /// The question put to its app about the title area, so that a drop does not put it again.
  var titleAreaQuestion: Task<Bool, Never>?
  let window: WindowID
  /// The frame to go back to of a window that was in a zone when it was picked up.
  let freeFrame: ScreenRect?
  private let pickedUpFrame: ScreenRect
  private var unsnap: Unsnap
  private var grab: Grab?
  private var stages: [Stage]
  private let keys: DragKeys
  private let snapsAtEdges: Bool
  private var hiddenOverlays: [ZoneOverlay]
  /// Where the window was when it last took a new size, or when the button went down.
  private(set) var restingFrame: ScreenRect
  let start: ScreenPoint
  /// Where the part of the window that was pressed is now. A command takes it along with the window.
  private(set) var pressedPart: ScreenPoint
  private var pointer: ScreenPoint
  private var lastLook: ContinuousClock.Instant
  private var firstMove: ContinuousClock.Instant?
  private var hasAskedAboutTitleArea = false
  /// Nil until its app has answered.
  private var beganInTitleArea: Bool?
  private var hasSeenMotion = false
  private var hasPointerTravelled = false
  private var hasSeenNewSize = false
  private var isSnapKeyHeld = false
  private var hasStoppedSnapping = false
  private var isSpanning = false
  /// The zone under the pointer, or all those touched since the span key went down.
  private var target: ZoneTarget?
  /// Nil unless the pointer is at an edge with no key held.
  private var edgeRest: EdgeRest?
  /// Whether the pointer has been away from the edges. Until then the window is only held there.
  private var hasLeftEdges = false

  init(
    of window: Window, at point: ScreenPoint, freeFrame: ScreenRect?, unsnaps: Bool,
    over stages: [Stage], keys: DragKeys, snapsAtEdges: Bool,
    grabbedWith chord: ModifierKeys? = nil, now: ContinuousClock.Instant
  ) {
    grab = chord.map { Grab(origin: window.frame.origin, pointer: point, keys: $0) }
    self.keys = keys
    self.snapsAtEdges = snapsAtEdges
    self.window = window.id
    self.freeFrame = freeFrame
    pickedUpFrame = window.frame
    unsnap = unsnaps ? .possible : .over
    self.stages = stages
    restingFrame = window.frame
    hiddenOverlays = stages.map { ZoneOverlay(display: $0.display, layout: $0.layout) }
    start = point
    pressedPart = point
    pointer = point
    lastLook = now
    hasLeftEdges = edgeUnderPointer == nil
  }

  mutating func movePointer(
    to point: ScreenPoint, holding held: ModifierKeys, at now: ContinuousClock.Instant
  ) {
    if firstMove == nil, point != start { firstMove = now }
    if point.isMoved(from: start) { hasPointerTravelled = true }
    if grab != nil, hasPointerTravelled { hasSeenMotion = true }
    pointer = point
    grab?.keys.formIntersection(held)
    let held = held.subtracting(grab?.keys ?? [])
    isSnapKeyHeld = !hasStoppedSnapping && held.contains(keys.snap)
    aim(spanning: isSnapKeyHeld && held.contains(keys.span))
    restAtEdge(holdingKeys: !held.isEmpty, at: now)
  }

  private mutating func restAtEdge(holdingKeys: Bool, at now: ContinuousClock.Instant) {
    guard snapsAtEdges, !hasStoppedSnapping else { return }
    let edge = edgeUnderPointer
    if edge == nil { hasLeftEdges = true }
    guard let edge, hasLeftEdges, !holdingKeys else {
      edgeRest = nil
      return
    }
    if edgeRest == nil { edgeRest = EdgeRest(at: pointer, target: edge, now: now) }
    edgeRest?.movePointer(to: pointer, target: edge, at: now)
  }

  /// How long until a pointer that stays where it is has rested at an edge. Nil when it is at none, or
  /// has already.
  func timeLeftAtEdge(at now: ContinuousClock.Instant) -> Duration? {
    guard let edgeRest, !edgeRest.isOver else { return nil }
    return edgeRest.timeLeft(at: now)
  }

  mutating func lookAtEdge(at now: ContinuousClock.Instant) {
    edgeRest?.look(at: now)
  }

  /// The edge the window snaps to when it is let go now.
  private var edgeTarget: EdgeTarget? {
    edgeRest.flatMap { $0.isOver ? $0.target : nil }
  }

  private var edgeUnderPointer: EdgeTarget? {
    guard let stage = stageUnderPointer, stage.layout != nil else { return nil }
    return EdgeTarget(at: pointer, on: stage.display, among: stages.map(\.display))
  }

  /// Takes on the layouts the displays use now, and those of `displays` that have changed. Where all
  /// zones stay as they were nothing changes, so a span goes on. Otherwise the target is the zone
  /// under the pointer.
  mutating func use(on displays: [Display] = [], _ layout: (Display) -> Layout?) {
    let latest = stages.map { stage in
      let display = displays.first { $0.id == stage.display.id } ?? stage.display
      return Stage(display: display, layout: layout(display), spacing: stage.spacing)
    }
    let zonesStay = zip(latest, stages).allSatisfy {
      $0.layout?.zones == $1.layout?.zones && $0.display.usableArea == $1.display.usableArea
    }
    stages = latest
    guard !zonesStay else { return }
    hiddenOverlays = latest.map { ZoneOverlay(display: $0.display, layout: $0.layout) }
    target = isSnapKeyHeld ? targetUnderPointer : nil
    if edgeUnderPointer == nil { edgeRest = nil }
  }

  /// Whether these are the displays the drag began over, with their zones still in the same places.
  func isOver(_ displays: [Display]) -> Bool {
    stages.map(\.display).haveSameAreas(as: displays)
  }

  /// Nothing snaps for the rest of this drag. It still moves the window, so it can still unsnap it.
  mutating func stopSnapping() {
    hasStoppedSnapping = true
    isSnapKeyHeld = false
    isSpanning = false
    target = nil
    edgeRest = nil
  }

  /// A span outlives places with no zone, such as the menu bar, but not a move to another display.
  private mutating func aim(spanning: Bool) {
    let under = isSnapKeyHeld ? targetUnderPointer : nil
    let wasSpanning = isSpanning
    isSpanning = spanning
    guard spanning, wasSpanning, let spanned = target,
      spanned.display == stageUnderPointer?.display.id ?? spanned.display
    else {
      target = under
      return
    }
    target?.zones.formUnion(under?.zones ?? [])
  }

  private var stageUnderPointer: Stage? {
    stages.first { $0.display.bounds.contains(pointer) }
  }

  private var targetUnderPointer: ZoneTarget? {
    guard let stage = stageUnderPointer,
      let zone = stage.layout?.zone(at: pointer, in: stage.display.usableArea)
    else { return nil }
    return ZoneTarget(display: stage.display.id, zones: [zone.id])
  }

  /// Whether the pointer has moved since the button went down.
  var hasBegun: Bool { firstMove != nil }

  /// Whether the button went down and up in about one spot, which moves and resizes nothing.
  var isClick: Bool { !hasPointerTravelled }

  /// Whether it is time to look where the window is, and if so counts it as done.
  mutating func shouldLook(at now: ContinuousClock.Instant) -> Bool {
    guard now - lastLook >= Self.timeBetweenLooks else { return false }
    lastLook = now
    return true
  }

  /// Where a grabbed window belongs now. Nil while it gets another size, and for one that its app
  /// moves.
  var grabbedOrigin: ScreenPoint? {
    guard let grab, hasPointerTravelled, unsnap != .underWay else { return nil }
    return ScreenPoint(
      x: grab.origin.x + pointer.x - grab.pointer.x, y: grab.origin.y + pointer.y - grab.pointer.y)
  }

  mutating func see(windowAt frame: ScreenRect) {
    // Until the pointer has moved the window with it, any other move is a command's or the app's.
    // Of a grabbed window it is known without looking.
    guard hasPointerTravelled, grab == nil else { return }
    let hasNewSize = frame.width != restingFrame.width || frame.height != restingFrame.height
    if hasNewSize {
      // Resizing from the left or top moves the window too, but then its size changes every time.
      restingFrame = frame
      // Not the person's doing when the window has just been asked to take its free size.
      if unsnap != .underWay { hasSeenNewSize = true }
    } else if frame.origin.isMoved(from: restingFrame.origin) {
      hasSeenMotion = true
    }
  }

  /// A command put the window here while it was held, so this move is not the person's.
  mutating func hear(placedAt frame: ScreenRect) {
    pressedPart = ScreenPoint(
      x: pressedPart.x + frame.x - restingFrame.x, y: pressedPart.y + frame.y - restingFrame.y)
    restingFrame = frame
    goOn(from: frame.origin)
  }

  /// A grabbed window was put here, and from now on follows the pointer from there.
  private mutating func goOn(from origin: ScreenPoint) {
    grab?.origin = origin
    grab?.pointer = pointer
  }

  /// Whether it is time to give the window its free size back on the way, and if so counts that as
  /// put in line.
  mutating func shouldUnsnap() -> Bool {
    guard unsnap == .possible, isDueToUnsnap else { return false }
    unsnap = .inLine
    return true
  }

  /// The turn has come. Nil if it is no longer due, as when the snap key is down again.
  mutating func beginUnsnap() -> ScreenRect? {
    unsnap = isDueToUnsnap ? .underWay : .possible
    return unsnap == .underWay ? unsnappedFrame : nil
  }

  mutating func endUnsnap(isDone: Bool) {
    if isDone, let frame = unsnappedFrame { goOn(from: frame.origin) }
    unsnap = .over
  }

  /// Not while the snap key is held, as the window may then be headed for a zone.
  private var isDueToUnsnap: Bool { !isSnapKeyHeld && unsnappedFrame != nil }

  /// The frame for a window that has been dragged out of its zones: its free size, under the pointer.
  /// Nil until it is time for it, and once the window has been given it. When the button is let go
  /// before its app has answered, it is still to be given, as the app may yet put the window where the
  /// pointer was before.
  var unsnappedFrame: ScreenRect? {
    guard hasSeenMotion, let size = sizeToRestore else { return nil }
    return pickedUpFrame.resized(toSizeOf: size, heldAt: start, under: pointer)
  }

  /// The frame for a window that took its free size too late and lies beside the pointer, where the
  /// drag would leave it. Nil when it is where it belongs.
  func correction(ofWindowAt frame: ScreenRect) -> ScreenRect? {
    guard let wanted = unsnappedFrame, frame.origin.isMoved(from: wanted.origin) else {
      return nil
    }
    return wanted
  }

  /// A rectangle of the size the window would get back, if this drag turns out to move it.
  private var sizeToRestore: ScreenRect? {
    guard unsnap != .over, !hasSeenNewSize, let freeFrame,
      !freeFrame.hasSize(of: pickedUpFrame)
    else { return nil }
    return freeFrame
  }

  /// Whether this drag moves the window, as far as is known. One that has only changed its size is
  /// being resized, wherever its app says the drag began.
  var isMoving: Bool { hasSeenMotion || (beganInTitleArea == true && !hasSeenNewSize) }

  /// Whether it is time to ask if the drag began in the title area. True at most once for a drag.
  mutating func shouldAskAboutTitleArea(at now: ContinuousClock.Instant) -> Bool {
    guard !isMoving, isSnapKeyHeld || edgeTarget != nil, !hasAskedAboutTitleArea,
      mayHaveBegunInTitleArea,
      let firstMove, now - firstMove >= Self.timeWithoutMotion
    else { return false }
    hasAskedAboutTitleArea = true
    return true
  }

  /// Whether it is open where the drag began, and the pointer has come so far that it matters.
  var mayHaveBegunInTitleArea: Bool {
    beganInTitleArea == nil && !hasSeenNewSize
      && pointer.distance(to: start) >= Self.distanceWithoutMotion
  }

  /// A drag that began in the title area moves the window, even when the app does not say so.
  mutating func hear(beganInTitleArea: Bool) {
    self.beganInTitleArea = beganInTitleArea
  }

  /// Empty until a window is really being moved.
  var overlays: [ZoneOverlay] {
    guard isMoving, !hasStoppedSnapping else { return [] }
    guard isSnapKeyHeld else { return overlaysAtEdge }
    return zip(hiddenOverlays, stages).map { overlay, stage in
      var overlay = overlay
      overlay.isShown = overlay.hasLayout
      if let target, overlay.display == target.display {
        overlay.targets = target.zones
        let zones = stage.layout?.zones.filter { target.zones.contains($0.id) } ?? []
        overlay.targetFrame = ScreenRect(around: zones.map(stage.area.frame))
      }
      return overlay
    }
  }

  private var overlaysAtEdge: [ZoneOverlay] {
    guard let edgeTarget else { return hiddenOverlays }
    return zip(hiddenOverlays, stages).map { overlay, stage in
      guard overlay.display == edgeTarget.display else { return overlay }
      var overlay = overlay
      overlay.isShown = true
      overlay.showsZones = false
      overlay.targetFrame = stage.area.frame(of: edgeTarget.part)
      return overlay
    }
  }

  /// What letting go now would do.
  var drop: Drop? { isMoving ? dropIfMoving : nil }

  /// Whether letting go now places the window, should it turn out to be moving.
  var mayDrop: Bool { dropIfMoving != nil }

  private var dropIfMoving: Drop? {
    let landing =
      target.map(Drop.Landing.zones) ?? edgeTarget.map(Drop.Landing.edge)
      ?? sizeToRestore.map { _ in .freeSize }
    return landing.map {
      Drop(window: window, landing: $0, frameBeforeMove: hasSeenMotion ? nil : restingFrame)
    }
  }
}
