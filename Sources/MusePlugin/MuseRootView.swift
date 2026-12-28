import SwiftUI
import UIKit

enum MusePage: String, CaseIterable, Identifiable {
    case chat, quick, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .chat: return "聊天"
        case .quick: return "快捷提问"
        case .settings: return "设置"
        }
    }
    var icon: String {
        switch self {
        case .chat: return "bubble.left.and.bubble.right.fill"
        case .quick: return "bolt.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

/// 根视图：刻意不做底部 Tab 栏（宿主 Gnoix 底部已有 Tab 栏，避免重叠）。
/// 导航 = 右下角悬浮按钮，点开向上展开圆角菜单（与文析插件一致的数值）。
/// 聊天页 WebView 常驻底层，切页只是盖住它，不重载、不丢登录和对话位置。
struct MuseRootView: View {
    @State private var page: MusePage
    @State private var menuOpen = false
    @State private var toast: String?
    @StateObject private var store = ChatWebStore.shared

    init(initialPage: MusePage = .chat) { _page = State(initialValue: initialPage) }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            MuseTheme.background.ignoresSafeArea()

            // 聊天页常驻；底部留 92pt 给悬浮按钮，网页输入框和发送键不被挡
            ChatPage(store: store)
                .padding(.bottom, 92)
                .opacity(page == .chat ? 1 : 0)
                .allowsHitTesting(page == .chat)

            if page != .chat {
                Group {
                    switch page {
                    case .quick:
                        QuickPage { prompt in sendPrompt(prompt) }
                    case .settings:
                        SettingsPage(store: store) { message in showToast(message) }
                    case .chat:
                        EmptyView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(MuseTheme.background)
                .transition(.opacity)
            }

            if menuOpen {
                Color.black.opacity(0.08)
                    .ignoresSafeArea()
                    .onTapGesture { closeMenu() }
                    .transition(.opacity)
            }

            VStack(alignment: .trailing, spacing: 14) {
                if menuOpen { menuCard }
                floatingButton
            }
            // 悬浮按钮抬离底部，给宿主 Tab 栏留净空，永不重叠
            .padding(.trailing, 18)
            .padding(.bottom, 26)

            if let toast {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(MuseTheme.ink.opacity(0.88))
                        .clipShape(Capsule())
                        .padding(.bottom, 104)
                }
                .frame(maxWidth: .infinity)
                .transition(.opacity)
                .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: menuOpen)
        .animation(.easeInOut(duration: 0.22), value: page)
        .animation(.easeInOut(duration: 0.25), value: toast)
    }

    private var menuCard: some View {
        VStack(spacing: 4) {
            ForEach(MusePage.allCases) { item in
                Button {
                    page = item
                    closeMenu()
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: item.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .frame(width: 26)
                        Text(item.title)
                            .font(.system(size: 17, weight: .semibold))
                        Spacer()
                    }
                    .foregroundStyle(page == item ? MuseTheme.accent : MuseTheme.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(page == item ? MuseTheme.accentSoft : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .frame(width: 196)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.72))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 24, x: 0, y: 10)
        .transition(.scale(scale: 0.82, anchor: .bottomTrailing).combined(with: .opacity))
    }

    private var floatingButton: some View {
        Button {
            menuOpen.toggle()
        } label: {
            Image(systemName: menuOpen ? "xmark" : page.icon)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(MuseTheme.accent)
                .frame(width: 62, height: 62)
                .background(.ultraThinMaterial)
                .background(Color.white.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.14), radius: 18, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Muse 导航菜单")
    }

    private func closeMenu() { menuOpen = false }

    /// 快捷提问：先切回聊天页，试着把问题填进网页输入框；
    /// 填不进去就复制到剪贴板，提示用户粘贴发送。
    private func sendPrompt(_ prompt: String) {
        page = .chat
        // 等页面切回来再注入，避免输入框还没布局好
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            store.injectPrompt(prompt) { ok in
                if ok {
                    showToast("已填好，点发送就行")
                } else {
                    UIPasteboard.general.string = prompt
                    showToast("已复制，长按输入框粘贴发送")
                }
            }
        }
    }

    private func showToast(_ message: String) {
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if toast == message { toast = nil }
        }
    }
}
