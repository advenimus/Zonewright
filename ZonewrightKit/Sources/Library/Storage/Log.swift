import OSLog

/// Never log the names a person gave to layouts, or what is in the files.
enum Log {
  static let library = Logger(subsystem: "io.github.advenimus.zonewright", category: "library")
}
