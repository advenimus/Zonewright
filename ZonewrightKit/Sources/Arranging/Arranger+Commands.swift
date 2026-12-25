import DesktopKit

extension Arranger {
  /// `window` takes the place of the focused one.
  public func perform(_ command: Command, on window: WindowID? = nil) async -> Outcome {
    let outcome = await turns.take {
      await Turn.$window.withValue(window) { await self.run(command) }
    }
    await followPanelWindow()
    return outcome
  }

  /// Only for a caller that holds a turn. Others use `perform`.
  func run(_ command: Command) async -> Outcome {
    // Only the same half again carries on from the size it gave last.
    if let cycle = halfCycle, command != .position(cycle.position) { halfCycle = nil }
    // Its own keys ignore a held Control and Option, so the zone shortcuts arrive here and have to
    // mean what the number means in the palette.
    if case .moveToZone(let number, nil) = command, palette != nil {
      guard let chosen = takeFromPalette(.zone(number)) else { return .nothingToDo(.noSuchZone) }
      return await run(chosen)
    }
    // It was opened for the desktop as it was before this command.
    closePalette()
    return switch command {
    case .moveToZone(let number, let displayID):
      await moveFocusedWindow(toZone: number, on: displayID)
    case .snap(let window, let zones, let display):
      await snap(window, to: zones, on: display)
    case .step(let direction):
      await stepFocusedWindow(direction)
    case .expand(let direction):
      await expandFocusedWindow(direction)
    case .shrink(let direction):
      await shrinkFocusedWindow(direction)
    case .swap(let direction):
      await swapFocusedWindow(direction)
    case .cycleWindows(let direction):
      await cycleWindows(direction)
    case .position(let position):
      await moveFocusedWindow(to: position)
    case .moveToDisplay(let target):
      await moveFocusedWindow(toDisplay: target)
    case .showPalette:
      await openPalette()
    case .snapToPart(let window, let part, let display):
      await snap(window, to: part, on: display)
    case .switchLayout(let layout, let display):
      await switchLayout(to: layout, on: display)
    case .switchSpaceLayout(let layout, let space, let display):
      await switchLayout(to: layout, of: space, on: display)
    case .switchWholeDisplay(let layout, let display):
      await switchWholeDisplay(to: layout, on: display)
    case .showLayout(let layout, let display):
      await showLayout(layout, on: display)
    case .cycleLayout:
      await cycleLayout()
    case .activateProfile(let profile):
      activateByHand(profile)
    case .fillLayout:
      await fillLayout()
    case .fillDisplay(let display):
      await fillLayout(on: display)
    case .gatherStrays:
      await gatherStrays()
    case .saveScene(let name):
      await saveScene(named: name)
    case .updateScene(let scene):
      await updateScene(scene)
    case .restoreScene(let scene):
      await restoreScene(scene)
    case .toggleFocusMode:
      toggleFocusMode()
    case .resetZoneSizes:
      await resetZoneSizes()
    }
  }
}
