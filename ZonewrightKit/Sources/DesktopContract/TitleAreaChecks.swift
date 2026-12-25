import DesktopKit
import ZoneModel

extension DesktopContract {
  static let titleAreaChecks = [
    ContractCheck(
      name: "the title bar is a title area, and its buttons and the top edge are not",
      requiredAccess: .granted
    ) { fixture in
      let desktop = fixture.desktop
      let id = try fixture.id(.normal)
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)

      let title = await desktop.isTitleArea(frame.point(right: 240, down: 14), of: id)
      let besideTitle = await desktop.isTitleArea(frame.point(right: 400, down: 14), of: id)
      let closeButton = await desktop.isTitleArea(frame.point(right: 16, down: 16), of: id)
      let topEdge = await desktop.isTitleArea(frame.point(right: 240, down: 1), of: id)

      try require(title, "The title is not a title area.")
      try require(besideTitle, "The title bar beside the title is not a title area.")
      try require(!closeButton, "The close button counts as title area.")
      try require(!topEdge, "The edge that resizes the window counts as title area.")
    },
    ContractCheck(
      name: "the rounded corners that resize a window are not title area, and beside them it is",
      requiredAccess: .granted
    ) { fixture in
      let desktop = fixture.desktop
      let id = try fixture.id(.normal)
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)

      let leftCorner = await desktop.isTitleArea(frame.point(right: 7, down: 7), of: id)
      let rightCorner = await desktop.isTitleArea(
        frame.point(right: frame.width - 7, down: 7), of: id)
      let besideCorner = await desktop.isTitleArea(
        frame.point(right: frame.width - 14, down: 14), of: id)

      try require(!leftCorner, "The left corner counts as title area.")
      try require(!rightCorner, "The right corner counts as title area.")
      try require(besideCorner, "The title bar beside the right corner is not a title area.")
    },
    ContractCheck(
      name: "the content below the title bar is not a title area", requiredAccess: .granted
    ) { fixture in
      let id = try fixture.id(.normal)
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)

      for depth in [45.0, 160] {
        let point = frame.point(right: 240, down: depth)
        let isTitleArea = await fixture.desktop.isTitleArea(point, of: id)

        try require(!isTitleArea, "A point \(depth) points down counts as title area.")
      }
    },
    ContractCheck(
      name: "without access to the app nothing counts as a title area", requiredAccess: .denied
    ) { fixture in
      let frame = try await fixture.requireFrame(of: .normal)

      let isTitleArea = await fixture.desktop.isTitleArea(
        frame.point(right: 240, down: 14), of: try fixture.id(.normal))

      try require(!isTitleArea, "The title bar counts as title area.")
    },
  ]
}
