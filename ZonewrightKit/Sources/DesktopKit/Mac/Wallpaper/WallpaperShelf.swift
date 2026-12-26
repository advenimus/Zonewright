import CoreGraphics
import Observation
import ZoneModel

/// The wallpapers of the displays, small and kept, as a large file takes a moment to read. Views that
/// need the same one share its read.
@MainActor
@Observable
public final class WallpaperShelf {
  public struct Key: Hashable, Sendable {
    let display: DisplayID
    let isDark: Bool

    public init(display: DisplayID, isDark: Bool) {
      self.display = display
      self.isDark = isDark
    }
  }

  /// A picture that can be read: a file, and how long its longest side is to be in pixels.
  private final class Print: Sendable {
    let file: WallpaperFile?
    let longestSide: Int

    init(file: WallpaperFile?, longestSide: Int) {
      self.file = file
      self.longestSide = longestSide
    }

    func serves(_ other: Print) -> Bool {
      file == other.file && longestSide >= other.longestSide
    }
  }

  typealias Read = @Sendable (WallpaperFile?, _ isDark: Bool, _ longestSide: Int) async -> CGImage?

  /// A veil lies over each picture, so that more would not be seen.
  private static let largestSide = 2400.0
  /// Sizes go up in steps, so that a window that is made larger does not read at each point.
  private static let sizeStep = 400.0

  private var kept: [Key: (print: Print, picture: CGImage?)] = [:]
  @ObservationIgnored private var reading: [Key: (print: Print, task: Task<Void, Never>)] = [:]
  @ObservationIgnored private let file: @MainActor (DisplayID) -> WallpaperFile?
  @ObservationIgnored private let read: Read

  public convenience init() {
    self.init(file: WallpaperFile.current) { await Self.readFile($0, isDark: $1, longestSide: $2) }
  }

  init(file: @escaping @MainActor (DisplayID) -> WallpaperFile?, read: @escaping Read) {
    self.file = file
    self.read = read
  }

  /// Nil until it was looked for. The picture in it is nil when there is none that can be shown.
  public func picture(for key: Key) -> CGImage?? {
    kept[key].map(\.picture)
  }

  /// Reads the wallpaper for a view that draws it this large, unless what is kept will do.
  public func load(_ key: Key, pixels: Double) async {
    let rounded = (max(1, pixels) / Self.sizeStep).rounded(.up) * Self.sizeStep
    let wanted = Print(file: file(key.display), longestSide: Int(min(rounded, Self.largestSide)))
    if let under = reading[key], under.print.file != wanted.file { reading[key] = nil }
    if kept[key]?.print.serves(wanted) == true { return }
    if let under = reading[key], under.print.serves(wanted) { return await under.task.value }
    let task = Task { [read] in
      let picture = await read(wanted.file, key.isDark, wanted.longestSide)
      // A reconnected display can ask for the same file and size again.
      guard reading[key]?.print === wanted else { return }
      reading[key] = nil
      kept[key] = (wanted, picture)
    }
    reading[key] = (wanted, task)
    await task.value
  }

  /// Drops the pictures of displays that are gone.
  public func keepOnlyConnected() {
    keep(only: Set(MacDisplays.current().map(\.id)))
  }

  func keep(only displays: Set<DisplayID>) {
    kept = kept.filter { displays.contains($0.key.display) }
    reading = reading.filter { displays.contains($0.key.display) }
  }

  @concurrent
  private static func readFile(
    _ file: WallpaperFile?, isDark: Bool, longestSide: Int
  ) async -> CGImage? {
    file?.picture(isDark: isDark, longestSide: longestSide)
  }
}
