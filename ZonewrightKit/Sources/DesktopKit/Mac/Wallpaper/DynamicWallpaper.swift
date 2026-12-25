import Foundation

/// Reads which pictures of a dynamic wallpaper stand for light and dark. Apple does not document the
/// format: a property list in Base64, under a name for each way the picture can change.
enum DynamicWallpaper {
  struct Pictures: Equatable, Decodable {
    let light: Int
    let dark: Int

    private enum CodingKeys: String, CodingKey {
      case light = "l"
      case dark = "d"
    }
  }

  /// One that follows the sun or the clock holds these beside its many times of day.
  private struct Changing: Decodable {
    let ap: Pictures
  }

  /// `value` gives what the picture's metadata has under a name. Nil when it names no such pictures.
  static func pictures(from value: (String) -> String?) -> Pictures? {
    func list(_ name: String) -> Data? {
      value("apple_desktop:\(name)").flatMap { Data(base64Encoded: $0) }
    }
    let decoder = PropertyListDecoder()
    if let pictures = list("apr").flatMap({ try? decoder.decode(Pictures.self, from: $0) }) {
      return pictures
    }
    return ["solar", "h24"].compactMap(list)
      .compactMap { try? decoder.decode(Changing.self, from: $0).ap }.first
  }
}
