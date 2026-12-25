import DesktopKit
import ZoneModel

/// The windows the contract suite works with. It touches no others.
public enum FixtureWindow: String, CaseIterable, Codable, Sendable {
  case normal
  case minimumSize
  case fixedSize
  /// Takes any frame, but only a moment after it is asked to.
  case movesLate
  /// Takes any frame at once, then grows back to its minimum size a moment later.
  case correctsSizeLate
}

/// A panel the contract suite floats over a fixture window. No snapshot lists it.
public enum FixturePanel: String, Sendable {
  case solid
  /// Lets the pointer through, as Zonewright's own overlay does.
  case clickThrough
}

/// What the fixture app can open besides its usual windows. They go with the next `openWindows`.
public enum ExtraWindow: String, Sendable {
  case standard
  case dialog
  /// Opens on the normal window.
  case sheet
  /// Joins the normal window.
  case tab
}

/// Sizes of the fixture windows, title bar included.
public enum FixtureSize {
  public static let start = (width: 480.0, height: 320.0)
  public static let minimum = (width: 700.0, height: 500.0)
  public static let fixed = (width: 420.0, height: 300.0)
}

/// A desktop together with an app whose windows the checks may move and close.
public protocol ContractStage: Sendable {
  var desktop: any Desktop { get }
  var fixtureApp: AppID { get }

  /// Closes the fixture windows that are open and opens a fresh set.
  func openWindows() async throws -> [FixtureWindow: WindowID]

  /// Returns once it is on screen.
  func open(_ window: ExtraWindow) async throws -> WindowID

  func close(_ window: FixtureWindow) async throws

  /// Takes a window off screen without closing it, as minimizing does.
  func hide(_ window: FixtureWindow) async throws

  /// Minimizes a window, and returns once it is off screen.
  func minimize(_ window: FixtureWindow) async throws

  /// Hides the fixture app, and returns once its windows are off screen.
  func hideApp() async throws

  /// Puts a window in front of the others without giving it focus.
  func raise(_ window: FixtureWindow) async throws

  /// Floats a panel over all of a window, until the next `openWindows`.
  func cover(_ window: FixtureWindow, with panel: FixturePanel) async throws -> WindowID

  /// Which of these windows are on screen with the desktop's dimming over them.
  func dimmed(among windows: Set<WindowID>) async throws -> Set<WindowID>

  /// Brings the fixture app to the front, as a click on one of its windows does. Needs no access.
  func activate() async throws

  /// Brings the app whose desktop is checked to the front, as opening one of its links does.
  func bringOwnAppForward() async throws

  /// Turns every switch for window tiling on, in a copy of the settings. The checks must never change
  /// those of the Mac they run on.
  func turnOnTiling() async throws

  /// Whether macOS shows its own menu of a green button. Used only by the drag checks.
  func isGreenButtonMenuShown() async throws -> Bool

  /// The keys held at each click that the green button of the normal window has acted on since
  /// `openWindows`, in order. The button does nothing else.
  func greenButtonClicks() async throws -> [ModifierKeys]

  /// Used only by the drag checks.
  var pointer: any ContractPointer { get }

  /// Makes the fixture app ignore everything for a few seconds.
  func stopResponding() async throws
}

/// Does what a person does with the main pointer button. On real macOS this moves the real pointer.
public protocol ContractPointer: Sendable {
  /// With no button down, over a fixture window.
  func move(to point: ScreenPoint) async throws
  func press(at point: ScreenPoint, holding keys: ModifierKeys) async throws
  /// Moves in small steps, as a hand does. The same point again changes only the held keys.
  func drag(to point: ScreenPoint, holding keys: ModifierKeys) async throws
  func release(at point: ScreenPoint, holding keys: ModifierKeys) async throws
  /// Holds these modifier keys and no others, with no button down.
  func holdKeys(_ keys: ModifierKeys) async throws
  func pressEscape() async throws
}
