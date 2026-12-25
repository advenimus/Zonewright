import Arranging
import Library
import SwiftUI

/// The search, and under it the sections or what the search found.
struct SettingsSidebar: View {
  @Bindable var navigation: WindowNavigation
  let arranger: Arranger

  @Environment(ShortcutKeys.self) private var keys
  @Environment(CloudSync.self) private var sync: CloudSync?
  @Environment(AppUpdates.self) private var updates: AppUpdates?
  @State private var showsKeyboardRing = false

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      SearchField(prompt: "Search settings", text: $navigation.query)
        .onSubmit { if let first = hits.first { show(first) } }
      if navigation.query.trimmingCharacters(in: .whitespaces).isEmpty {
        sections
      } else {
        results
      }
    }
    .padding(12)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  private var sections: some View {
    let troubled = arranger.sectionsWithTrouble(
      pausesShortcuts: keys.board.hasPausedShortcuts)
    return VStack(spacing: 2) {
      ForEach(WindowPage.settings, id: \.self) { page in
        SectionButton(
          page: page, isChosen: page == navigation.place.page, hasTrouble: troubled.contains(page)
        ) {
          showsKeyboardRing = false
          navigation.place.show(page)
        }
        .keyboardRing(
          showsKeyboardRing && page == navigation.place.page, on: SectionButton.shape)
      }
    }
    .keyboardFocusable(showsRing: $showsKeyboardRing)
    .onMoveCommand { direction in
      showsKeyboardRing = true
      switch direction {
      case .up: move(by: -1)
      case .down: move(by: 1)
      default: break
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Sections")
  }

  private func move(by step: Int) {
    let pages = WindowPage.settings
    guard let current = pages.firstIndex(of: navigation.place.page),
      pages.indices.contains(current + step)
    else { return }
    navigation.place.show(pages[current + step])
  }

  private var results: some View {
    let hits = hits
    return ScrollView {
      VStack(alignment: .leading, spacing: 2) {
        ForEach(hits) { hit in
          HitButton(hit: hit, isShown: navigation.place.found?.rowID == hit.row.id) { show(hit) }
        }
        if hits.isEmpty {
          Text("Nothing matches. Try a shorter word.")
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9)
            .padding(.top, 4)
        }
      }
    }
    .scrollIndicators(.never)
  }

  private func show(_ hit: SettingHit) {
    navigation.place.show(hit.row, on: hit.page)
  }

  private var hits: [SettingHit] {
    let catalog = SettingsCatalog(
      arranger: arranger, shortcuts: keys.rows, sync: sync?.settings, hasUpdates: updates != nil,
      hasProjectPage: Bundle.main.projectPage != nil, appName: \.appName)
    return catalog.hits(for: navigation.query)
  }
}

private struct SectionButton: View {
  static let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)

  let page: WindowPage
  let isChosen: Bool
  let hasTrouble: Bool
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      HStack(spacing: 9) {
        Image(systemName: page.symbol)
          .fontWeight(.medium)
          .frame(width: 20)
          .accessibilityHidden(true)
        Text(page.title).fontWeight(isChosen ? .semibold : .regular)
        Spacer(minLength: 0)
        if hasTrouble {
          Image(systemName: "exclamationmark.triangle.fill")
            .font(.subheadline)
            .foregroundStyle(isChosen ? Color.onZoneAccent : .trouble)
            .accessibilityLabel("Needs attention")
        }
      }
      .foregroundStyle(isChosen ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary))
      .padding(.horizontal, 9)
      .frame(height: 32)
      .background(isChosen ? Color.zoneAccent : .clear, in: Self.shape)
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }
}

private struct HitButton: View {
  let hit: SettingHit
  let isShown: Bool
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      VStack(alignment: .leading, spacing: 1) {
        Text(hit.row.title).lineLimit(2).multilineTextAlignment(.leading)
        Text(hit.page.title).font(.subheadline).foregroundStyle(.secondary)
      }
      .padding(.horizontal, 9)
      .padding(.vertical, 5)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        isShown ? PageGrey.raisedCard : .clear, in: .rect(cornerRadius: 8, style: .continuous)
      )
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .combine)
  }
}
