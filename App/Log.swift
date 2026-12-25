import OSLog

/// Never log window titles or the names of a person's apps.
enum Log {
  static let access = Logger(subsystem: subsystem, category: "access")
  static let commands = Logger(subsystem: subsystem, category: "commands")
  static let settings = Logger(subsystem: subsystem, category: "settings")
  static let shortcuts = Logger(subsystem: subsystem, category: "shortcuts")
  static let updates = Logger(subsystem: subsystem, category: "updates")

  static let subsystem = "io.github.advenimus.zonewright"
}
