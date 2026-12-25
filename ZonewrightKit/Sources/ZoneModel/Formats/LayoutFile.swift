import Foundation

/// A file of layouts to share or keep: what each looks like, without ids or anything about one Mac.
///
/// Files come from anyone, so reading one is bounded, and nothing is written that would not read.
public enum LayoutFile {
  public static let maximumBytes = 2 * 1024 * 1024
  public static let maximumLayouts = 100
  public static let maximumZones = 100
  /// In Unicode scalars, as one character can be made of any number of them.
  public static let maximumNameLength = 200

  private static let format = "zonewright-layouts"
  private static let version = 1

  private struct Marker: Decodable {
    let format: String
  }

  private struct Version: Decodable {
    let version: Int
  }

  private struct Content: Codable {
    let format: String
    let version: Int
    let layouts: [Entry]
  }

  struct Entry: Codable {
    let name: String
    let zones: [ZoneEntry]
  }

  struct ZoneEntry: Codable {
    let name: String?
    let x: Double
    let y: Double
    let width: Double
    let height: Double
  }

  public static func data(for layouts: [Layout]) throws(LayoutFileError) -> Data {
    try data(for: layouts, formatting: [.prettyPrinted, .sortedKeys])
  }

  static func data(
    for layouts: [Layout], formatting: JSONEncoder.OutputFormatting
  ) throws(LayoutFileError) -> Data {
    let entries = layouts.map(entry)
    try check(entries)
    let encoder = JSONEncoder()
    encoder.outputFormatting = formatting
    let content = Content(format: format, version: version, layouts: entries)
    // Names are text and zones are finite numbers, which always have a written form.
    guard let data = try? encoder.encode(content) else { throw .damaged }
    guard data.count <= maximumBytes else { throw .tooLarge }
    return data
  }

  /// The layouts in a file, under new ids.
  public static func layouts(in data: Data) throws(LayoutFileError) -> [Layout] {
    guard data.count <= maximumBytes else { throw .tooLarge }
    try checkHeader(of: data)
    guard let content = try? JSONDecoder().decode(Content.self, from: data) else {
      throw .damaged
    }
    try check(content.layouts)
    return try content.layouts.map(layout)
  }

  private static func checkHeader(of data: Data) throws(LayoutFileError) {
    let decoder = JSONDecoder()
    guard let marker = try? decoder.decode(Marker.self, from: data) else {
      // A file of ours cut off part way no longer reads as anything, but still names its format.
      let isOurs = data.range(of: Data("\"\(format)\"".utf8)) != nil
      throw isOurs ? .damaged : .notLayoutFile
    }
    guard marker.format == format else { throw .notLayoutFile }
    guard let found = try? decoder.decode(Version.self, from: data).version else { throw .damaged }
    guard found <= version else { throw .newerVersion }
    guard found == version else { throw .damaged }
  }

  static func check(_ entries: [Entry]) throws(LayoutFileError) {
    guard !entries.isEmpty else { throw .damaged }
    guard entries.count <= maximumLayouts else { throw .tooManyLayouts }
    guard entries.allSatisfy({ $0.zones.count <= maximumZones }) else { throw .tooManyZones }
    let names = entries.flatMap { [$0.name] + $0.zones.compactMap(\.name) }
    guard names.allSatisfy({ $0.unicodeScalars.count <= maximumNameLength }) else {
      throw .nameTooLong
    }
    guard entries.allSatisfy({ !$0.name.asName.isEmpty }) else { throw .damaged }
  }

  private static func entry(_ layout: Layout) -> Entry {
    Entry(
      name: layout.name,
      zones: layout.zones.map { zone in
        ZoneEntry(
          name: zone.name, x: zone.bounds.x, y: zone.bounds.y, width: zone.bounds.width,
          height: zone.bounds.height)
      })
  }

  static func layout(_ entry: Entry) throws(LayoutFileError) -> Layout {
    var zones: [Zone] = []
    for zone in entry.zones {
      guard
        let bounds = try? FractionalRect(
          x: zone.x, y: zone.y, width: zone.width, height: zone.height)
      else { throw .damaged }
      let name = zone.name?.asName
      zones.append(Zone(name: name?.isEmpty == true ? nil : name, bounds: bounds))
    }
    return Layout(checked: LayoutID(), name: entry.name.asName, zones: zones)
  }
}
