import AppKit
import Arranging
import Observation
import ZoneModel

/// Shows the zones on every display while a window is dragged or a layout is previewed.
@MainActor
final class OverlayPanels: AppPart {
  private let arranger: Arranger
  private var panels: [DisplayID: OverlayPanel] = [:]

  init(arranger: Arranger) {
    self.arranger = arranger
  }

  func start() {
    arranger.onNewTarget = { [weak self] in self?.tick() }
    Task {
      for await latest in Observations({ [arranger] in arranger.overlays }) { show(latest) }
    }
  }

  /// The whole of what should be on screen now. Panels are kept between drags, because making one
  /// takes longer than showing it.
  private func show(_ overlays: [ZoneOverlay]) {
    if overlays.isEmpty {
      for panel in panels.values { panel.hide() }
    } else {
      let displays = Set(overlays.map(\.display))
      for (display, panel) in panels where !displays.contains(display) { panel.close() }
      panels = panels.filter { displays.contains($0.key) }
      for overlay in overlays { panel(for: overlay).show(overlay) }
    }
  }

  private func panel(for overlay: ZoneOverlay) -> OverlayPanel {
    if let panel = panels[overlay.display] { return panel }
    let panel = OverlayPanel(arranger: arranger)
    panels[overlay.display] = panel
    return panel
  }

  /// macOS leaves the tick out when no finger rests on a trackpad that can give one.
  private func tick() {
    guard arranger.snapSettings.ticks else { return }
    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
  }
}
