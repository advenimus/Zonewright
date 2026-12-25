import AppIntents
import Arranging
import Library
import ZoneModel

/// A layout, as the pickers of Shortcuts offer it.
struct LayoutEntity: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Layout"
  static let defaultQuery = LayoutQuery()

  let id: UUID
  let name: String

  var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

  var layoutID: LayoutID { LayoutID(rawValue: id) }
}

struct LayoutQuery: EntityQuery {
  @Dependency private var arranger: Arranger

  @MainActor
  func entities(for identifiers: [UUID]) async throws -> [LayoutEntity] {
    try await suggestedEntities().filter { identifiers.contains($0.id) }
  }

  @MainActor
  func suggestedEntities() async throws -> [LayoutEntity] {
    arranger.library.layouts.map { LayoutEntity(id: $0.id.rawValue, name: $0.name) }
  }
}
