import Arranging
import Foundation
import OSLog

/// Zonewright's own lines from the system log.
enum LogLines {
  private static let longestKept = 5000
  private static let day: TimeInterval = 24 * 60 * 60

  /// Those of the last 24 hours. macOS lets only an administrator read what earlier runs wrote, so
  /// for anyone else they begin with this run.
  @concurrent static func recent() async -> (lines: [String], span: DiagnosticsFacts.LogSpan) {
    if let lines = try? lines(in: OSLogStore.local()) { return (lines, .lastDay) }
    do {
      let ownStore = try OSLogStore(scope: .currentProcessIdentifier)
      return (try lines(in: ownStore), .sinceStart)
    } catch {
      let code = (error as NSError).code
      Log.settings.error("The log could not be read: \(code, privacy: .public)")
      return (["The log could not be read, error \(code)."], .sinceStart)
    }
  }

  private static func lines(in store: OSLogStore) throws -> [String] {
    let entries = try store.getEntries(
      at: store.position(date: Date(timeIntervalSinceNow: -day)),
      // Not those of tests and helpers, which log under the same subsystem.
      matching: NSPredicate(
        format: "subsystem == %@ AND process == %@", Log.subsystem,
        ProcessInfo.processInfo.processName))
    let lines = entries.compactMap { $0 as? OSLogEntryLog }.map { entry in
      "\(entry.date.formatted(.iso8601)) \(entry.category): \(entry.composedMessage)"
    }
    return Array(lines.suffix(longestKept))
  }
}
