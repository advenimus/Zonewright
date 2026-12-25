import DesktopKit
import Library
import Observation
import ZoneModel

/// The one entry point for everything that moves windows.
///
/// This holds only what it knows. Each family of commands lives in a file or folder of its own and is
/// reached from `run`. One that has more to remember keeps it here in a value of its own, such as
/// `dividers`. What happens on the desktop comes in through `followDesktop`.
@MainActor
@Observable
public final class Arranger {
  /// Nil until it has been read for the first time.
  public internal(set) var access: Access?

  /// What to ask the person for now, or nil when there is nothing to ask.
  public internal(set) var accessRequest: AccessRequest?

  /// The zones to draw, one entry for each display, while a window is dragged or a layout is
  /// previewed. Empty otherwise.
  public internal(set) var overlays: [ZoneOverlay] = []

  /// The snap palette while it is open, or nil.
  public internal(set) var palette: SnapPalette?

  /// The menu bar panel while it is open, or nil.
  public internal(set) var panel: MenuPanel?
  /// The banners of the panel that the person has looked into.
  var lookedInto: Set<PanelBanner> = []

  /// The divider the pointer rests on or drags, or nil when there is none.
  public internal(set) var dividerHandle: DividerHandle?

  /// The switches for macOS window tiling that were on when last read.
  var tilingSwitchesOn: Set<TilingSwitch> = []
  /// Those of them that stayed on when the person asked to turn them off.
  var tilingThatStayedOn: Set<TilingSwitch> = []

  /// Whether resting the pointer on a window's green button offers zones for that window.
  public var offersZonesOnGreenButton = false { didSet { watchForGreenButtons() } }

  /// What the pointer resting on a green button offers, or nil when there is nothing to show.
  public internal(set) var greenPicker: GreenPicker?

  /// Whether holding the snap key on its own shows the zones.
  public var holdPreview = HoldPreview() {
    didSet { if holdPreview.isOn != oldValue.isOn { watchForHeldSnapKey() } }
  }

  /// Whether everything but the window in use is dimmed. It needs no access.
  public var focusMode = FocusMode() {
    didSet { if focusMode != oldValue { followFocus() } }
  }

  /// Whether a link may run an action. A link that offers a layout works either way.
  public var runsLinkActions = false

  /// The connected displays, as last read while following the desktop.
  public internal(set) var displays: [Display] = []

  /// Where the layouts are, and which one each display and Space uses.
  public let library: Library

  /// How windows snap. The gap and margin count from the next placement, dividers at once, and the
  /// rest from the next drag.
  public var snapSettings = SnapSettings() {
    didSet {
      if DragKeys(oldValue) != dragKeys { letGrabWindows() }
      if snapSettings.showsDividers != oldValue.showsDividers { watchForDividers() }
    }
  }

  /// Held while dragging any part of a window, moves the window. Nil when that is off.
  public var dragChord: DragChord? { didSet { letGrabWindows() } }

  /// Whether the display profile follows the displays that are connected.
  public var switchesProfiles = true {
    didSet {
      guard switchesProfiles, !oldValue else { return }
      chooseProfileAgain(keeping: library.activeProfile)
    }
  }

  /// Whether a Space can have a layout of its own. The choices are kept while it is off.
  public var usesSpaceLayouts = true {
    didSet { if usesSpaceLayouts != oldValue { layoutsDidChange() } }
  }

  /// Whether `onSpaceChange` gets a layout to name.
  @ObservationIgnored public var showsLayoutNames = true

  /// Hears what came of each window dropped in a zone or at an edge.
  @ObservationIgnored public var onDrop: (Outcome) -> Void = { _ in }

  /// Hears what came of each switch of profile that nobody chose.
  @ObservationIgnored public var onProfileSwitch: (Outcome) -> Void = { _ in }

  /// Hears what came of each scene that a profile brought.
  @ObservationIgnored public var onSceneRestore: (Outcome) -> Void = { _ in }

  /// Hears what came of each new window that a rule or its layout had a zone for.
  @ObservationIgnored public var onNewWindow: (Outcome) -> Void = { _ in }

  /// Hears that a display turned to another Space, with the layout to name there. That is nil when
  /// neither this Space nor the last has one of its own, in full screen, and when names are off.
  @ObservationIgnored public var onSpaceChange: (Display, Layout?) -> Void = { _, _ in }

  /// Hears that a dragged window would now land in another place than before, for the trackpad's tick.
  @ObservationIgnored public var onNewTarget: () -> Void = {}

  let desktop: any Desktop
  let turns = Turns()
  let now: @MainActor () -> ContinuousClock.Instant
  let displaysSettle: @MainActor () async throws -> Void
  var requestLimit = AccessRequestLimit()
  @ObservationIgnored var freeFrames = FreeFrames() { didSet { watchForDividers() } }
  @ObservationIgnored var dividers = DividerWatch()
  @ObservationIgnored var smallestSizes = SmallestSizes()
  @ObservationIgnored var greenButtons = GreenButtonWatch()
  @ObservationIgnored var halfCycle: HalfCycle?
  @ObservationIgnored var hasSaidLinkActionsAreOff = false
  @ObservationIgnored var fillRun = FillRun()
  @ObservationIgnored var drag: WindowDrag?
  @ObservationIgnored var preview: LayoutPreview?
  @ObservationIgnored var hold = HoldWatch()
  @ObservationIgnored var focus = FocusWatch()
  @ObservationIgnored var dragging = DragWatch()
  @ObservationIgnored var movesUnderWay: [WindowID: MoveUnderWay] = [:]
  /// How many moves have come to an end so far.
  @ObservationIgnored var endedMoves = 0
  @ObservationIgnored var newWindows = NewWindowWatch()
  /// The apps of each scene that is being restored, by the number of the restore.
  @ObservationIgnored var appsOfScenes: [Int: Set<AppID>] = [:]
  /// How many scene restores have begun.
  @ObservationIgnored var sceneRestores = 0
  @ObservationIgnored var displayWatch = DisplayWatch()
  @ObservationIgnored var accessWait: Task<Void, Never>?

  /// `now` must keep counting while the Mac sleeps, as `ContinuousClock` does. `displaysSettle`
  /// returns once displays that changed can be taken to have stopped, and throws when cancelled.
  public init(
    desktop: any Desktop, library: Library,
    now: @escaping @MainActor () -> ContinuousClock.Instant = { .now },
    displaysSettle: @escaping @MainActor () async throws -> Void = Arranger.waitForDisplaysToSettle
  ) {
    self.displaysSettle = displaysSettle
    self.desktop = desktop
    self.library = library
    self.now = now
    displayWatch.settled = library.settledDisplays
    library.onChange { [weak self] in
      self?.layoutsDidChange()
      self?.letGrabWindows()
      self?.watchForNewWindows()
    }
  }
}
