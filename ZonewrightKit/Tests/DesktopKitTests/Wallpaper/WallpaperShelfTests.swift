import CoreGraphics
import Foundation
import Testing
import ZoneModel

@testable import DesktopKit

@Suite("The wallpapers that are kept")
@MainActor
final class WallpaperShelfTests {
  private let main = WallpaperShelf.Key(display: DisplayID(rawValue: "main"), isDark: false)
  private let side = WallpaperShelf.Key(display: DisplayID(rawValue: "side"), isDark: false)
  private var file = WallpaperFile(URL(filePath: "/pictures/one.heic"), home: .homeDirectory)
  /// The longest side of each picture that was read, in the order asked.
  private var asked: [Int] = []
  /// Reads that wait to be let go, when they are held.
  private var held: [CheckedContinuation<Void, Never>] = []
  private var holdsReads = false
  private lazy var shelf = WallpaperShelf { [unowned self] _ in
    file
  } read: { [unowned self] _, _, longest in
    await read(longest)
  }

  private func read(_ longest: Int) async -> CGImage? {
    asked.append(longest)
    if holdsReads { await withCheckedContinuation { held.append($0) } }
    return CGContext(
      data: nil, width: longest, height: 1, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)?.makeImage()
  }

  private func width(_ key: WallpaperShelf.Key) -> Int? {
    shelf.picture(for: key).flatMap { $0?.width }
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<1000 where !condition() { try await Task.sleep(for: .milliseconds(1)) }
    try #require(condition())
  }

  @Test("views that ask at the same time share one read")
  func sharesARead() async throws {
    holdsReads = true
    let views = (0..<5).map { _ in Task { await shelf.load(main, pixels: 700) } }
    try await waitUntil { held.count == 1 }
    // A view that goes away does not end the read of the others.
    views[0].cancel()
    try await Task.sleep(for: .milliseconds(20))
    held[0].resume()
    for view in views { await view.value }

    #expect(asked == [800])
    #expect(width(main) == 800)
  }

  @Test("it reads a larger picture only for a view that draws a larger one")
  func readsWhatIsDrawn() async {
    await shelf.load(main, pixels: 700)
    await shelf.load(main, pixels: 300)
    #expect(asked == [800])

    await shelf.load(main, pixels: 1300)
    #expect(asked == [800, 1600])
    #expect(width(main) == 1600)

    await shelf.load(main, pixels: 9000)
    #expect(asked.last == 2400)
    await shelf.load(main, pixels: 9000)
    #expect(asked.count == 3)
  }

  @Test("another file takes the place of the last one, also of one still being read")
  func followsTheFile() async throws {
    holdsReads = true
    let first = Task { await shelf.load(main, pixels: 700) }
    try await waitUntil { held.count == 1 }
    file = WallpaperFile(URL(filePath: "/pictures/two.heic"), home: .homeDirectory)
    let second = Task { await shelf.load(main, pixels: 300) }
    try await waitUntil { held.count == 2 }

    held[1].resume()
    await second.value
    held[0].resume()
    await first.value

    #expect(width(main) == 400)
  }

  @Test("pictures of displays that are gone are dropped, also those still being read")
  func dropsGoneDisplays() async throws {
    await shelf.load(main, pixels: 300)
    holdsReads = true
    let late = Task { await shelf.load(side, pixels: 300) }
    try await waitUntil { held.count == 1 }

    shelf.keep(only: [main.display])
    held[0].resume()
    await late.value

    #expect(width(main) == 400)
    #expect(shelf.picture(for: side) == nil)
  }

  @Test("a display without a picture to show is remembered as such")
  func remembersThatThereIsNone() async {
    let shelf = WallpaperShelf { _ in
      nil
    } read: { _, _, _ in
      nil
    }
    #expect(shelf.picture(for: main) == nil)
    await shelf.load(main, pixels: 300)
    #expect(shelf.picture(for: main) == .some(nil))
  }
}
