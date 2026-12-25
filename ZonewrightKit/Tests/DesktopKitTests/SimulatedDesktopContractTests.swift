import DesktopContract
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Desktop contract on the simulator")
struct SimulatedDesktopContractTests {
  @Test("keeps every promise made with access", arguments: checks(needing: .granted))
  func keepsPromiseWithAccess(check: ContractCheck) async throws {
    try await check.run(on: SimulatedStage(access: .allApps))
  }

  @Test(
    "keeps every promise made without access to the app", arguments: checks(needing: .denied),
    [SimulatedAccess.none, .apps([AppID(rawValue: "com.example.other")])])
  func keepsPromiseWithoutAccess(check: ContractCheck, access: SimulatedAccess) async throws {
    try await check.run(on: SimulatedStage(access: access))
  }

  @Test("keeps every promise about dragging", arguments: DesktopContract.dragChecks)
  func keepsPromiseAboutDragging(check: ContractCheck) async throws {
    try await check.run(on: SimulatedStage(access: .allApps))
  }

  private static func checks(needing access: ContractCheck.RequiredAccess) -> [ContractCheck] {
    DesktopContract.checks.filter { $0.requiredAccess == access }
  }
}

extension ContractCheck: CustomTestStringConvertible {
  public var testDescription: String { name }
}
