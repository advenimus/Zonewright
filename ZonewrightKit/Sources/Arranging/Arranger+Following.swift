import DesktopKit

extension Arranger {
  /// Keeps up with access, displays and the person's drags until the task running it is cancelled.
  public func followDesktop() async {
    defer {
      stopFollowingDrags()
      displayWatch.settling?.cancel()
    }
    let events = desktop.events
    accessDidChange(to: await desktop.access())
    await refreshDisplays()
    switchProfileOnceDisplaysSettle()
    await readTiling()
    for await event in events {
      switch event {
      case .accessChanged: accessDidChange(to: await desktop.access())
      case .displaysChanged:
        closePanel()
        closeGreenPicker()
        await refreshDisplays()
        switchProfileOnceDisplaysSettle()
        await stopSnappingIfDisplaysDiffer()
        await hideDividerIfDisplaysDiffer()
      case .windowsChanged:
        await lookAtDraggedWindow()
        await forgetClosedWindows()
        // The person may come back from System Settings.
        await readTiling()
      case .spacesChanged:
        closePalette()
        closePanel()
        closeGreenPicker()
        turnFromDivider()
        await refreshDisplays()
      }
      lookForFocusChange()
    }
  }

  /// Reads the displays and their Spaces again. macOS does not tell when a Space that is not showing
  /// is added or removed, so whoever lists the Spaces asks for this first.
  public func refreshDisplays() async {
    let reading = displayWatch.beginReading()
    let latest = await desktop.snapshot().displays
    guard displayWatch.accept(reading), latest != displays else { return }
    let earlier = displays
    displays = latest
    closePalette()
    followSpaces(from: earlier)
  }
}
