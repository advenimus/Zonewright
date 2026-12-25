import DesktopKit
import ZoneModel

extension Arranger {
  /// How long the pointer stays on a line before its handle shows. Long enough not to flash when the
  /// pointer only crosses it.
  private static let restBeforeShowing = Duration.milliseconds(150)
  /// How often a shown handle is checked against windows that have come over it or gone.
  private static let timeBetweenLooks = Duration.milliseconds(250)

  /// Listens to the pointer only while there can be a divider, as every move wakes Zonewright.
  func watchForDividers() {
    dividers.possibleHandles = nil
    let isNeeded =
      snapSettings.showsDividers && dragging.events != nil && freeFrames.windows.count > 1
    if !isNeeded {
      dividers.pointerMoves?.cancel()
      dividers.pointerMoves = nil
      hideDivider()
    } else if dividers.pointerMoves == nil {
      let moves = desktop.pointerMoves
      dividers.pointerMoves = Task { [weak self] in
        for await point in moves { self?.pointerMoved(to: point) }
      }
    }
  }

  private func pointerMoved(to point: ScreenPoint) {
    dividers.pointer = point
    guard dividers.drag == nil, dividerHandle?.frame.contains(point) != true else { return }
    let isOnDivider = mayBeOnDivider(point)
    if dividerHandle != nil || !isOnDivider { hideDivider() }
    if isOnDivider, dividers.rest == nil {
      lookForDivider(after: Self.restBeforeShowing)
    }
  }

  /// Once a drag is over, its handle stays only if the pointer is still on a divider.
  func keepHandleUnderPointer() async {
    if await lookForDivider() {
      lookForDivider(after: Self.timeBetweenLooks)
    } else {
      hideDivider()
    }
  }

  private func lookForDivider(after rest: Duration) {
    dividers.rest?.cancel()
    dividers.rest = Task { [weak self] in
      try? await Task.sleep(for: rest)
      await self?.findPointer()
      await self?.showDividerWhileItLasts()
    }
  }

  /// Moves over Zonewright's own windows are not heard.
  private func findPointer() async {
    let now = await desktop.pointerLocation()
    if !Task.isCancelled, let now { dividers.pointer = now }
  }

  /// The pointer left the handle. Over Zonewright's own windows nothing else tells of it.
  public func leaveDivider() {
    if dividers.drag == nil { hideDivider() }
  }

  /// Also ends a drag, once the apps have answered what they were asked.
  func hideDivider() {
    dividers.drag?.stop()
    dividers.news?.yield()
    dividers.rest?.cancel()
    dividers.rest = nil
    dividers.found = nil
    if dividerHandle != nil { dividerHandle = nil }
  }

  private func mayBeOnDivider(_ point: ScreenPoint) -> Bool {
    let places =
      dividers.possibleHandles
      ?? Divider.possibleHandles(among: freeFrames.slots, thickness: DividerHandle.thickness)
    dividers.possibleHandles = places
    return places.contains { $0.contains(point) }
  }

  private func showDividerWhileItLasts() async {
    while !Task.isCancelled, await lookForDivider() {
      try? await Task.sleep(for: Self.timeBetweenLooks)
    }
    guard !Task.isCancelled else { return }
    hideDivider()
    // macOS does not tell of windows that close.
    await forgetClosedWindows()
  }

  /// Returns whether there is a divider under the pointer.
  private func lookForDivider() async -> Bool {
    let snapshot = await plannedSnapshot()
    guard !Task.isCancelled, let pointer = dividers.pointer else { return false }
    let slots = freeFrames.slots(of: snapshot.windows)
    let found = FoundDivider(at: pointer, among: slots, in: snapshot)
    dividers.found = found
    let handle = found.map {
      DividerHandle(axis: $0.divider.axis, frame: $0.handle, isDragged: false)
    }
    if handle != dividerHandle { dividerHandle = handle }
    return handle != nil
  }
}
