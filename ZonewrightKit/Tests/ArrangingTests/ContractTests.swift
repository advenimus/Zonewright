import Arranging
import Testing

@Suite("Arranging contract")
struct ContractTests {
  @Test("commands and outcomes can cross actors")
  func valuesAreSendable() {
    requireSendable(Command.self)
    requireSendable(Outcome.self)
  }

  private func requireSendable<Value: Sendable>(_: Value.Type) {}
}
