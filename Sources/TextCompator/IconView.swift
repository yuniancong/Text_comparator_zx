import SwiftUI

@MainActor
struct IconView: View {
    let state: CaptureState

    var body: some View {
        Image(nsImage: IconRenderer.makeIcon(state: state))
            .renderingMode(.template)
            .frame(width: 20, height: 18, alignment: .center)
            .padding(.horizontal, 2)
    }
}
