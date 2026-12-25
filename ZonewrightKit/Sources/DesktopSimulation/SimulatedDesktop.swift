import DesktopKit
import Foundation
import Synchronization
import ZoneModel

/// A desktop held in memory. The contract suite keeps it honest against real macOS.
public final class SimulatedDesktop: Desktop {
  struct State {
    var access: SimulatedAccess
    var displays: [Display]
    var windows: [SimulatedWindow]
    var focusedWindow: WindowID?
    var isOwnAppInFront = false
    var windowsOfQuitApps: Set<WindowID> = []
    var accessWaits = 0
    var installedApps: [AppID: [SimulatedWindow]] = [:]
    var appsOpened: [AppID] = []
    var afterNextWindowList: (@Sendable () async -> Void)?
    var afterNextSnapshot: (@Sendable () async -> Void)?
    var afterNextAccessRead: (@Sendable () -> Void)?
    var beforeNextFocusAnswer: (@Sendable () async -> Void)?
    var listeners: [UUID: AsyncStream<DesktopEvent>.Continuation] = [:]
    var openingListeners: [UUID: AsyncStream<OpenedWindow>.Continuation] = [:]
    var press: SimulatedPress?
    var placementNumbers: [WindowID: Int] = [:]
    var landings: [WindowID: Landing] = [:]
    var isSettlingHeld = false
    var afterNextPlacement: (@Sendable () async -> Void)?
    var placementsAsked: [Placement] = []
    var heldPlacements: [Placement] = []
    var isHandBackHeld = false
    var resizes: [Placement] = []
    var framesAfterResizes: [[WindowID: ScreenRect]] = []
    var appsHeldUp: Set<AppID> = []
    var resizesUnderWay: [AppID?: Int] = [:]
    var mostResizesAtOnce = 0
    var beforeNextHeldPlacement: (@Sendable () async -> Void)?
    var frameReads = 0
    var afterNextFrameRead: (@Sendable () async -> Void)?
    var titleAreaQuestions = 0
    var greenButtonQuestions = 0
    var greenMenu = SimulatedGreenMenu()
    var beforeNextGreenButtonAnswer: (@Sendable () async -> Void)?
    var beforeNextTitleAreaAnswer: (@Sendable () async -> Void)?
    var isButtonDown = false
    var tilingSwitchesOn: Set<TilingSwitch> = []
    var isTilingLocked = false
    var inputReaders: [UUID: SimulatedInputReader] = [:]
    var grab: SimulatedGrab?
    var grabAnswers: [GrabAnswer] = []
    var areGrabAnswersHeld = false
    var heardByApps: [InputEvent] = []
    var heldMoves: [ScreenPoint] = []
    var pointerReaders: [UUID: AsyncStream<ScreenPoint>.Continuation] = [:]
    var pointer: ScreenPoint? = ScreenPoint(x: 0, y: 0)
    var keyReaders: [UUID: AsyncStream<HeldKeys>.Continuation] = [:]
    var heldKeys: ModifierKeys = []
    var lastPress: ContinuousClock.Instant?
    var dim: SimulatedDim?
    var beforeNextDim: (@Sendable () async -> Void)?
    var dimsAsked = 0

    /// Puts windows in front of the others, though never above a panel unless they are panels.
    mutating func putInFront(_ raised: [SimulatedWindow]) {
      let ids = Set(raised.map(\.id))
      let all = raised + windows.filter { !ids.contains($0.id) }
      dim?.behind.subtract(ids)
      windows = all.filter { $0.kind != .ordinary } + all.filter { $0.kind == .ordinary }
    }

    /// Returns those that readers of `openedWindows` are told of.
    mutating func open(
      _ opened: [SimulatedWindow], asAppStarts isAppStarting: Bool
    ) -> [OpenedWindow] {
      let before = Set(windows.map(\.id))
      putInFront(opened)
      return opened.filter { window in
        !before.contains(window.id) && window.kind == .ordinary && window.role == .standard
          && window.quirk != .unlisted && access.covers(window.app)
      }.map { OpenedWindow(window: $0.id, app: $0.app, isAppStarting: isAppStarting) }
    }

    mutating func raise(_ window: WindowID) {
      putInFront(windows.filter { $0.id == window })
    }

    mutating func bringForward(_ window: WindowID) {
      raise(window)
      focusedWindow = window
      isOwnAppInFront = false
    }
  }

