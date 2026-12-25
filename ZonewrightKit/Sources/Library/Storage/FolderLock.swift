import Darwin
import Foundation

/// Keeps other running copies from a library folder. The system lets go of it if this one crashes.
struct FolderLock {
  private let descriptor: Int32

  /// Waits for whoever has the folder, which is for as long as a small file takes to write. Makes the
  /// folder when there is none.
  init(_ folder: URL) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    // The folder itself is locked, so that no file has to be left in it for this.
    descriptor = open(folder.path, O_RDONLY | O_CLOEXEC)
    guard descriptor >= 0 else { throw Self.lastError }
    while flock(descriptor, LOCK_EX) != 0 {
      let error = Self.lastError
      guard error.code == .EINTR else {
        close(descriptor)
        throw error
      }
    }
  }

  func release() {
    close(descriptor)
  }

  private static var lastError: POSIXError {
    POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
  }
}
