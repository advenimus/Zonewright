/// Something the app does by itself from start to end, such as showing what the Arranger reports.
@MainActor
protocol AppPart {
  func start()
}
