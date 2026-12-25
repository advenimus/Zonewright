import Arranging
import Library
import SwiftUI
import ZoneModel

/// The display profiles: which one is in use, what each brings, and what can be done with them.
struct ProfilesSettings: View {
  /// What the name asked for is for.
  private enum Naming {
    case new(empty: Bool)
    case rename(ProfileID)
  }

  let arranger: Arranger

  @Environment(\.foundSettingRow) private var found
  @State private var failure: String?
  @State private var naming: Naming?
  @State private var name = ""
  @State private var deleting: DisplayProfile?

  private var library: Library { arranger.library }

  var body: some View {
    let isEmpty = library.hasOnlyStartingProfile && !isLedToARow
    PagePart("Display profiles", note: ProfilesText.note) {
      if isEmpty {
        EmptyPart(text: ProfilesText.empty) {
          EmptyProfilePicture()
        } action: {
          newMenu
        }
      } else {
        list
      }
    } trailing: {
      HStack(spacing: 8) {
        HelpButton(subject: "display profiles", text: ProfilesText.help)
        if !isEmpty { newMenu }
      }
    }
    .alert(namingTitle, isPresented: $naming.isPresent(), presenting: naming) { naming in
      TextField("Name", text: $name)
      Button("Save") { save(naming) }
      Button("Cancel", role: .cancel) {}
    }
    .confirmationDialog(
      "Delete \(deleting?.name ?? "profile")?", isPresented: $deleting.isPresent(),
      presenting: deleting
    ) { profile in
      Button("Delete", role: .destructive) {
        change { () throws(LibraryError) in try arranger.deleteProfile(profile.id) }
      }
    } message: { _ in
      Text("You cannot undo this.")
    }
    .alert("Display profiles", isPresented: $failure.isPresent(), presenting: failure) { _ in
    } message: {
      Text($0)
    }
  }

  private var list: some View {
    PageGroup {
      ForEach(library.profiles) { profile in
        ProfileRow(profile: profile, arranger: arranger, actions: actions(on: profile))
      }
      SwitchRow(row: .switchProfiles, note: ProfilesText.switchNote, isOn: switchesProfiles)
    }
  }

  /// Whether a search of the settings asked for a row that only the list has.
  private var isLedToARow: Bool {
    let rows = [SettingRow.switchProfiles] + library.profiles.map(SettingRow.profile)
    return rows.contains { $0.id == found?.rowID }
  }

  private var newMenu: some View {
    Menu("New profile") {
      Button("From the current setup…") { ask(for: .new(empty: false), suggesting: "") }
      Button("Empty…") { ask(for: .new(empty: true), suggesting: "") }
    }
    .fixedSize()
    .settingsRow(.newProfile)
    .background { Color.clear.settingsRow(.newEmptyProfile) }
  }

  private func actions(on profile: DisplayProfile) -> ProfileRow.Actions {
    ProfileRow.Actions(
      use: { activate(profile.id) },
      rename: { ask(for: .rename(profile.id), suggesting: profile.name) },
      delete: { deleting = profile },
      setScene: { scene in
        change { () throws(LibraryError) in try library.setScene(scene, for: profile.id) }
      })
  }

  private var switchesProfiles: Binding<Bool> {
    Binding(
      get: { arranger.switchesProfiles },
      set: {
        arranger.switchesProfiles = $0
        Preferences().switchesProfiles = $0
      })
  }

  private var namingTitle: String {
    switch naming {
    case .rename: "Rename Profile"
    case .new, nil: "New Profile"
    }
  }

  private func ask(for naming: Naming, suggesting suggestion: String) {
    name = suggestion
    self.naming = naming
  }

  private func save(_ naming: Naming) {
    change { () throws(LibraryError) in
      switch naming {
      case .rename(let profile):
        try library.renameProfile(profile, to: name)
      case .new(let empty):
        let profile = try library.addProfile(
          named: name, for: Set(arranger.displays.map(\.id)), copyingLayoutsInUse: !empty)
        // Layouts are chosen for the profile in use, so a new one is put to use.
        activate(profile)
      }
    }
  }

  private func activate(_ profile: ProfileID) {
    Task {
      failure = DisplaysText.failure(of: await arranger.perform(.activateProfile(profile)))
    }
  }

  private func change(_ edit: () throws(LibraryError) -> Void) {
    do {
      try edit()
    } catch {
      failure = ProfilesText.message(for: error)
    }
  }
}
