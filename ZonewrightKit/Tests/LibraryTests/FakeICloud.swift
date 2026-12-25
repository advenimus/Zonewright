import Foundation
import Library

/// One iCloud account, as its key-value storage reaches the Macs signed in to it.
@MainActor
final class FakeICloud {
  var values: [String: Data] = [:]

  /// Brings what each Mac wrote up, the last one winning whatever it says, and then everything down
  /// to all of them, until no Mac has more to say.
  func deliver(among macs: FakeCloudStore...) {
    for _ in 0..<10 {
      let online = macs.filter { $0.access == .ready }
      for mac in online { mac.upload(to: self) }
      let changed = online.filter { $0.entries != values }
      for mac in changed { mac.download(values) }
      if online.allSatisfy({ $0.outbox.isEmpty }) { return }
    }
    fatalError("The Macs never agree.")
  }

  func text(of key: String) -> String? {
    values[key].map { String(decoding: $0, as: UTF8.self) }
  }
}

/// iCloud as one Mac sees it: a copy on this Mac that is exchanged later.
@MainActor
final class FakeCloudStore: CloudStore {
  var access = CloudAccess.ready
  var onEvent: ((CloudEvent) -> Void)?
  var synchronizes = true
  /// macOS throws away what is written before the first download.
  var hasDownloaded = true
  private(set) var entries: [String: Data] = [:]
  private(set) var outbox: [String: Data?] = [:]
  private(set) var writes = 0
  private var bytes: Int { entries.values.reduce(0) { $0 + $1.count } }

  func set(_ value: Data?, for key: String) {
    precondition(key.utf8.count <= 128, "macOS stops the app for such a key.")
    guard hasDownloaded else { return }
    writes += 1
    let before = bytes
    entries[key] = value
    outbox[key] = .some(value)
    precondition(entries.count <= 1024, "Too many keys.")
    precondition(bytes <= max(1_000_000, before), "Too much.")
  }

  func synchronize() -> Bool { synchronizes }

  func upload(to account: FakeICloud) {
    for (key, value) in outbox { account.values[key] = value }
    outbox = [:]
  }

  func download(_ values: [String: Data]) {
    entries = values
    hasDownloaded = true
    onEvent?(.changed)
  }

  /// Another account, or none, takes the place of the one before.
  func signIn(to account: FakeICloud?) {
    access = account == nil ? .signedOut : .ready
    entries = account?.values ?? [:]
    outbox = [:]
    onEvent?(.accountChanged)
  }
}