  let state: Mutex<State>
  private let snapshotDelay: Duration
  let settlingTime: Duration

  /// Windows are listed front to back. A snapshot shows how things were before its delay. Windows
  /// that are placed take `settlingTime` to be confirmed.
  public init(
    access: SimulatedAccess = .allApps, displays: [Display], windows: [SimulatedWindow],
    focusedWindow: WindowID?, snapshotDelay: Duration = .zero,
    settlingTime: Duration = .zero
  ) {
    self.snapshotDelay = snapshotDelay
    self.settlingTime = settlingTime
    state = Mutex(
      State(access: access, displays: displays, windows: windows, focusedWindow: focusedWindow))
  }

  /// Opens windows in front of the others. One that is already open is replaced.
  public func open(_ windows: [SimulatedWindow], asAppStarts isAppStarting: Bool = false) {
    let (opened, listeners) = state.withLock { state in
      let opened = state.open(windows, asAppStarts: isAppStarting)
      return (opened, Array(state.openingListeners.values))
    }
    for listener in listeners {
      for window in opened { listener.yield(window) }
    }
  }

  public var openedWindows: AsyncStream<OpenedWindow> {
    AsyncStream { continuation in
      let listener = UUID()
      state.withLock { $0.openingListeners[listener] = continuation }
      continuation.onTermination = { [weak self] _ in
        self?.state.withLock { $0.openingListeners[listener] = nil }
      }
    }
  }

  /// A number that no open window has.
  public var nextWindow: WindowID {
    state.withLock { state in
      WindowID(rawValue: (state.windows.map(\.id.rawValue).max() ?? 0) + 1)
    }
  }

  /// How many readers of `openedWindows` there are.
  public var openingListeners: Int {
    state.withLock(\.openingListeners.count)
  }

  public func close(_ window: WindowID) {
    state.withLock { state in
      state.windows.removeAll { $0.id == window }
      if state.focusedWindow == window { state.focusedWindow = nil }
    }
  }

  /// Takes a window off screen without closing it, as minimizing does.
  public func hide(_ window: WindowID) {
    setOnScreen(false, window)
  }

  /// Brings a hidden window back.
  public func show(_ window: WindowID) {
    setOnScreen(true, window)
  }

  private func setOnScreen(_ isOnScreen: Bool, _ window: WindowID) {
    state.withLock { state in
      for index in state.windows.indices where state.windows[index].id == window {
        state.windows[index].isOnScreen = isOnScreen
      }
      if !isOnScreen, state.focusedWindow == window { state.focusedWindow = nil }
    }
  }

  /// Quits the app a window belongs to, which closes all its windows. An app without a bundle
  /// identifier has only the one window.
  public func quitApp(of window: WindowID) {
    state.withLock { state in
      let app = state.windows.first { $0.id == window }?.app
      let closed = state.windows.filter { $0.id == window || ($0.app != nil && $0.app == app) }
      state.windowsOfQuitApps.formUnion(closed.map(\.id))
      state.windows.removeAll { state.windowsOfQuitApps.contains($0.id) }
    }
    announce(.windowsChanged)
  }

  /// Plugs displays in or out, so that these are the ones connected.
  public func connect(_ displays: [Display]) {
    state.withLock { $0.displays = displays }
    announce(.displaysChanged)
  }

  /// Tells that a display shows another Space. Hide or show windows first to say which it has.
  public func changeSpaces() {
    announce(.spacesChanged)
  }

  /// Turns a display to another of its Spaces. Its windows stay, as if they were on every Space.
  public func show(_ space: SpaceID, on display: DisplayID) {
    state.withLock { state in
      state.displays = state.displays.map { shown in
        guard shown.id == display else { return shown }
        return Display(
          id: shown.id, name: shown.name, bounds: shown.bounds, usableArea: shown.usableArea,
          currentSpace: space, spaces: shown.spaces)
      }
    }
    announce(.spacesChanged)
  }

  private func announce(_ event: DesktopEvent) {
    let listeners = state.withLock { Array($0.listeners.values) }
    for listener in listeners { listener.yield(event) }
  }

  /// How many calls are waiting for access right now.
  public var accessWaits: Int {
    state.withLock(\.accessWaits)
  }

  public func setAccess(_ access: SimulatedAccess) {
    let isNewLevel = state.withLock { state in
      defer { state.access = access }
      return state.access.level != access.level
    }
    if isNewLevel { announce(.accessChanged) }
  }

