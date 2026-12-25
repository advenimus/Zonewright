import Foundation

/// Whether what is stored in iCloud can be exchanged now.
public enum CloudAccess: Hashable, Sendable {
  case ready
  case offline
  case signedOut
}

public enum CloudEvent: Hashable, Sendable {
  /// Another Mac's changes arrived, or `access` is no longer what it was.
  case changed
  case accountChanged
  /// iCloud refused what was written, as there is no room for it.
  case storageFull
}

/// The key-value storage of the person's iCloud account, as far as this Mac has it. What is set here
/// reaches the other Macs later, and of two that set one key iCloud keeps either.
@MainActor
public protocol CloudStore: AnyObject {
  var access: CloudAccess { get }
  var entries: [String: Data] { get }
  var onEvent: ((CloudEvent) -> Void)? { get set }

  /// Nil removes the key.
  func set(_ value: Data?, for key: String)
  /// Whether what was set is saved for iCloud to pick up.
  func synchronize() -> Bool
}
