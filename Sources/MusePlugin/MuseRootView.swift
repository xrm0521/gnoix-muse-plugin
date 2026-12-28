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
    // 不用 @StateObject 订阅 store：WebView 加载进度频繁更新会让整页重绘、点击不跟手。
    // 进度只在 ChatPage 内部观察。
    private let store = ChatWebStore.shared

    init(initialPage: MusePage = .chat) { _page = State(initialValue: initialPage) }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            MuseTheme.background.ignoresSafeArea()

            // 聊天页常驻、占满插件区域；宿主底部栏在插件区域之外，
            // 安全区已避开，不再额外留空白带，网页输入框贴近底部。
            ChatPage(store: store)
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
            }

            if menuOpen {
                Color.black.opacity(0.04)
                    .ignoresSafeArea()
                    .onTapGesture { closeMenu() }
                    .transition(.opacity)
            }

            VStack(alignment: .trailing, spacing: 10) {
                if menuOpen { menuCard }
                floatingButton
            }
            // 小按钮贴右下角；只压住网页底部图标行最右端，不挡输入框和发送键
            .padding(.trailing, 12)
            .padding(.bottom, 12)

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
                        .padding(.bottom, 68)
                }
                .frame(maxWidth: .infinity)
                .transition(.opacity)
                .allowsHitTesting(false)
            }
        }
        .animation(.easeOut(duration: 0.16), value: menuOpen)
        .animation(.easeOut(duration: 0.18), value: toast)
    }

    private var menuCard: some View {
        VStack(spacing: 4) {
            ForEach(MusePage.allCases) { item in
                Button {
                    page = item
                    closeMenu()
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: item.icon)
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 22)
                        Text(item.title)
                            .font(.system(size: 15, weight: .medium))
                        Spacer()
                    }
                    .foregroundStyle(page == item ? MuseTheme.accent : MuseTheme.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(page == item ? MuseTheme.accentSoft : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .frame(width: 168)
        .background(Color.white.opacity(0.97))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .stroke(Color.black.opacity(0.06), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 4)
        .transition(.scale(scale: 0.96, anchor: .bottomTrailing).combined(with: .opacity))
    }

    private var floatingButton: some View {
        Button {
            menuOpen.toggle()
        } label: {
            Image(systemName: menuOpen ? "xmark" : "ellipsis")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(MuseTheme.ink.opacity(0.75))
                .frame(width: 44, height: 44)
                .background(Color.white.opacity(0.94))
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.black.opacity(0.07), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.12), radius: 6, x: 0, y: 2)
                .contentShape(Circle())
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
