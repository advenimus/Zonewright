import Arranging
import Library
import SwiftUI
import ZoneModel

/// The actions by task, each with a picture and the recorder of its shortcut.
struct ShortcutsSettings: View {
  private static let searchWidth = 240.0

  @Environment(ShortcutKeys.self) private var keys
  @Environment(\.foundSettingRow) private var found
  @State private var list = ShortcutList()

  var body: some View {
    let board = keys.board
    let groups = keys.groups
    let listed = groups.map(\.listed)
    let actions = Dictionary(
      groups.flatMap(\.actions).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    let set = Set(actions.keys.filter { board.state(of: $0).keys != nil })
    let warned = Set(actions.values.filter { keys.warning(for: $0, on: board) != nil }.map(\.id))
    let sections = list.sections(
      of: listed, set: set, found: found?.rowID, warned: warned, refused: keys.refused)

    Page {
      notices(board)
      VStack(alignment: .leading, spacing: 10) {
        filters.padding(.bottom, 4)
        ForEach(sections) { section in
          ShortcutGroupCard(
            section: section, actions: section.actionIDs.compactMap { actions[$0] },
            inGroup: groups.first { $0.title == section.title }?.actions ?? [], board: board
          ) { list.toggle(section) }
        }
        if sections.isEmpty {
          Text(list.search.isEmpty ? ShortcutsText.noneSet : ShortcutsText.noMatch)
            .foregroundStyle(.secondary)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
      }
      ShortcutOptions()
    }
    .onChange(of: found, initial: true) {
      if let found { list.reveal(found.rowID, in: listed) }
    }
  }

  @ViewBuilder
  private func notices(_ board: ShortcutBoard) -> some View {
    if board.hasPausedShortcuts {
      PageNotice(
        ShortcutsText.pausedTitle, text: ShortcutsText.pausedExplanation,
        symbol: "speaker.wave.2.fill"
      ) {
        Button(ShortcutsText.useControlCommand) { keys.use(.controlCommand) }
      }
    }
    if !keys.refused.isEmpty {
      PageNotice(ShortcutsText.refused(keys.refused.count))
    }
  }

  private var filters: some View {
    HStack(spacing: 12) {
      SearchField(prompt: "Find an action", text: $list.search)
        .frame(width: Self.searchWidth)
      Spacer(minLength: 0)
      Picker(SettingRow.showsOnlySet.title, selection: $list.showsOnlySet) {
        Text("All").tag(false)
        Text("With a shortcut").tag(true)
      }
      .pickerStyle(.segmented)
      .labelsHidden()
      .fixedSize()
      .settingsRow(.showsOnlySet)
    }
  }
}

extension WindowActionGroup {
  fileprivate var listed: ShortcutList.Group {
    ShortcutList.Group(
      title: title, actions: actions.map { ShortcutList.Action(id: $0.id, title: $0.title) })
  }
}
