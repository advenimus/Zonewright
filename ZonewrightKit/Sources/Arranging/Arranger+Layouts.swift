import DesktopKit
import Library
import ZoneModel

extension Arranger {
  /// With no display named, this changes the layout in use where the focused window is.
  func switchLayout(to layout: LayoutID, on display: DisplayID?) async -> Outcome {
    guard let display else {
      return await actOnFocusedLayout { display, _ in switchLayoutInUse(to: layout, on: display) }
    }
    guard await desktop.snapshot().displays.contains(where: { $0.id == display }) else {
      return .nothingToDo(.noSuchDisplay)
    }
    return save { () throws(LibraryError) in try library.assign(layout, to: display) }
  }

  func showLayout(_ layout: LayoutID, on displayID: DisplayID) async -> Outcome {
    await refreshDisplays()
    guard let display = displays.first(where: { $0.id == displayID }) else {
      return .nothingToDo(.noSuchDisplay)
    }
    return switchLayoutInUse(to: layout, on: display)
  }

  func cycleLayout() async -> Outcome {
    await actOnFocusedLayout { display, current in
      switchLayoutInUse(to: layout(after: current).id, on: display)
    }
  }

  /// The last is followed by the first.
  func layout(after current: Layout) -> Layout {
    let layouts = library.layouts
    let place = layouts.firstIndex { $0.id == current.id } ?? 0
    return layouts[(place + 1) % layouts.count]
  }

  /// Runs a command on the display holding the focused window and the layout in use there.
  private func actOnFocusedLayout(_ action: (Display, Layout) -> Outcome) async -> Outcome {
    await actOnFocusedWindow { window, _ in
      // A turn to another Space is told of first, or that news would take this switch's name away.
      // Read last, as the Space can change while the app in front is asked for its window.
      await refreshDisplays()
      guard let display = displays.display(holding: window.frame) else {
        return .nothingToDo(.noSuchDisplay)
      }
      guard let layout = layout(for: display) else { return .nothingToDo(.fullScreenSpace) }
      return action(display, layout)
    }
  }

  func save(_ choice: () throws(LibraryError) -> Void) -> Outcome {
    guard !Task.isCancelled else { return .nothingToDo(.cancelled) }
    do {
      try choice()
      return .done
    } catch LibraryError.noSuchLayout {
      return .nothingToDo(.noSuchLayout)
    } catch LibraryError.noSuchScene {
      return .nothingToDo(.noSuchScene)
    } catch {
      return .refused(.notSaved)
    }
  }

  /// Without zones in full screen.
  func zonedArea(of display: Display) -> ZonedArea {
    ZonedArea(
      zones: layout(for: display)?.zones ?? [], usableArea: display.usableArea,
      spacing: snapSettings.spacing)
  }

  /// A display's usable area with the gap and margin the person chose.
  func spacedArea(of display: Display) -> SpacedArea {
    SpacedArea(display.usableArea, spacing: snapSettings.spacing)
  }

  /// What tells which zones a window is in: the frame it was last asked to take, as its app may have
  /// changed that, or the one it has. `area` is that of the display the window is on.
  func zoneFrame(of window: Window, in area: ZonedArea) -> ScreenRect {
    if let place = movesUnderWay[window.id]?.place { return place.frame(in: area) ?? place.frame }
    return freeFrames.zone(of: window, in: area) ?? window.frame
  }
}

extension DesktopSnapshot {
  /// The windows a display holds, front to back.
  func windows(on display: Display) -> [Window] {
    windows.filter { displays.display(holding: $0.frame)?.id == display.id }
  }
}
