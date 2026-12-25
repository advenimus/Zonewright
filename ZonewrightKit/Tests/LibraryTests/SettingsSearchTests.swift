import Library
import Testing

@Suite("Settings search")
struct SettingsSearchTests {
  private let pages = [
    SettingsPageRows(
      page: .snapping,
      rows: [
        SettingRow("snapKey", "Show zones while holding", keywords: ["shift", "drag"]),
        SettingRow("gap", "Gap between windows"),
      ]),
    SettingsPageRows(
      page: .general,
      rows: [
        SettingRow("dock", "Show in Dock"),
        SettingRow("numbers", "Show zone numbers"),
      ]),
  ]

  private func found(_ query: String) -> [String] {
    SettingsSearch.hits(for: query, in: pages).map(\.row.id)
  }

  @Test("finds rows by every word typed, in any order and case")
  func matchesEveryWord() {
    #expect(found("zone SHOW") == ["snapKey", "numbers"])
    #expect(found("show dock") == ["dock"])
    #expect(found("show gap") == [])
  }

  @Test("finds rows by keyword and by their page, after those whose title matches")
  func matchesKeywordsAndSections() {
    #expect(found("shift") == ["snapKey"])
    #expect(found("snapping") == ["snapKey", "gap"])
    #expect(found("show general") == ["dock", "numbers"])
    #expect(found("drag") == ["snapKey"])
  }

  @Test("puts titles that hold all the words first")
  func ranksTitlesFirst() {
    let pages = [
      SettingsPageRows(
        page: .layouts, rows: [SettingRow("other", "Margin"), SettingRow("titled", "New layouts")])
    ]

    #expect(SettingsSearch.hits(for: "layouts", in: pages).map(\.row.id) == ["titled", "other"])
  }

  @Test("says where each row is")
  func saysWhere() {
    #expect(SettingsSearch.hits(for: "dock", in: pages).map(\.page) == [.general])
  }

  @Test("finds nothing for nothing", arguments: ["", "   "])
  func findsNothingForNothing(query: String) {
    #expect(found(query) == [])
  }
}
