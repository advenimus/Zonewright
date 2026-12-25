import DesktopKit
import ZoneModel

extension DesktopContract {
  static let displayChecks = [
    ContractCheck(
      name: "each display reaches around its usable area, and one begins at the origin",
      requiredAccess: .granted
    ) { fixture in
      let displays = await fixture.desktop.snapshot().displays

      for display in displays {
        let area = display.usableArea
        try require(
          display.bounds.overlap(with: area) == area.width * area.height,
          "The usable area \(String(area)) reaches out of \(String(display.bounds)).")
      }
      try require(
        displays.contains { $0.bounds.origin == ScreenPoint(x: 0, y: 0) },
        "No display begins where the coordinates do.")
    },
    ContractCheck(name: "each display has a name", requiredAccess: .granted) { fixture in
      let displays = await fixture.desktop.snapshot().displays

      try require(!displays.isEmpty, "No display is connected.")
      try require(displays.allSatisfy { !$0.name.isEmpty }, "A display has no name.")
    },
    ContractCheck(name: "the pointer is on one of the displays", requiredAccess: .granted) {
      fixture in
      let displays = await fixture.desktop.snapshot().displays

      let pointer = await fixture.desktop.pointerLocation()

      try require(
        pointer.map { point in displays.contains { $0.bounds.contains(point) } } == true,
        "The pointer is at \(String(describing: pointer)).")
    },
    ContractCheck(
      name: "each display tells its Spaces apart and which one is showing, the same each time",
      requiredAccess: .granted
    ) { fixture in
      let displays = await fixture.desktop.snapshot().displays

      for display in displays {
        let ids = display.spaces.map(\.id)
        try require(Set(ids).count == ids.count, "Two Spaces have the same id.")
        guard let current = display.currentSpace else {
          throw ContractFailure(description: "A display does not tell which Space is showing.")
        }
        try require(ids.contains(current), "The Space showing is not one of the display's.")
      }
      let again = await fixture.desktop.snapshot().displays
      try require(
        again.map(\.spaces) == displays.map(\.spaces)
          && again.map(\.currentSpace) == displays.map(\.currentSpace),
        "The Spaces were others when asked again.")
    },
  ]
}