  /// Moves or resizes a window the way a person does, which needs no access.
  public func move(_ window: WindowID, to frame: ScreenRect) {
    state.withLock { state in
      for index in state.windows.indices where state.windows[index].id == window {
        state.windows[index].frame = frame
      }
    }
  }

  /// Puts a window in front without giving it focus.
  public func raise(_ window: WindowID) {
    state.withLock { $0.raise(window) }
  }

  /// Focuses a window the way a person does, which needs no access.
  public func click(_ window: WindowID) {
    state.withLock { $0.bringForward(window) }
  }

  /// Tells that another app came to the front.
  public func activateApp() {
    announce(.windowsChanged)
  }

  /// Makes every open window of an app refuse to move.
  public func stopResponding(_ app: AppID) {
    state.withLock { state in
      for index in state.windows.indices where state.windows[index].app == app {
        state.windows[index].quirk = .refuses
      }
    }
  }

  public func snapshot() async -> DesktopSnapshot {
    let (snapshot, action) = state.withLock { state in
      defer { state.afterNextSnapshot = nil }
      let snapshot = DesktopSnapshot(
        access: state.access.level,
        displays: state.displays,
        windows: state.windows.filter { $0.isOnScreen && $0.kind == .ordinary }.map {
          Window(id: $0.id, app: $0.app, frame: $0.frame)
        })
      return (snapshot, state.afterNextSnapshot)
    }
    if snapshotDelay > .zero { try? await Task.sleep(for: snapshotDelay) }
    await action?()
    return snapshot
  }

  /// Runs something once, just after a snapshot has been taken and before the reader gets it.
  public func afterNextSnapshot(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.afterNextSnapshot = action }
  }

  public func openWindows(among windows: Set<WindowID>) async -> Set<WindowID> {
    state.withLock { windows.intersection($0.windows.map(\.id)) }
  }

  public func access() async -> Access {
    let (access, action) = state.withLock { state in
      defer { state.afterNextAccessRead = nil }
      return (state.access.level, state.afterNextAccessRead)
    }
    action?()
    return access
  }

  public func waitForAccess(toAppOf window: WindowID) async -> Bool {
    let app = state.withLock { state in
      state.accessWaits += 1
      return state.windows.first { $0.id == window }?.app
    }
    defer { state.withLock { $0.accessWaits -= 1 } }
    while !Task.isCancelled, !state.withLock({ $0.windowsOfQuitApps.contains(window) }) {
      if state.withLock({ $0.access.covers(app) }) { return true }
      try? await Task.sleep(for: .milliseconds(1))
    }
    return false
  }

  /// Runs something once, just after access has been read and before the reader gets the answer.
  public func afterNextAccessRead(_ action: @escaping @Sendable () -> Void) {
    state.withLock { $0.afterNextAccessRead = action }
  }

  public func focusedWindow() async -> WindowID? {
    let action = state.withLock { state in
      defer { state.beforeNextFocusAnswer = nil }
      return state.beforeNextFocusAnswer
    }
    await action?()
    return state.withLock { $0.isOwnAppInFront ? nil : $0.focusedWindow }
  }

  /// Runs something once before the app in front says which window has focus, as when it is slow.
  public func beforeNextFocusAnswer(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.beforeNextFocusAnswer = action }
  }

  /// Without a focused window, the app of the first window counts as the one in front.
  public func frontWindow() async -> WindowID? {
    state.withLock { state in
      guard !state.isOwnAppInFront else { return nil }
      let shown = state.windows.filter { $0.isOnScreen && $0.kind == .ordinary }
      let focused = shown.first { $0.id == state.focusedWindow } ?? shown.first
      return shown.first { $0.app == focused?.app }?.id
    }
  }

  public func focus(_ window: WindowID) async -> FocusResult {
    await waitWhileHeldUp(state.withLock { $0.windows.first { $0.id == window }?.app })
    return state.withLock { state in
      guard let window = state.windows.first(where: { $0.id == window }) else { return .gone }
      guard state.access.covers(window.app) else { return .needsAccess(window.app) }
      state.bringForward(window.id)
      return .focused
    }
  }

  public var events: AsyncStream<DesktopEvent> {
    AsyncStream { continuation in
      let listener = UUID()
      state.withLock { $0.listeners[listener] = continuation }
      continuation.onTermination = { [weak self] _ in
        self?.state.withLock { $0.listeners[listener] = nil }
      }
    }
  }
}
