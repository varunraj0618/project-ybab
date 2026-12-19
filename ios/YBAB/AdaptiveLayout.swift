import SwiftUI

enum AdaptiveLayout {
    static func isWide(sizeClass: UserInterfaceSizeClass?, width: CGFloat) -> Bool {
        sizeClass == .regular || width >= 700
    }

    static var cardGrid: [GridItem] {
        [GridItem(.adaptive(minimum: 320), spacing: 16, alignment: .top)]
    }
}

struct AdaptiveWidthReader<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @ViewBuilder var content: (_ wide: Bool, _ width: CGFloat) -> Content

    var body: some View {
        GeometryReader { geo in
            content(AdaptiveLayout.isWide(sizeClass: sizeClass, width: geo.size.width), geo.size.width)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
    }
}
