import DesktopKit
import Testing

@Suite("Desktop contract")
struct ContractTests {
  @Test("a desktop, its snapshots, results and events can cross actors")
  func valuesAreSendable() {
    requireSendable((any Desktop).self)
    requireSendable(DesktopSnapshot.self)
    requireSendable(PlacementResult.self)
    requireSendable(DesktopEvent.self)
  }

  private func requireSendable<Value: Sendable>(_: Value.Type) {}
}
