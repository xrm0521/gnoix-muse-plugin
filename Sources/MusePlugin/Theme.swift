import SwiftUI

/// Muse 主题：干净克制，不花哨。暖白底 + 墨色字 + 一点陶土色点缀。
enum MuseTheme {
    static let accent = Color(red: 0.76, green: 0.37, blue: 0.24)       // 陶土色
    static let accentSoft = Color(red: 0.97, green: 0.92, blue: 0.89)   // 选中高亮底
    static let background = Color(red: 0.98, green: 0.97, blue: 0.96)   // 暖白
    static let card = Color.white
    static let ink = Color(red: 0.13, green: 0.12, blue: 0.11)
    static let subInk = Color(red: 0.48, green: 0.46, blue: 0.44)
    static let line = Color.black.opacity(0.06)
    static let cardRadius: CGFloat = 20
}

extension View {
    func museCard() -> some View {
        self
            .background(MuseTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: MuseTheme.cardRadius, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 14, x: 0, y: 5)
    }
}
