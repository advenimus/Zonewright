import AppIntents
import Arranging
import Library

/// A scene, as the picker of Shortcuts offers it.
struct SceneEntity: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Scene"
  static let defaultQuery = SceneQuery()

  let id: UUID
  let name: String

  var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

  var sceneID: SceneID { SceneID(rawValue: id) }
}

struct SceneQuery: EntityQuery {
  @Dependency private var arranger: Arranger

  @MainActor
  func entities(for identifiers: [UUID]) async throws -> [SceneEntity] {
    try await suggestedEntities().filter { identifiers.contains($0.id) }
  }

  @MainActor
  func suggestedEntities() async throws -> [SceneEntity] {
    arranger.library.scenes.map { SceneEntity(id: $0.id.rawValue, name: $0.name) }
  }
}
