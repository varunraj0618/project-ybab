import SwiftUI

struct ScreenBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(YBABTheme.night.ignoresSafeArea())
    }
}

extension View {
    func ybabScreen() -> some View { modifier(ScreenBackground()) }
}
