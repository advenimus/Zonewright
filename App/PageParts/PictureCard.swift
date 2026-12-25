import Library
import SwiftUI

/// A setting with a picture of what it does, a line about it and its switch. `more` is for a choice
/// that comes with it. Cards in one row are as tall as the tallest when the row has a fixed height.
struct PictureCard<Picture: View, More: View>: View {
  private static var pictureHeight: Double { 74 }

  let row: SettingRow
  let text: String
  let isOn: Binding<Bool>
  let picture: Picture
  let more: More

  init(
    row: SettingRow, text: String, isOn: Binding<Bool>, @ViewBuilder picture: () -> Picture,
    @ViewBuilder more: () -> More = EmptyView.init
  ) {
    self.row = row
    self.text = text
    self.isOn = isOn
    self.picture = picture()
    self.more = more()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      picture
        .frame(maxWidth: .infinity)
        .frame(height: Self.pictureHeight)
        .background(PageGrey.card)
        .clipped()
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 5) {
        HStack(spacing: 6) {
          Text(row.title).fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.85)
          Spacer(minLength: 0)
          PageSwitch(row.title, isOn: isOn)
        }
        .frame(height: 24)
        Text(text)
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
        more
      }
      .padding(12)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(PageGrey.card)
    .clipShape(PageShape.card)
    .settingsRow(row, on: PageShape.card)
  }
}
