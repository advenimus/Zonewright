/// Which groups and actions the Shortcuts section shows now, and which of the groups are open.
public struct ShortcutList: Equatable, Sendable {
  public struct Action: Equatable, Sendable {
    public let id: String
    public let title: String

    public init(id: String, title: String) {
      self.id = id
      self.title = title
    }
  }

  public struct Group: Equatable, Sendable {
    public let title: String
    public let actions: [Action]

    public init(title: String, actions: [Action]) {
      self.title = title
      self.actions = actions
    }
  }

  /// A group as it shows.
  public struct Section: Equatable, Identifiable, Sendable {
    public let title: String
    public let actionIDs: [String]
    /// Counted over all of the group, whatever the filters leave of it.
    public let setCount: Int
    /// Counted in the same way.
    public let warningCount: Int
    public let isOpen: Bool
    /// Not while the section is filtered, as a closed group would hide what matched.
    public let canClose: Bool

    public var id: String { title }
  }

  public var search = ""
  public var showsOnlySet = false
  /// The groups that were opened or closed. The others are as they are at first.
  private var chosen: [String: Bool] = [:]

  public init() {}

  /// `set` has the actions with a shortcut, and `found` is what a search of the settings led to.
  /// `warned` has those whose shortcut may not work, and `refused` those of them that macOS did not
  /// take, which are shown at once.
  public func sections(
    of groups: [Group], set: Set<String>, found: String?, warned: Set<String>,
    refused: Set<String>
  ) -> [Section] {
    let isFiltered = !search.isEmpty || showsOnlySet
    return groups.enumerated().compactMap { index, group in
      let matchesGroup = group.title.localizedStandardContains(search)
      let shown = group.actions.filter { action in
        (search.isEmpty || matchesGroup || action.title.localizedStandardContains(search))
          && (!showsOnlySet || set.contains(action.id))
      }
      guard !shown.isEmpty else { return nil }
      let atFirst =
        index == 0 || group.actions.contains { $0.id == found || refused.contains($0.id) }
      return Section(
        title: group.title, actionIDs: shown.map(\.id),
        setCount: group.actions.count { set.contains($0.id) },
        warningCount: group.actions.count { warned.contains($0.id) },
        isOpen: isFiltered || chosen[group.title] ?? atFirst, canClose: !isFiltered)
    }
  }

  public mutating func toggle(_ section: Section) {
    guard section.canClose else { return }
    chosen[section.title] = !section.isOpen
  }

  /// Makes sure that an action shows, when it is one of these. The filters must not hide what a
  /// search of all settings led to.
  public mutating func reveal(_ id: String, in groups: [Group]) {
    guard let group = groups.first(where: { $0.actions.contains { $0.id == id } }) else { return }
    search = ""
    showsOnlySet = false
    chosen[group.title] = true
  }
}
