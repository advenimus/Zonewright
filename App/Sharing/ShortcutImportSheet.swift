import SwiftUI
import ZoneModel

/// What taking the shortcuts of a Rectangle config would do, shown before anything is changed.
struct ShortcutImportSheet: View {
  private static let width = 460.0
  private static let listHeight = 320.0

  let model: EditorModel
  let offer: ShortcutOffer
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    // Worked out each time, so that it shows what will happen if the shortcuts changed meanwhile.
    let plan = model.shortcuts.board.importing(offer.shortcuts.keys)
    VStack(alignment: .leading, spacing: 14) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Import Rectangle Shortcuts")
          .font(.title2.weight(.semibold))
          .accessibilityAddTraits(.isHeader)
        Text("Nothing changes until you say so.").foregroundStyle(.secondary)
      }
      ForEach(problems, id: \.self) { problem in
        Label(problem, systemImage: "exclamationmark.triangle")
          .fixedSize(horizontal: false, vertical: true)
      }
      list(of: plan)
      footer(for: plan)
    }
    .padding(20)
    .frame(width: Self.width)
  }

  private var problems: [String] {
    model.canEdit ? offer.problems : offer.problems + [LayoutsText.message(for: .readOnly)]
  }

  private func list(of plan: ShortcutImport) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        if plan.changes.isEmpty {
          Text("Nothing to change.")
        } else {
          section("Will change") {
            ForEach(plan.changes, id: \.name) { change in
              HStack(alignment: .firstTextBaseline) {
                Text(title(change.name))
                Spacer()
                Text(
                  SharingText.newKeys(
                    change.to.shortcut.description, now: change.from?.shortcut.description)
                )
                .foregroundStyle(.secondary)
              }
              .accessibilityElement(children: .combine)
            }
          }
        }
        if !plan.clashes.isEmpty {
          section("Clashes") {
            ForEach(plan.clashes, id: \.self) { line(words(for: $0)) }
          }
        }
        let unusable = offer.shortcuts.unusable
        if !offer.shortcuts.unmatched.isEmpty || !unusable.isEmpty {
          section("No match here") {
            ForEach(unusable, id: \.self) { line(SharingText.unusable(title($0))) }
            ForEach(offer.shortcuts.unmatched, id: \.self) { line($0) }
          }
        }
      }
      .padding(14)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(height: Self.listHeight)
    .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 12))
  }

  private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(title)
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
      content()
    }
  }

  private func line(_ text: String) -> some View {
    Text(text).fixedSize(horizontal: false, vertical: true)
  }

  private func footer(for plan: ShortcutImport) -> some View {
    HStack {
      if plan.alreadySet > 0 {
        Text(SharingText.alreadySet(plan.alreadySet)).foregroundStyle(.secondary)
      }
      Spacer()
      Button("Cancel", role: .cancel) { dismiss() }
        .keyboardShortcut(.cancelAction)
      Button(SharingText.changeButton(plan.changes.count)) {
        model.take(plan)
        dismiss()
      }
      .keyboardShortcut(.defaultAction)
      .disabled(plan.changes.isEmpty || !model.canEdit)
    }
  }

  private func title(_ name: String) -> String {
    model.shortcuts.title(of: name)
  }

  private func words(for clash: ShortcutImport.Clash) -> String {
    switch clash {
    case .loses(let name, let keys, let other):
      SharingText.loses(title(name), keys.shortcut.description, to: title(other))
    case .shared(let name, let keys, let other):
      SharingText.shared(keys.shortcut.description, by: title(other), and: title(name))
    }
  }
}
