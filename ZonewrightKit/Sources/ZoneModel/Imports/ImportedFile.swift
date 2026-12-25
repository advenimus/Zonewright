import Foundation

/// What a file that a person asks to import holds: our own layouts, or what another app exported.
///
/// Files come from anyone, so all of them have the bounds of a layout file.
public enum ImportedFile: Hashable, Sendable {
  case layouts([Layout])
  case rectangle(RectangleShortcuts)

  private struct Marker: Decodable {
    let isFancyZones: Bool
    let isRectangle: Bool

    private enum Keys: String, CodingKey {
      case fancyZones = "custom-layouts"
      case bundle = "bundleId"
    }

    init(from decoder: any Decoder) throws {
      let values = try decoder.container(keyedBy: Keys.self)
      isFancyZones = values.contains(.fancyZones)
      isRectangle = (try? values.decode(String.self, forKey: .bundle)) == RectangleFile.bundleID
    }
  }

  public init(_ data: Data) throws(LayoutFileError) {
    guard data.count <= LayoutFile.maximumBytes else { throw .tooLarge }
    let marker = try? JSONDecoder().decode(Marker.self, from: data)
    if marker?.isFancyZones == true {
      self = .layouts(try FancyZonesFile.layouts(in: data))
    } else if marker?.isRectangle == true {
      self = .rectangle(try RectangleFile.shortcuts(in: data))
    } else {
      self = .layouts(try LayoutFile.layouts(in: data))
    }
  }
}
