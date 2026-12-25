import KeyboardShortcuts
import Library
import SwiftUI
import ZoneModel

/// Records the shortcut of one action, and asks before taking it from another. The label stands
/// before the recorder, and the question under both.
struct ShortcutRecorder<Leading: View>: View {
  /// A shortcut that another action has, waiting for the person to say whether it moves.
  private struct Move {
    let owner: String
    let keys: KeyCombo
    let apply: () throws(LibraryError) -> Void
  }

  let action: WindowAction
  let state: ShortcutState
  @ViewBuilder let label: Leading

  @Environment(ShortcutKeys.self) private var keys
  @State private var move: Move?
  @State private var failure: LibraryError?
  /// Raised to make the recorder show what is saved again.
  @State private var revision = 0

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 10) {
        HStack(spacing: 10) { label }
          .frame(maxWidth: .infinity, alignment: .leading)
        recorder
      }
      if let move { question(move) }
    }
    .alert(
      failure.map(ShortcutsText.message) ?? "",
      isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    ) {}
  }

  private var recorder: some View {
    HStack(spacing: 4) {
      if keys.isChosen(action.id) {
        Button("Reset to Default", systemImage: "arrow.uturn.backward", action: reset)
          .buttonStyle(.quiet)
          .help("Reset to default")
          .accessibilityLabel("Reset \(action.title) to default")
      }
      KeyboardShortcuts.Recorder(shortcut: Binding(get: { state.keys?.shortcut }, set: record))
        .id(revision)
        .accessibilityLabel("Shortcut for \(action.title)")
    }
    .fixedSize()
  }

  private func question(_ move: Move) -> some View {
    let used = ShortcutsText.used(move.keys.shortcut.description, by: move.owner)
    return HStack(spacing: 8) {
      Text("\(used).")
        .font(.callout)
        .foregroundStyle(Color.trouble)
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
      Button("Use it here") {
        self.move = nil
        save(move.apply)
      }
      .help(ShortcutsText.move(to: action.title, from: move.owner))
      .accessibilityHint(ShortcutsText.move(to: action.title, from: move.owner))
      Button("Keep") {
        self.move = nil
        revision += 1
      }
    }
    .controlSize(.small)
    .onAppear {
      AccessibilityNotification.Announcement("\(used).").post()
    }
  }

  private func record(_ shortcut: KeyboardShortcuts.Shortcut?) {
    move = nil
    guard let shortcut else {
      return save { () throws(LibraryError) in try keys.clear(action.id) }
    }
    let combo = KeyCombo(shortcut)
    change(to: combo, ownedBy: keys.board.owner(of: combo, besides: action.id)) {
      () throws(LibraryError) in try keys.record(combo, for: action.id)
    }
  }

  private func reset() {
    let owner = keys.board.owner(ofDefaultFor: action.id)
    change(to: keys.defaultSet.keys(for: action.id), ownedBy: owner) {
      () throws(LibraryError) in try keys.reset(action.id)
    }
  }

  private func change(
    to combo: KeyCombo?, ownedBy owner: String?,
    _ apply: @escaping () throws(LibraryError) -> Void
  ) {
    if let owner, let combo {
      move = Move(owner: keys.title(of: owner), keys: combo, apply: apply)
    } else {
      save(apply)
    }
  }

  private func save(_ change: () throws(LibraryError) -> Void) {
    do {
      try change()
    } catch {
      failure = error
      revision += 1
    }
  }
}
