import Foundation
import zlib

/// A layout as a web link, with the layout after the #, which a browser keeps from the web server.
///
/// The link holds a layout file of one layout, packed, so both are bounded and checked alike. The
/// share page reads links the same way, and the two are tested against one set of links.
public enum LayoutLink {
  public static let maximumBytes = 8 * 1024

  private static let webPrefix = "https://advenimus.github.io/Zonewright/l/#"
  /// What the share page hands to the app.
  private static let appPrefix = "zonewright://layout#"
  private static let version = 1

  public static func web(for layout: Layout) throws(LayoutLinkError) -> String {
    let file: Data
    do {
      file = try LayoutFile.data(for: [layout], formatting: [.sortedKeys])
    } catch {
      throw LayoutLinkError(error)
    }
    // Packing has no way to fail that a person could act on.
    guard let packed = try? (file as NSData).compressed(using: .zlib) as Data else {
      throw .damaged
    }
    let link = "\(webPrefix)\(version).\(packed.base64URL)"
    guard link.utf8.count <= maximumBytes else { throw .tooLarge }
    return link
  }

  /// The layout in a web link or an app link, under new ids.
  public static func layout(in link: String) throws(LayoutLinkError) -> Layout {
    let link = link.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let prefix = [webPrefix, appPrefix].first(where: link.hasPrefix) else {
      throw .notLayoutLink
    }
    guard link.utf8.count <= maximumBytes else { throw .tooLarge }
    let file = try file(in: link.dropFirst(prefix.count))
    let layouts: [Layout]
    do {
      layouts = try LayoutFile.layouts(in: file)
    } catch {
      throw LayoutLinkError(error)
    }
    guard layouts.count == 1, let layout = layouts.first else { throw .damaged }
    return layout
  }

  /// The layout file after the #, which is the link's version, a dot and the packed file.
  private static func file(in fragment: Substring) throws(LayoutLinkError) -> Data {
    let parts = fragment.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
    guard parts.count == 2 else { throw .damaged }
    guard parts[0] == String(version) else {
      let isNumber = parts[0].allSatisfy { ("0"..."9").contains($0) }
      let isNewer = isNumber && parts[0].first.map { $0 != "0" } == true
      throw isNewer ? .newerVersion : .damaged
    }
    guard let packed = Data(base64URL: parts[1]) else { throw .damaged }
    return try unpacked(packed)
  }

  /// Raw deflate, stopping one byte past what a layout file may be, as a short link can be made to
  /// unpack without end. zlib says where the data ends, which the share page's browser also checks.
  private static func unpacked(_ packed: Data) throws(LayoutLinkError) -> Data {
    var stream = z_stream()
    let size = Int32(MemoryLayout<z_stream>.size)
    guard inflateInit2_(&stream, -MAX_WBITS, ZLIB_VERSION, size) == Z_OK else { throw .damaged }
    defer { inflateEnd(&stream) }
    var input = [UInt8](packed)
    var output = [UInt8](repeating: 0, count: LayoutFile.maximumBytes + 1)
    let status = input.withUnsafeMutableBufferPointer { input in
      output.withUnsafeMutableBufferPointer { output in
        stream.next_in = input.baseAddress
        stream.avail_in = uInt(input.count)
        stream.next_out = output.baseAddress
        stream.avail_out = uInt(output.count)
        return inflate(&stream, Z_FINISH)
      }
    }
    guard stream.avail_out > 0 else { throw .tooLarge }
    guard status == Z_STREAM_END, stream.avail_in == 0 else { throw .damaged }
    return Data(output.prefix(output.count - Int(stream.avail_out)))
  }
}

extension LayoutLinkError {
  fileprivate init(_ error: LayoutFileError) {
    self =
      switch error {
      case .newerVersion: .newerVersion
      case .tooLarge: .tooLarge
      case .tooManyZones: .tooManyZones
      case .nameTooLong: .nameTooLong
      case .notLayoutFile, .damaged, .tooManyLayouts, .noLayouts, .noShortcuts, .unreadable,
        .unwritable:
        .damaged
      }
  }
}

extension Data {
  /// Base64 with - and _ in place of + and /, and no padding.
  fileprivate var base64URL: String {
    base64EncodedString()
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")
  }

  fileprivate init?(base64URL text: Substring) {
    let allowed = text.utf8.allSatisfy { byte in
      switch Character(UnicodeScalar(byte)) {
      case "A"..."Z", "a"..."z", "0"..."9", "-", "_": true
      default: false
      }
    }
    guard allowed, !text.isEmpty else { return nil }
    let base64 = text.replacingOccurrences(of: "-", with: "+")
      .replacingOccurrences(of: "_", with: "/")
    let padding = String(repeating: "=", count: (4 - base64.utf8.count % 4) % 4)
    self.init(base64Encoded: base64 + padding)
  }
}
