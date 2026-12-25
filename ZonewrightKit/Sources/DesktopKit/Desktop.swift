import ZoneModel

/// The only way the app sees or changes what is on screen.
public protocol Desktop: Sendable {
  /// Reads only what macOS itself knows, so it never waits for another app.
  func snapshot() async -> DesktopSnapshot

  func access() async -> Access

  /// Which of these windows are still open, on screen or not. A snapshot lists only those on screen.
  func openWindows(among windows: Set<WindowID>) async -> Set<WindowID>

  /// The apps that have a window open, on screen or not. Zonewright and apps without a bundle
  /// identifier are left out. An app may be named whose windows no person would call one.
  func appsWithWindows() async -> Set<AppID>

  /// Every window of these apps that is open, hidden and minimized ones too. A window on another
  /// Space may be left out. This may wait for the apps.
  func windows(of apps: Set<AppID>) async -> AppWindows

  /// Brings back a window that is hidden with its app or minimized, and returns once it is on
  /// screen. A window can be placed only while it is.
  func reveal(_ window: WindowID) async -> RevealResult

  /// Where a window is now, on screen or not, or nil once it is closed. Cheap enough to ask many
  /// times a second, and it needs no access.
  func frame(of window: WindowID) async -> ScreenRect?

  /// The window that a press at a point goes to, or nil when there is none. It can be one that a
  /// snapshot leaves out, such as a floating panel, the menu bar or the Dock. Windows that let the
  /// pointer through do not count.
  func windowHit(at point: ScreenPoint) async -> WindowID?

  /// Whether a press at a point takes hold of the window to move it, as on a title bar, rather than
  /// of something in it. This may wait for the window's app, and is false when the app does not
  /// answer or may not be controlled.
  func isTitleArea(_ point: ScreenPoint, of window: WindowID) async -> Bool

  /// The green button under a point, when it belongs to the window of another app in front there.
  /// Nil for a window in full screen, while macOS shows its own menu of a green button, and when the
  /// app does not answer or may not be controlled. This may wait for the app, so ask only once the
  /// pointer rests.
  func greenButton(at point: ScreenPoint) async -> GreenButton?

  /// Keeps macOS from opening its own menu at a green button while the pointer rests there. Nil lets
  /// it open again. Until then `greenButton(at:)` does not find the button.
  ///
  /// A menu that is open already stays open. A press goes to the button as it always would, and ends
  /// this.
  @MainActor func holdBackMenu(of button: GreenButton?)

  /// Waits until the app a window belongs to may be controlled, and returns true. Returns false when
  /// the app quits or the task is cancelled first.
  func waitForAccess(toAppOf window: WindowID) async -> Bool

  /// Where the pointer is, which needs no access. Nil when macOS does not say.
  func pointerLocation() async -> ScreenPoint?

  /// The window that keyboard commands act on. This may wait for the app in front.
  ///
  /// For an app that does not answer, or that Zonewright may not control, this is its front window,
  /// so the person can still be told which app it is about.
  func focusedWindow() async -> WindowID?

  /// The first window of the app in front, as macOS lists them. It can be another than
  /// `focusedWindow`, but this never waits for the app, and is the same while a panel of Zonewright
  /// has the keys. Nil when Zonewright is in front, or an app without a window on screen.
  func frontWindow() async -> WindowID?

  /// The window the person is using, which unlike `focusedWindow` may be one of Zonewright's own.
  /// Nil when there is none, as with only the desktop in front. It needs no access, though without it
  /// this is the front window of the app in front.
  func windowInUse() async -> WindowID?

  /// Darkens every display behind a window, or with nil takes the darkening away. The pointer goes
  /// through it. Returns false, and leaves nothing darkened, when the window is not on screen.
  ///
  /// Windows that come to the front afterwards are not darkened, so ask again whenever the window
  /// the person is using may have changed. It needs no access.
  @discardableResult
  func dim(_ dimming: Dimming?) async -> Bool

  /// Nil while macOS keeps keys to itself, as during a password. It needs no access.
  func handState() async -> HandState?

  /// Asks windows to take new frames, and returns once their apps have been asked. The task ends when
  /// each window has settled, with one result for each placement, in the same order.
  ///
  /// The windows may be placed again before that. The later placement then takes over at once, and
  /// the earlier one ends as superseded. Until a window has settled, its frame can be anything.
  func beginPlacing(_ placements: [Placement]) async -> Task<[PlacementResult], Never>

  /// Gives a window the person is dragging a new size and place. Unlike `beginPlacing`, it asks once,
  /// without waiting for the window to settle or keeping it on screen, as the drag goes on moving it.
  /// It too takes over from an earlier placement.
  func placeHeld(_ placement: Placement) async -> PlacementResult

  /// Moves a window the person has grabbed, and leaves its size alone. It asks once, without waiting
  /// for the window to arrive, and takes over from an earlier placement.
  func moveHeld(_ window: WindowID, to origin: ScreenPoint) async -> PlacementResult

  /// Resizes a window while the person drags the divider at one of its sides. Like `placeHeld` it asks
  /// once, without waiting for the window to settle, and takes over from an earlier placement. `edge`
  /// is the side away from the divider, and it stays where the frame has it even when the window takes
  /// another size.
  func resizeHeld(_ placement: Placement, keeping edge: ScreenEdge) async -> PlacementResult

  /// When Zonewright itself is in front, as it can be once a link is opened, puts the app that was
  /// there before it back, and returns once that is so. Does nothing when another app is in front.
  /// It needs no access.
  func handBackFront() async

  /// Gives a window focus and brings it to the front, and returns once that is so.
  func focus(_ window: WindowID) async -> FocusResult

  /// Throws `DesktopError.appNotFound` when the app is not installed.
  func open(_ app: AppID) async throws

  /// Which of the switches for window tiling are on in macOS.
  func tilingSwitchesOn() async -> Set<TilingSwitch>

  /// Turns switches of macOS itself off, for every app. A Mac that is managed may keep them on.
  func turnOffTiling(_ switches: Set<TilingSwitch>) async

  /// Each call returns a stream of its own.
  var events: AsyncStream<DesktopEvent> { get }

  /// Each window that an app opens from now on, once it is on screen. Told of are only standard
  /// windows, not sheets, dialogs, panels or tabs, and only those of apps that may be controlled. A
  /// window that comes back from being hidden, minimized or on another Space was not opened. Each call
  /// returns a stream of its own.
  ///
  /// It takes some work for each running app, so read it only while new windows matter.
  var openedWindows: AsyncStream<OpenedWindow> { get }

  /// The person's input in other apps, which needs no access apart from Escape. Each call returns a
  /// sequence of its own, for one reader.
  @MainActor var input: InputEvents { get }

  /// Where the pointer goes over other apps' windows while no button is down, which needs no access.
  /// Each call returns a stream of its own. macOS wakes Zonewright for every move, so read it only
  /// while there is something to look for. A slow reader gets only the newest place.
  @MainActor var pointerMoves: AsyncStream<ScreenPoint> { get }

  /// The modifier keys held down, each time they change, over any app's windows and Zonewright's
  /// own, which needs no access. Nothing else is told of the keyboard. Each call returns a stream of
  /// its own.
  @MainActor var modifierKeyChanges: AsyncStream<HeldKeys> { get }
}

extension Desktop {
  /// Places windows and waits until they have settled.
  public func place(_ placements: [Placement]) async -> [PlacementResult] {
    await beginPlacing(placements).value
  }
}

public enum DesktopError: Error, Hashable {
  case appNotFound(AppID)
}
