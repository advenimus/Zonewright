import AppIntents
import Arranging

struct SwitchLayoutIntent: AppIntent {
  static let title: LocalizedStringResource = "Switch Layout"
  static let description = IntentDescription("Changes the zones that a display uses.")

  static var parameterSummary: some ParameterSummary {
    Summary("Switch to layout \(\.$layout)") { \.$display }
  }

  @Parameter(title: "Layout")
  var layout: LayoutEntity

  @Parameter(title: "Display", description: "Leave empty for the display of the window in front.")
  var display: DisplayEntity?

  @Dependency private var arranger: Arranger

  @MainActor
  func perform() async throws -> some IntentResult {
    try await arranger.performForIntent(
      .switching(to: layout.layoutID, on: display?.displayID))
    return .result()
  }
}
