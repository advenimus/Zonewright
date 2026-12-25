import Foundation

/// Takes out of the log lines what could tell a person or a Mac apart. Nothing that Zonewright logs
/// should hold any of it, but the words of an error from macOS can.
enum LogCleaning {
  private static let patterns = [
    (#"/Users/[^/\s"']+"#, "/Users/<user>"),
    // A disk's name can hold spaces.
    (#"/Volumes/[^/"']+"#, "/Volumes/<disk>"),
    (#"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}"#, "<id>"),
  ]

  static func clean(_ line: String, hiding words: [String]) -> String {
    let withoutPaths = patterns.reduce(line) { text, pattern in
      text.replacingOccurrences(of: pattern.0, with: pattern.1, options: .regularExpression)
    }
    // A single letter would take apart every word that has it.
    // The longest go first, as a word inside another would leave the rest of that behind.
    let longestFirst = words.filter { $0.count > 1 }.sorted { $0.count > $1.count }
    return longestFirst.reduce(withoutPaths) { text, word in
      text.replacingOccurrences(of: word, with: "<removed>", options: .caseInsensitive)
    }
  }
}
