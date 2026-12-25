/// Where the Zonewright window is: its page, what a search led to, and which pages show more options.
public struct WindowPlace: Equatable, Sendable {
  /// A row the window was sent to. Counted, so that being sent there again scrolls there again.
  public struct Found: Hashable, Sendable {
    public let rowID: SettingRow.ID
    let visit: Int
  }

  public private(set) var page: WindowPage
  /// The section the Settings tab goes back to.
  public private(set) var section: WindowPage
  public private(set) var found: Found?
  /// The pages whose "More options" are open.
  public private(set) var pagesShowingMore: Set<WindowPage> = []
  /// Whether the Layouts tab has the editor open. It stays so while another tab shows.
  public private(set) var isEditing = false
  private var visits = 0

  public var showsEditor: Bool { page == .layouts && isEditing }

  public init(page: WindowPage = .layouts, section: WindowPage = .general) {
    self.page = page
    self.section = page.tab == .settings ? page : section
    if self.section.tab != .settings { self.section = .general }
  }

  public mutating func show(tab: WindowTab) {
    switch tab {
    case .layouts: show(.layouts)
    case .settings: show(section)
    }
  }

  /// The page of all layouts, also when the editor was left open in its place.
  public mutating func showAllLayouts() {
    show(.layouts)
    isEditing = false
  }

  public mutating func show(_ page: WindowPage) {
    guard page != self.page else { return }
    self.page = page
    if page.tab == .settings { section = page }
    found = nil
  }

  /// Turns to the row's page, with "More options" open when the row is in there.
  public mutating func show(_ row: SettingRow, on page: WindowPage) {
    show(page)
    // The editor has no rows.
    if page == .layouts { isEditing = false }
    if row.isInMoreOptions { pagesShowingMore.insert(page) }
    visits += 1
    found = Found(rowID: row.id, visit: visits)
  }

  public mutating func showEditor() {
    show(.layouts)
    isEditing = true
    found = nil
  }

  public mutating func closeEditor() {
    isEditing = false
  }

  public mutating func setShowsMore(_ showsMore: Bool, on page: WindowPage) {
    if showsMore { pagesShowingMore.insert(page) } else { pagesShowingMore.remove(page) }
  }
}
