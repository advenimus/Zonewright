import DesktopKit
import ZoneModel

/// One promise every desktop keeps, real or simulated.
public struct ContractCheck: Sendable {
  public enum RequiredAccess: Sendable {
    /// The fixture app's windows may be controlled.
    case granted
    /// They may not.
    case denied
  }

  public let name: String
  public let requiredAccess: RequiredAccess
  let body: @Sendable (Fixture) async throws -> Void

  public func run(on stage: any ContractStage) async throws {
    try await body(Fixture(stage: stage, windows: stage.openWindows()))
  }
}

public struct ContractFailure: Error, CustomStringConvertible {
  public let description: String
}

func require(_ condition: Bool, _ message: @autoclosure () -> String) throws {
  guard condition else { throw ContractFailure(description: message()) }
}
