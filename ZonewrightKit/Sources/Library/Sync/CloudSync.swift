import Foundation
import Observation

/// Keeps the layouts, scenes, app rules and shortcuts of this Mac the same as in iCloud. The newest
/// change to each wins.
///
/// Something missing in iCloud never takes it away here: only a delete marker does. So an empty or new
/// account costs nothing.
@MainActor
@Observable
public final class CloudSync {
  public var settings: SyncSettings {
    didSet {
      guard settings != oldValue else { return }
      preferences.sync = settings
      exchange(removesOldMarkers: true)
    }
  }
  public private(set) var state = SyncState.off
  /// Whether iCloud has something that only a newer Zonewright can read. It stays there as it is.
  public private(set) var hasNewerItems = false

  @ObservationIgnored private let library: Library
  @ObservationIgnored private let cloud: any CloudStore
  @ObservationIgnored private let preferences: Preferences
  @ObservationIgnored private let settle: @MainActor () async throws -> Void
  @ObservationIgnored private var settling: Task<Void, Never>?
  @ObservationIgnored private var isExchanging = false
  /// What was stored when iCloud said there was no more room.
  @ObservationIgnored private var refusedAt: CloudUsage?

  /// `settle` returns once changes that follow each other can be taken to have stopped, and throws
  /// when cancelled.
  public init(
    library: Library, cloud: any CloudStore, preferences: Preferences = Preferences(),
    settle: @escaping @MainActor () async throws -> Void = CloudSync.waitForChangesToSettle
  ) {
    self.library = library
    self.cloud = cloud
    self.preferences = preferences
    self.settle = settle
    settings = preferences.sync
  }

  public static func waitForChangesToSettle() async throws {
    try await Task.sleep(for: .seconds(2))
  }

  public func start() {
    cloud.onEvent = { [weak self] in self?.handle($0) }
    library.onLayoutFileChange = { [weak self] in self?.sendSoon() }
    exchange(removesOldMarkers: true)
  }

  public func syncNow() {
    exchange(removesOldMarkers: true)
  }

  private func handle(_ event: CloudEvent) {
    switch event {
    case .changed:
      exchange()
    case .accountChanged:
      refusedAt = nil
      exchange()
    case .storageFull:
      // Trying again at once would only be refused again.
      let usage = CloudUsage(cloud.entries)
      refusedAt = usage
      if settings.isOn { state = .storageFull(unsent: 0, limit: usage.likelyLimit) }
    }
  }

  private func sendSoon() {
    guard !isExchanging, settings.isOn, cloud.access != .signedOut else { return }
    state = .waiting
    settling?.cancel()
    settling = Task { [weak self, settle] in
      do {
        try await settle()
        try Task.checkCancellation()
      } catch {
        return
      }
      self?.exchange()
    }
  }

  /// Old delete markers are not removed from iCloud each time, as a Mac whose clock is behind puts them
  /// back, and the two would go on forever.
  private func exchange(removesOldMarkers: Bool = false) {
    settling?.cancel()
    settling = nil
    guard settings.isOn else { return state = .off }
    guard cloud.access != .signedOut else { return state = .notSignedIn }
    isExchanging = true
    defer { isExchanging = false }
    do {
      let unsent = try takeAndSend(removesOldMarkers: removesOldMarkers)
      let isSaved = cloud.synchronize()
      // Keys go first, as making room for bytes would not help then.
      if let limit = unsent.contains(.items) ? .items : unsent.first ?? refusedAt?.likelyLimit {
        state = .storageFull(unsent: unsent.count, limit: limit)
      } else {
        state = isSaved && cloud.access == .ready ? .upToDate : .waiting
      }
    } catch {
      Log.library.error("Nothing was synced: \(error, privacy: .private)")
      state = .notSaved
    }
  }

  /// Returns why there was no room, for each change that was not sent.
  private func takeAndSend(removesOldMarkers: Bool) throws -> [StorageLimit] {
    let entries = cloud.entries
    let readable = entries.reduce(into: [String: SyncItem]()) { items, entry in
      items[entry.key] = SyncItem(entry.value, for: entry.key, forms: library.forms)
    }
    hasNewerItems = readable.count < entries.count
    let kinds = settings.recordKinds
    let theirs = readable.filter { kinds.contains($0.value.kind) }
    let ours = try library.take(theirs.values.sorted(by: SyncItem.isOlder), of: kinds)

    let limit = library.deleteMarkerLimit
    var usage = CloudUsage(entries)
    if removesOldMarkers {
      for (key, item) in theirs where item.isDeleteMarker(before: limit) {
        cloud.set(nil, for: key)
        usage.remove(key)
      }
    }
    let changes = try ours.filter { item in
      guard !item.isUntouched, !item.isDeleteMarker(before: limit) else { return false }
      if let their = theirs[item.key] { return try item.isNewer(than: their) }
      return entries[item.key] == nil
    }
    let unsent = try send(changes, into: &usage)
    if let refusedAt, usage.isLess(than: refusedAt) { self.refusedAt = nil }
    return unsent
  }

  private func send(_ changes: [SyncItem], into usage: inout CloudUsage) throws -> [StorageLimit] {
    // A smaller replacement can make room even when it is not a deletion.
    var smaller: [(String, Data)] = []
    var remaining: [(String, Data)] = []
    for item in changes.sorted(by: SyncItem.goesFirst) {
      let key = item.key
      let data = try item.data()
      if usage.makesRoom(data.count, for: key) {
        smaller.append((key, data))
      } else {
        remaining.append((key, data))
      }
    }
    var unsent: [StorageLimit] = []
    for (key, data) in smaller + remaining {
      if let limit = usage.add(data.count, for: key) {
        unsent.append(limit)
      } else {
        cloud.set(data, for: key)
      }
    }
    return unsent
  }
}
