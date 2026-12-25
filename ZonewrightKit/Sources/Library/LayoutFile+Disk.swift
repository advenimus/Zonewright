import Foundation
import ZoneModel

extension ImportedFile {
  public init(contentsOf url: URL) throws(LayoutFileError) {
    try self.init(Self.contents(of: url.resolvingSymlinksInPath()))
  }

  /// At most one byte more than a file may be, however large the file is. A pipe or a device is not
  /// opened, as reading one may never end.
  private static func contents(of url: URL) throws(LayoutFileError) -> Data {
    guard (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true else {
      throw .unreadable
    }
    do {
      let file = try FileHandle(forReadingFrom: url)
      return try file.read(upToCount: LayoutFile.maximumBytes + 1) ?? Data()
    } catch {
      throw .unreadable
    }
  }
}

extension LayoutFile {
  public static func write(_ layouts: [Layout], to url: URL) throws(LayoutFileError) {
    let data = try data(for: layouts)
    do {
      try data.write(to: url, options: .atomic)
    } catch {
      throw .unwritable
    }
  }
}
