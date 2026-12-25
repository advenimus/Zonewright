import AppIntents
import Arranging

struct RunSceneIntent: AppIntent {
  static let title: LocalizedStringResource = "Run Scene"
  static let description = IntentDescription("Puts windows back where a scene has them.")

  static var parameterSummary: some ParameterSummary {
    Summary("Run scene \(\.$scene)")
  }

  @Parameter(title: "Scene")
  var scene: SceneEntity

  @Dependency private var arranger: Arranger

  @MainActor
  func perform() async throws -> some IntentResult {
    try await arranger.performForIntent(.restoreScene(scene.sceneID))
    return .result()
  }
}
