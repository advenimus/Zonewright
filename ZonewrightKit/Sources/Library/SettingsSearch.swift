import Foundation

/// One row of the settings that a search can find.
public struct SettingRow: Identifiable, Hashable, Sendable {
  public let id: String
  public let title: String
  public let keywords: [String]
  /// Whether its page keeps it under "More options".
  public let isInMoreOptions: Bool

  public init(
    _ id: String, _ title: String, keywords: [String] = [], isInMoreOptions: Bool = false
  ) {
    self.id = id
    self.title = title
    self.keywords = keywords
    self.isInMoreOptions = isInMoreOptions
  }
}

/// The rows that a page of the window has now.
public struct SettingsPageRows: Sendable {
  public let page: WindowPage
  public let rows: [SettingRow]

  public init(page: WindowPage, rows: [SettingRow]) {
    self.page = page
    self.rows = rows
  }
}

public struct SettingHit: Identifiable, Hashable, Sendable {
  public let page: WindowPage
  public let row: SettingRow

  public var id: String { "\(page.rawValue) \(row.id)" }
}

public enum SettingsSearch {
  /// The rows that hold every word of the query. Those whose title holds them all come first.
  public static func hits(for query: String, in pages: [SettingsPageRows]) -> [SettingHit] {
    let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
    guard !words.isEmpty else { return [] }
    var inTitle: [SettingHit] = []
    var elsewhere: [SettingHit] = []
    for page in pages {
      for row in page.rows {
        let hit = SettingHit(page: page.page, row: row)
        if holds(words, [row.title]) {
          inTitle.append(hit)
        } else if holds(words, [row.title, page.page.title] + row.keywords) {
          elsewhere.append(hit)
        }
      }
    }
    return inTitle + elsewhere
  }

  private static func holds(_ words: [String], _ texts: [String]) -> Bool {
    words.allSatisfy { word in texts.contains { $0.localizedStandardContains(word) } }
  }
}
