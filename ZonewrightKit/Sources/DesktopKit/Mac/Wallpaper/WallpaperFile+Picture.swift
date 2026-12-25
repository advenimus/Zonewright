import Foundation
import ImageIO

extension WallpaperFile {
  /// The picture, no longer than `longestSide` pixels. Of a wallpaper that changes with the time of
  /// day, it is the one for light or dark. Nil when the file is gone, or holds no picture, as a folder
  /// or a film does not. Slow, so not for the main thread.
  func picture(isDark: Bool, longestSide: Int) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: longestSide,
    ]
    return CGImageSourceCreateThumbnailAtIndex(
      source, Self.index(in: source, isDark: isDark), options as CFDictionary)
  }

  private static func index(in source: CGImageSource, isDark: Bool) -> Int {
    let chosen = CGImageSourceCopyMetadataAtIndex(source, 0, nil).flatMap { metadata in
      DynamicWallpaper.pictures { name in
        CGImageMetadataCopyStringValueWithPath(metadata, nil, name as CFString) as String?
      }
    }
    let index =
      chosen.map { isDark ? $0.dark : $0.light } ?? CGImageSourceGetPrimaryImageIndex(source)
    return (0..<CGImageSourceGetCount(source)).contains(index) ? index : 0
  }
}
