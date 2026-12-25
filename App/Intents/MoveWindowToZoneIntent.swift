import AppIntents
import Arranging

struct MoveWindowToZoneIntent: AppIntent {
  static let title: LocalizedStringResource = "Move Window to Zone"
  static let description = IntentDescription(
    "Moves the window in front into a zone of a display's layout.")

  static var parameterSummary: some ParameterSummary {
    Summary("Move window to zone \(\.$zone)") { \.$display }
  }

  @Parameter(title: "Zone", description: "The zone's number in the layout.")
  var zone: Int

  @Parameter(title: "Display", description: "Leave empty for the window's own display.")
  var display: DisplayEntity?

  @Dependency private var arranger: Arranger

  @MainActor
  func perform() async throws -> some IntentResult {
    try await arranger.performForIntent(.moveToZone(zone, display?.displayID))
    return .result()
  }
}
