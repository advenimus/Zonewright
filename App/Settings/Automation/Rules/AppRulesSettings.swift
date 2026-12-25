import Arranging
import Library
import SwiftUI
import ZoneModel

/// The apps with a rule, and what each rule does.
struct AppRulesSettings: View {
  let arranger: Arranger

  @Environment(\.appearsActive) private var appearsActive
  @State private var withoutAccess: Set<AppID> = []
  @State private var failure: String?

  private var library: Library { arranger.library }

  var body: some View {
    PagePart("App rules", note: AppRulesText.note) {
      Group {
        if library.appRules.isEmpty {
          EmptyPart(text: AppRulesText.empty) {
            EmptyRulePicture()
          } action: {
            chooser
          }
        } else {
          PageGroup {
            ForEach(library.appRules) { rule in
              AppRuleRow(
                rule: rule, hasNoAccess: withoutAccess.contains(rule.app), arranger: arranger,
                actions: actions(on: rule))
            }
          }
        }
      }
      .disabled(library.isReadOnly)
    } trailing: {
      HStack(spacing: 8) {
        HelpButton(subject: "app rules", text: AppRulesText.help)
        if !library.appRules.isEmpty {
          chooser.disabled(library.isReadOnly)
        }
      }
    }
    // On each change of a rule too, and on each return to the window, as from System Settings.
    .task(id: LookForAccess(rules: library.appRules, isActive: appearsActive)) {
      withoutAccess = await arranger.appsWithoutAccess(among: placedApps)
    }
    .alert("App rules", isPresented: $failure.isPresent(), presenting: failure) { _ in
    } message: {
      Text($0)
    }
  }

  private var chooser: some View {
    AppChooser(besides: Set(library.appRules.map(\.app))) { app in
      guard let app else { return failure = AppRulesText.noIdentifier }
      save(AppRule(app: app, action: .ignore))
    }
    .settingsRow(.addAppRule)
  }

  private var placedApps: Set<AppID> {
    Set(library.appRules.map(\.app)).subtracting(library.ignoredApps)
  }

  private func actions(on rule: AppRule) -> AppRuleRow.Actions {
    AppRuleRow.Actions(
      ignore: { save(AppRule(app: rule.app, action: .ignore)) },
      place: { zone, display in
        guard let zone else { return failure = AppRulesText.noZones }
        save(AppRule(app: rule.app, action: .place(zone, display)))
        Task { await arranger.askForAccess(ifNeededBy: rule.app) }
      },
      delete: {
        change { () throws(LibraryError) in try library.deleteRule(for: rule.app) }
      })
  }

  private func save(_ rule: AppRule) {
    change { () throws(LibraryError) in try library.save(rule) }
  }

  private func change(_ edit: () throws(LibraryError) -> Void) {
    do {
      try edit()
    } catch {
      failure = AppRulesText.message(for: error)
    }
  }
}

private struct LookForAccess: Equatable {
  let rules: [AppRule]
  let isActive: Bool
}
