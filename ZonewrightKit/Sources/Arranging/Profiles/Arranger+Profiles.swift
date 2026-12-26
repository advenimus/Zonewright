import Library
import ZoneModel

extension Arranger {
  /// Long enough for displays that come back one after another after sleep. Time asleep does not
  /// count, so displays still on their way at wake get all of it.
  public static func waitForDisplaysToSettle() async throws {
    try await Task.sleep(for: .seconds(3), clock: .suspending)
  }

  /// Each change starts the wait over.
  func switchProfileOnceDisplaysSettle() {
    displayWatch.settling?.cancel()
    let settle = displaysSettle
    displayWatch.settling = Task { [weak self] in
      do { try await settle() } catch { return }
      self?.displayWatch.settling = nil
      self?.switchProfileForDisplays()
    }
  }

  /// Only another set of displays switches, so that a choice made by hand outlasts a new resolution
  /// or a display that is gone for a moment.
  private func switchProfileForDisplays() {
    let connected = Set(displays.map(\.id))
    // None at all is a Mac whose screens are asleep.
    guard !connected.isEmpty, connected != displayWatch.settled else { return }
    remember(connected)
    if switchesProfiles { switchToBestProfile(keeping: library.activeProfile) }
  }

  /// For when the choice made for the connected displays no longer counts: chooses again now, or
  /// once displays that are still changing have settled.
  func chooseProfileAgain(keeping current: ProfileID?) {
    if displayWatch.settling == nil {
      switchToBestProfile(keeping: current)
    } else {
      displayWatch.settled = nil
    }
  }

  private func switchToBestProfile(keeping current: ProfileID?) {
    let connected = Set(displays.map(\.id))
    guard let best = library.profiles.mostSpecific(for: connected, keeping: current),
      best != library.activeProfile
    else { return }
    onProfileSwitch(activate(best))
  }

  /// The person's choice stands until another set of displays is connected.
  func activateByHand(_ profile: ProfileID) -> Outcome {
    let result = activate(profile)
    guard result == .done else { return result }
    displayWatch.settling?.cancel()
    displayWatch.settling = nil
    remember(Set(displays.map(\.id)))
    return .done
  }

  /// While profiles switch by themselves, the best fit of the others takes the place of one that was
  /// in use.
  public func deleteProfile(_ id: ProfileID) throws(LibraryError) {
    let wasInUse = id == library.activeProfile
    try library.deleteProfile(id)
    if wasInUse && switchesProfiles { chooseProfileAgain(keeping: nil) }
  }

  /// Saved too, so that starting the app again is no change of displays. None means they are not
  /// known.
  private func remember(_ connected: Set<DisplayID>) {
    guard !connected.isEmpty else { return }
    displayWatch.settled = connected
    library.noteSettledDisplays(connected)
  }

  private func activate(_ profile: ProfileID) -> Outcome {
    do {
      if try library.activateIfNeeded(profile) { restoreScene(of: profile) }
      return .done
    } catch LibraryError.noSuchProfile {
      return .nothingToDo(.noSuchProfile)
    } catch {
      return .refused(.notSaved)
    }
  }
}

extension Arranger {
  /// In a turn of its own, once the one that switched the profile is over.
  private func restoreScene(of profile: ProfileID) {
    guard let scene = library.scene(for: profile) else { return }
    Task { onSceneRestore(await perform(.restoreScene(scene))) }
  }
}

extension [DisplayProfile] {
  /// Of those whose displays are all connected, one for the most displays: the current one when it
  /// is among them, or else the newest. Nil when none has all its displays.
  func mostSpecific(for connected: Set<DisplayID>, keeping current: ProfileID?) -> ProfileID? {
    let fitting = filter { $0.displays.isSubset(of: connected) }
    guard let most = fitting.map(\.displays.count).max() else { return nil }
    let best = fitting.filter { $0.displays.count == most }
    return best.contains { $0.id == current } ? current : best.last?.id
  }
}
