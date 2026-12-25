/// What only the app can tell about itself and this Mac.
public struct DiagnosticsFacts: Sendable {
  /// How far back the log lines go.
  public enum LogSpan: Sendable {
    case lastDay
    /// Only an administrator can read the lines of earlier runs.
    case sinceStart
  }

  let appVersion: String
  let systemVersion: String
  let isVoiceOverOn: Bool
  let launchesAtLogin: Bool
  let logLines: [String]
  let logSpan: LogSpan
  /// Words that must not leave the Mac, such as the user name.
  let hiddenWords: [String]

  public init(
    appVersion: String, systemVersion: String, isVoiceOverOn: Bool, launchesAtLogin: Bool,
    logLines: [String], logSpan: LogSpan, hiddenWords: [String]
  ) {
    self.appVersion = appVersion
    self.systemVersion = systemVersion
    self.isVoiceOverOn = isVoiceOverOn
    self.launchesAtLogin = launchesAtLogin
    self.logLines = logLines
    self.logSpan = logSpan
    self.hiddenWords = hiddenWords
  }
}
