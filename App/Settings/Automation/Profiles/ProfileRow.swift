import Arranging
import Library
import SwiftUI

struct ProfileRow: View {
  struct Actions {
    let use: () -> Void
    let rename: () -> Void
    let delete: () -> Void
    let setScene: (SceneID?) -> Void
  }

  private static let pickerWidth = 210.0

  let profile: DisplayProfile
  let arranger: Arranger
  let actions: Actions

  private var library: Library { arranger.library }

  var body: some View {
    let isActive = profile.id == library.activeProfile
    let isLast = library.profiles.count == 1
    HStack(spacing: 14) {
      ProfilePicture(profile: profile, displays: arranger.displays, isActive: isActive)
      VStack(alignment: .leading, spacing: 1) {
        Text(profile.name)
          .fontWeight(isActive ? .semibold : .regular)
          .lineLimit(1)
          .help(profile.name)
        Text(ProfilesText.summary(of: profile, connected: arranger.displays.map(\.id)))
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(isActive ? .isSelected : [])
      Spacer(minLength: 8)
      if !library.scenes.isEmpty { scenePicker }
      Group {
        if isActive {
          Text("In use").foregroundStyle(.secondary)
        } else {
          Button("Use", action: actions.use).accessibilityLabel("Use \(profile.name)")
        }
      }
      .frame(width: 52)
      DotsMenu("More for \(profile.name)") {
        Button("Rename…", action: actions.rename)
        Button("Delete…", role: .destructive, action: actions.delete)
          .disabled(isLast)
      }
    }
    .padding(.leading, PageRowSpace.side)
    .padding(.trailing, 8)
    .padding(.vertical, PageRowSpace.above)
    .frame(minHeight: 52)
    .contextMenu {
      Button("Use", action: actions.use).disabled(isActive)
      Button("Rename…", action: actions.rename)
      Button("Delete…", role: .destructive, action: actions.delete).disabled(isLast)
    }
    .settingsRow(.profile(profile), on: PageShape.card)
  }

  private var scenePicker: some View {
    Picker(
      "Scene for \(profile.name)",
      selection: Binding(get: { library.scene(for: profile.id) }, set: { actions.setScene($0) })
    ) {
      Text("No scene").tag(SceneID?.none)
      Divider()
      ForEach(library.scenes) { Text("Restores \($0.name)").tag(SceneID?.some($0.id)) }
    }
    .labelsHidden()
    .frame(width: Self.pickerWidth)
    .help(ScenesText.profileExplanation)
    .settingsRow(.scene(of: profile))
  }
}
