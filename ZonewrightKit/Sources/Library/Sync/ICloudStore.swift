import Foundation
import Network
import Security

/// The key-value storage of the iCloud account this Mac is signed in to.
@MainActor
public final class ICloudStore: CloudStore {
  private static let entitlement = "com.apple.developer.ubiquity-kvstore-identifier"

  public var onEvent: ((CloudEvent) -> Void)?
  private let store = NSUbiquitousKeyValueStore.default
  private var isOnline = true

  /// Nil when this build was signed without the right to use iCloud, as every build from a fresh clone
  /// is.
  public init?() {
    guard let task = SecTaskCreateFromSelf(nil),
      SecTaskCopyValueForEntitlement(task, Self.entitlement as CFString, nil) != nil
    else { return nil }
    watchStore()
    watchAccount()
    watchConnection()
  }

  public var access: CloudAccess {
    if FileManager.default.ubiquityIdentityToken == nil { return .signedOut }
    return isOnline ? .ready : .offline
  }

  public var entries: [String: Data] {
    store.dictionaryRepresentation.compactMapValues { $0 as? Data }
  }

  public func set(_ value: Data?, for key: String) {
    if let value { store.set(value, forKey: key) } else { store.removeObject(forKey: key) }
  }

  public func synchronize() -> Bool {
    store.synchronize()
  }

  private func watchStore() {
    let changes = NotificationCenter.default.notifications(
      named: NSUbiquitousKeyValueStore.didChangeExternallyNotification
    ).map { $0.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int }
    Task { [weak self] in
      for await reason in changes { self?.onEvent?(Self.event(for: reason)) }
    }
  }

  private static func event(for reason: Int?) -> CloudEvent {
    switch reason {
    case NSUbiquitousKeyValueStoreQuotaViolationChange: .storageFull
    case NSUbiquitousKeyValueStoreAccountChange: .accountChanged
    default: .changed
    }
  }

  private func watchAccount() {
    let changes = NotificationCenter.default.notifications(named: .NSUbiquityIdentityDidChange)
      .map { _ in }
    Task { [weak self] in
      for await _ in changes { self?.onEvent?(.changed) }
    }
  }

  private func watchConnection() {
    Task { [weak self] in
      for await path in NWPathMonitor() {
        guard let self else { return }
        let isOnline = path.status == .satisfied
        guard isOnline != self.isOnline else { continue }
        self.isOnline = isOnline
        onEvent?(.changed)
      }
    }
  }
}
