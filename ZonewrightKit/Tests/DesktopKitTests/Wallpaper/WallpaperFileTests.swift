import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@testable import DesktopKit

@Suite("The wallpaper of a display")
final class WallpaperFileTests {
  private let home = FileManager.default.temporaryDirectory
    .appending(path: "zonewright-wallpaper-\(UUID().uuidString)", directoryHint: .isDirectory)
    .resolvingSymlinksInPath()

  init() throws {
    try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
  }

  deinit { try? FileManager.default.removeItem(at: home) }

  /// Writes a picture of 200 by 100 pixels for each shade of grey, from 0 to 1.
  private func write(
    _ greys: [Double], as name: String = "wallpaper.tiff", metadata: [String: Any] = [:]
  ) throws -> URL {
    let file = home.appending(path: name)
    let destination = try #require(
      CGImageDestinationCreateWithURL(
        file as CFURL, UTType.tiff.identifier as CFString, greys.count, nil))
    let tags = CGImageMetadataCreateMutable()
    CGImageMetadataRegisterNamespaceForPrefix(
      tags, "wallpaper test" as CFString, "apple_desktop" as CFString, nil)
    for (key, value) in metadata {
      let list = try PropertyListSerialization.data(
        fromPropertyList: value, format: .binary, options: 0)
      #expect(
        CGImageMetadataSetValueWithPath(
          tags, nil, "apple_desktop:\(key)" as CFString, list.base64EncodedString() as CFString))
    }
    for grey in greys {
      let context = try #require(
        CGContext(
          data: nil, width: 200, height: 100, bitsPerComponent: 8, bytesPerRow: 0,
          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
      context.setFillColor(gray: grey, alpha: 1)
      context.fill(CGRect(x: 0, y: 0, width: 200, height: 100))
      CGImageDestinationAddImageAndMetadata(
        destination, try #require(context.makeImage()), tags, nil)
    }
    #expect(CGImageDestinationFinalize(destination))
    return file
  }

  /// How light the middle of the picture is, from 0 to 1.
  private func grey(_ url: URL, isDark: Bool) throws -> Double {
    let file = try #require(WallpaperFile(url, home: home))
    let picture = try #require(file.picture(isDark: isDark, longestSide: 50))
    let context = try #require(
      CGContext(
        data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
    context.draw(picture, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    let pixel = try #require(context.data).load(as: UInt8.self)
    return (Double(pixel) / 255 * 10).rounded() / 10
  }

  @Test("a plain picture is made small, and is the same in light and dark")
  func readsAPlainPicture() throws {
    let url = try write([0.6])
    let file = try #require(WallpaperFile(url, home: home))
    let picture = try #require(file.picture(isDark: false, longestSide: 50))

    #expect((picture.width, picture.height) == (50, 25))
    #expect(try grey(url, isDark: true) == 0.6)
  }

  @Test(
    "a dynamic wallpaper gives its picture for light or for dark",
    arguments: ["apr", "solar", "h24"])
  func readsADynamicWallpaper(kind: String) throws {
    let pictures = ["l": 1, "d": 2]
    let url = try write(
      [0.2, 1, 0], metadata: [kind: kind == "apr" ? pictures : ["ap": pictures]])

    #expect(try grey(url, isDark: false) == 1)
    #expect(try grey(url, isDark: true) == 0)
  }

  @Test("a picture that is not there gives way to the first")
  func ignoresAWrongNumber() throws {
    let url = try write([0.2, 1], metadata: ["apr": ["l": 7, "d": -1]])

    #expect(try grey(url, isDark: false) == 0.2)
    #expect(try grey(url, isDark: true) == 0.2)
  }

  @Test("a folder, a missing file and a file that is no picture give none")
  func hasNoPicture() throws {
    let film = home.appending(path: "film.mov")
    try Data("no picture".utf8).write(to: film)

    for url in [home, home.appending(path: "gone.heic"), film] {
      let file = try #require(WallpaperFile(url, home: home))
      #expect(file.picture(isDark: false, longestSide: 50) == nil)
    }
  }

  @Test(
    "a file that macOS would ask the person about is left alone",
    arguments: [
      "Desktop/a.png", "Documents/b/c.png", "Downloads/d.png",
      "Library/Mobile Documents/com~apple~CloudDocs/e.png", "Library/Containers/app/f.png",
    ])
  func leavesGuardedFilesAlone(path: String) {
    #expect(WallpaperFile(home.appending(path: path), home: home) == nil)
  }

  @Test("so is one on another disk, and a link to a guarded one")
  func leavesOtherDisksAndLinksAlone() throws {
    #expect(WallpaperFile(URL(filePath: "/Volumes/Disk/a.png"), home: home) == nil)

    let documents = home.appending(path: "Documents")
    try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
    let picture = documents.appending(path: "a.png")
    try Data().write(to: picture)
    let link = home.appending(path: "link.png")
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: picture)
    #expect(WallpaperFile(link, home: home) == nil)
    #expect(WallpaperFile(home.appending(path: "Documents of mine/a.png"), home: home) != nil)
  }

  @Test("a new picture under the same name is another file")
  func noticesANewPicture() throws {
    let url = try write([0.2])
    let before = WallpaperFile(url, home: home)
    #expect(WallpaperFile(url, home: home) == before)

    try FileManager.default.setAttributes(
      [.modificationDate: Date(timeIntervalSince1970: 0)], ofItemAtPath: url.path)
    #expect(WallpaperFile(url, home: home) != before)
  }
}
