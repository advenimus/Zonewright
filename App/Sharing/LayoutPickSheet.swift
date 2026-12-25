import SwiftUI
import ZoneModel

/// Layouts as pictures to tick, with a button that acts on those ticked.
struct LayoutPickSheet: View {
  private static let width = 420.0
  private static let rowHeight = 56.0
  private static let mostRows = 6

  let title: String
  let message: String
  let layouts: [ZoneModel.Layout]
  @Binding var picked: Set<LayoutID>
  /// A line under a layout's name in place of its zone count.
  var note: (ZoneModel.Layout) -> String? = { _ in nil }
  var problems: [String] = []
  let confirmTitle: String
  var canConfirm = true
  let confirm: () -> Void
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(.title2.weight(.semibold))
          .accessibilityAddTraits(.isHeader)
        Text(message).foregroundStyle(.secondary)
      }
      ForEach(problems, id: \.self) { problem in
        Label(problem, systemImage: "exclamationmark.triangle")
          .fixedSize(horizontal: false, vertical: true)
      }
      list
      footer
    }
    .padding(20)
    .frame(width: Self.width)
  }

  private var list: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 0) {
        ForEach(layouts) { layout in
          row(of: layout).frame(height: Self.rowHeight)
        }
      }
      .padding(.horizontal, 10)
    }
    .frame(height: Double(min(layouts.count, Self.mostRows)) * Self.rowHeight)
    .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 12))
  }

  private func row(of layout: ZoneModel.Layout) -> some View {
    Toggle(isOn: isPicked(layout.id)) {
      HStack(spacing: 12) {
        LayoutPicture(zones: layout.zones)
          .frame(width: 64, height: 40)
        VStack(alignment: .leading, spacing: 2) {
          Text(layout.name).fontWeight(.semibold).lineLimit(1)
          Text(note(layout) ?? EditorText.zoneCount(layout.zones.count))
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(2)
        }
      }
      .padding(.leading, 6)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .toggleStyle(.checkbox)
  }

  private var footer: some View {
    HStack {
      if layouts.count > 1 {
        let hasAll = picked.count == layouts.count
        Button(hasAll ? "Select None" : "Select All") {
          picked = hasAll ? [] : Set(layouts.map(\.id))
        }
      }
      Spacer()
      Button("Cancel", role: .cancel) { dismiss() }
        .keyboardShortcut(.cancelAction)
      Button(confirmTitle, action: confirm)
        .keyboardShortcut(.defaultAction)
        .disabled(picked.isEmpty || !canConfirm)
    }
  }

  private func isPicked(_ id: LayoutID) -> Binding<Bool> {
    Binding(
      get: { picked.contains(id) },
      set: { isOn in
        picked = isOn ? picked.union([id]) : picked.subtracting([id])
      })
  }
}
