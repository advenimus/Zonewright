import Arranging
import Library
import SwiftUI
import ZoneModel

struct AppRuleRow: View {
  struct Actions {
    let ignore: () -> Void
    /// The zone is nil when no layout has one.
    let place: (ZoneID?, DisplayID) -> Void
    let delete: () -> Void
  }

  private static let iconSide = 26.0
  private static let spacing = 12.0

  let rule: AppRule
  let hasNoAccess: Bool
  let arranger: Arranger
  let actions: Actions

  @State private var picksZone = false

  private var library: Library { arranger.library }

  var body: some View {
    let installed = rule.app.appName
    let name = installed ?? rule.app.rawValue
    let troubles = library.troubles(
      of: rule, connected: arranger.displays.map(\.id), hasNoAccess: hasNoAccess,
      isInstalled: installed != nil)
    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: Self.spacing) {
        AppIcon(app: rule.app, size: Self.iconSide)
        Text(name)
          .fontWeight(.medium)
          .lineLimit(1)
          .truncationMode(.middle)
          .help(name)
          .layoutPriority(1)
        Spacer(minLength: 0)
        if case .place(let zone, let display) = rule.action {
          zoneButton(zone, on: display, app: name)
        }
        Picker("Rule for \(installed ?? "this app")", selection: isPlacing) {
          Text("Opens in a zone").tag(true)
          Text("Ignored").tag(false)
        }
        .labelsHidden()
        .fixedSize()
        .frame(width: 140, alignment: .trailing)
        Button("Delete", systemImage: "trash", action: actions.delete)
          .buttonStyle(.quiet)
          .help("Delete")
          .accessibilityLabel("Delete the rule for \(installed ?? "this app")")
      }
      ForEach(troubles, id: \.self) { trouble in
        Label(AppRulesText.message(for: trouble), systemImage: "exclamationmark.triangle.fill")
          .font(.callout)
          .foregroundStyle(Color.trouble)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.leading, Self.iconSide + Self.spacing)
      }
    }
    .padding(.leading, PageRowSpace.side)
    .padding(.trailing, 8)
    .padding(.vertical, PageRowSpace.above)
    .frame(minHeight: 48)
    .settingsRow(.appRule(rule, name: installed), on: PageShape.card)
  }

  /// Says where the app goes, and opens the choice of it.
  private func zoneButton(_ zone: ZoneID, on display: DisplayID, app: String) -> some View {
    let layout = library.layout(with: zone)
    let number = layout?.zones.firstIndex { $0.id == zone }
    let place = number.flatMap { number in
      layout.map { AppRulesText.place(number + 1, of: $0.name) }
    }
    return Button {
      picksZone = true
    } label: {
      HStack(spacing: 10) {
        Text(place ?? AppRulesText.chooseZone)
          .lineLimit(1)
          .truncationMode(.middle)
        LayoutPicture(zones: layout?.zones ?? [], lit: .only([zone]))
          .frame(width: 78, height: 22)
      }
      .padding(.horizontal, 8)
      .frame(height: 32)
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .help(place ?? AppRulesText.chooseZone)
    .accessibilityLabel("Zone for \(app): \(place ?? "none")")
    .popover(isPresented: $picksZone, arrowEdge: .bottom) {
      ZonePicker(zone: zone, display: display, arranger: arranger, place: actions.place)
    }
  }

  private var isPlacing: Binding<Bool> {
    Binding(
      get: { rule.action != .ignore },
      set: { isPlacing in
        guard isPlacing else { return actions.ignore() }
        guard let display = arranger.displays.first else { return }
        let inUse = arranger.layoutOutsideFullScreen(on: display)
        let zone = ([inUse] + library.layouts).lazy.compactMap(\.zones.first).first
        actions.place(zone?.id, display.id)
      })
  }
}

/// Stands where the list will be.
struct EmptyRulePicture: View {
  var body: some View {
    let zones = LayoutTemplate.priority.zones()
    LayoutPicture(zones: zones, lit: .only(Set(zones.suffix(1).map(\.id))))
  }
}
