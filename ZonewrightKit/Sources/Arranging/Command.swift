import DesktopKit
import Library
import ZoneModel

/// Everything the user can ask for, however they ask for it.
public enum Command: Hashable, Sendable {
  /// The display is named because two displays can use the same layout.
  case snap(WindowID, [ZoneID], DisplayID)
  case moveToZone(Int, DisplayID?)

  case step(Direction)
  case expand(Direction)
  case shrink(Direction)
  case swap(Direction)
  case cycleWindows(Direction)

  case position(FixedPosition)
  case moveToDisplay(DisplayTarget)
  case showPalette
  /// Like `snap`, but to a part of the display that no layout is needed for.
  case snapToPart(WindowID, DisplayPart, DisplayID)

  /// With a display named, this is that display's own layout. Without one, it is whichever counts
  /// where the focused window is: the Space's, if it has one of its own, or the display's.
  case switchLayout(LayoutID, DisplayID?)
  /// Gives a Space a layout of its own on a display, or with none that of the display again.
  case switchSpaceLayout(LayoutID?, SpaceID, DisplayID)
  /// Gives a display its own layout, and has the Space that shows there use it too.
  case switchWholeDisplay(LayoutID, DisplayID)
  /// Changes the zones that show on a display now, whether its Space has a layout of its own or not.
  case showLayout(LayoutID, DisplayID)
  case cycleLayout
  case activateProfile(ProfileID)

  /// On the display of the focused window.
  case fillLayout
  case fillDisplay(DisplayID)
  case gatherStrays
  /// Keeps the windows on screen as a scene of this name.
  case saveScene(String)
  /// Takes the windows on screen into a scene that is there.
  case updateScene(SceneID)
  case restoreScene(SceneID)

  case toggleFocusMode
  case resetZoneSizes
}

/// A part of a display that does not depend on the layout.
public enum FixedPosition: Hashable, Sendable {
  case leftHalf
  case rightHalf
  case topHalf
  case bottomHalf
  case firstThird
  case centerThird
  case lastThird
  case fill
  case center
  case maximizeHeight
  case maximizeWidth
  case almostMaximize
  case larger
  case smaller
  case restoreLast
}

/// A part of a named display, for a window that need not be the focused one.
public enum DisplayPart: Hashable, Sendable {
  case half(Side)
  case fill
}

/// Displays are ordered left to right, then top to bottom, and the order goes round: the last is
/// followed by the first.
public enum DisplayTarget: Hashable, Sendable {
  case previous
  case next
  case display(DisplayID)
}
