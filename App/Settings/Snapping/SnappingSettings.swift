import Arranging
import SwiftUI

struct SnappingSettings: View {
  let arranger: Arranger

  var body: some View {
    Page {
      TilingNotice(arranger: arranger)
      SnapPictureCard(arranger: arranger)
      SnapKeysPart(arranger: arranger)
      SnapWaysPart(arranger: arranger)
      SnapMoreOptions(arranger: arranger)
    }
  }
}
