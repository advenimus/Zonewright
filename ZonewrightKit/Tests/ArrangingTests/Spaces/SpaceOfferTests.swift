import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The window's green button is at (154, 114).
@Suite("Zones offered on a desktop with Spaces, without a drag")
@MainActor
struct SpaceOfferTests {
  private let bench: SpaceBench

  init() async throws {
    bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)
    bench.desktop.greenMenuDelay = .seconds(60)
    bench.arranger.offersZonesOnGreenButton = true
    bench.arranger.holdPreview = HoldPreview(isOn: true, delay: 0.2)
    try await bench.start()
    try await bench.waitUntil { [desktop = bench.desktop] in
      desktop.pointerReaders == 1 && desktop.keyReaders == 1
    }
  }

  private var shownZones: [ZoneID] {
    let overlay = bench.arranger.overlays.first { $0.display == bench.main.id && $0.isShown }
    return overlay?.zones.map(\.id) ?? []
  }

  @Test("the green button offers the layout of the Space, and nothing in full screen")
  func greenButtonFollowsTheSpace() async throws {
    defer { bench.stop() }
    bench.desktop.movePointer(to: ScreenPoint(x: 154, y: 114))
    try await bench.waitUntil { bench.arranger.greenPicker != nil }
    #expect(bench.arranger.greenPicker?.zones == Layout.halves.zones)

    try await bench.show(bench.film)
    #expect(bench.arranger.greenPicker == nil)
    bench.desktop.movePointer(to: ScreenPoint(x: 700, y: 500))
    bench.desktop.movePointer(to: ScreenPoint(x: 154, y: 114))
    try await Task.sleep(for: .milliseconds(400))
    #expect(bench.arranger.greenPicker == nil)
  }

  @Test("the zones shown by the snap key follow the Space, and go in full screen")
  func previewFollowsTheSpace() async throws {
    defer { bench.stop() }
    bench.desktop.movePointer(to: ScreenPoint(x: 600, y: 700))
    bench.desktop.holdKeys(.shift)
    try await bench.waitUntil { shownZones == Layout.halves.zones.map(\.id) }

    try await bench.show(bench.code)
    try await bench.waitUntil { shownZones == Layout.threeColumns.zones.map(\.id) }

    try await bench.show(bench.film)
    try await bench.waitUntil { shownZones.isEmpty }

    try await bench.show(bench.mail)
    try await bench.waitUntil { shownZones == Layout.halves.zones.map(\.id) }
  }
}
