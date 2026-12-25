import AppIntents
import Arranging
import DesktopKit
import ZoneModel

/// A connected display, as the pickers of Shortcuts offer it.
struct DisplayEntity: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Display"
  static let defaultQuery = DisplayQuery()

  let id: String
  let name: String
  /// From the left, which tells two displays of one kind apart.
  let number: Int

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: "\(name)", subtitle: "Display \(number) from the left")
  }

  var displayID: DisplayID { DisplayID(rawValue: id) }
}

struct DisplayQuery: EntityQuery {
  @Dependency private var arranger: Arranger

  @MainActor
  func entities(for identifiers: [String]) async throws -> [DisplayEntity] {
    try await suggestedEntities().filter { identifiers.contains($0.id) }
  }

  @MainActor
  func suggestedEntities() async throws -> [DisplayEntity] {
    await arranger.refreshDisplays()
    return arranger.displays.leftToRight.enumerated().map { index, display in
      DisplayEntity(id: display.id.rawValue, name: display.name, number: index + 1)
    }
  }
}
