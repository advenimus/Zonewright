import DesktopKit

extension Arranger {
  /// The macOS switches that are on and would place a window that Zonewright is about to place.
  public var competingTiling: Set<TilingSwitch> {
    var competing: Set<TilingSwitch> = []
    if snapSettings.snapsAtEdges { competing.formUnion([.sideEdges, .topEdge]) }
    if [snapSettings.snapKey, snapSettings.spanKey].contains(.option) {
      competing.insert(.optionKey)
    }
    return competing.intersection(tilingSwitchesOn)
  }

  /// Whether asking again is no use, as macOS kept on every switch that competes.
  public var competingTilingStaysOn: Bool {
    !competingTiling.isEmpty && competingTiling.isSubset(of: tilingThatStayedOn)
  }

  public func readTiling() async {
    let latest = await desktop.tilingSwitchesOn()
    if latest != tilingSwitchesOn { tilingSwitchesOn = latest }
    tilingThatStayedOn.formIntersection(latest)
  }

  /// Changes a setting of macOS, so only the person may ask for it.
  public func turnOffCompetingTiling() async {
    let switches = competingTiling
    await desktop.turnOffTiling(switches)
    await readTiling()
    tilingThatStayedOn.formUnion(switches.intersection(tilingSwitchesOn))
  }
}
