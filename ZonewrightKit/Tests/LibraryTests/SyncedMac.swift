import Foundation
import Library
import TestSupport

/// One Mac with a library of its own that syncs through a fake iCloud.
@MainActor
final class SyncedMac {
  let folder = LibraryFolder()
  let library: Library
  let store = FakeCloudStore()
  let defaults = MemoryDefaults()
  private(set) var sync: CloudSync

  init(_ device: String, isOn: Bool = true) {
    library = folder.open(device: device)
    let preferences = Preferences(defaults: defaults)
    preferences.sync.isOn = isOn
    sync = Self.makeSync(library, store, preferences)
    sync.start()
  }

  private static func makeSync(
    _ library: Library, _ store: FakeCloudStore, _ preferences: Preferences
  ) -> CloudSync {
    CloudSync(library: library, cloud: store, preferences: preferences, settle: {})
  }

  /// Quits and opens again.
  func restart() {
    sync = Self.makeSync(library, store, Preferences(defaults: defaults))
    sync.start()
  }

  func wait(days: Double) {
    folder.now += days * 24 * 60 * 60
  }
}
