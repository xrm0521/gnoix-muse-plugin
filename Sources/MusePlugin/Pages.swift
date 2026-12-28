import SwiftUI

// MARK: - 聊天页

struct ChatPage: View {
    @ObservedObject var store: ChatWebStore

    var body: some View {
        ZStack(alignment: .top) {
            ChatWebView(store: store)

            if store.isLoading && store.progress < 1 {
                GeometryReader { geo in
                    Rectangle()
                        .fill(MuseTheme.accent)
                        .frame(width: geo.size.width * store.progress, height: 2.5)
                }
                .frame(height: 2.5)
                .animation(.easeOut(duration: 0.2), value: store.progress)
            }

            if store.loadFailed {
                VStack(spacing: 14) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 40, weight: .light))
                        .foregroundStyle(MuseTheme.subInk)
                    Text("没加载出来")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(MuseTheme.ink)
                    Text("检查一下网络，再试一次")
                        .font(.system(size: 14))
                        .foregroundStyle(MuseTheme.subInk)
                    Button {
                        store.reload()
                    } label: {
                        Text("重新加载")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 12)
                            .background(MuseTheme.accent)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(28)
                .museCard()
                .padding(.horizontal, 32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(MuseTheme.background)
            }
        }
    }
}

// MARK: - 快捷提问页

struct QuickPage: View {
    let onPick: (String) -> Void
    @State private var custom = ""

    private let prompts: [(icon: String, text: String)] = [
        ("chart.bar.fill", "我还剩多少算力？"),
        ("antenna.radiowaves.left.and.right", "微信桥现在状态怎么样？"),
        ("puzzlepiece.fill", "推荐个好玩的 Gnoix 第三方插件"),
        ("newspaper.fill", "今天有什么新鲜事？"),
        ("wand.and.stars", "给我个好玩的折腾想法"),
        ("text.bubble.fill", "陪我唠会儿")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("快捷提问")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(MuseTheme.ink)
                    Text("点一个，自动填到聊天输入框")
                        .font(.system(size: 14))
                        .foregroundStyle(MuseTheme.subInk)
                }
                .padding(.top, 18)

                VStack(spacing: 0) {
                    ForEach(Array(prompts.enumerated()), id: \.offset) { index, item in
                        Button {
                            onPick(item.text)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(MuseTheme.accent)
                                    .frame(width: 26)
                                Text(item.text)
                                    .font(.system(size: 16))
                                    .foregroundStyle(MuseTheme.ink)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(MuseTheme.subInk.opacity(0.6))
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 16)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if index < prompts.count - 1 {
                            Divider().padding(.leading, 58)
                        }
                    }
                }
                .museCard()

                HStack(spacing: 10) {
                    TextField("自己写一句…", text: $custom)
                        .font(.system(size: 16))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .background(MuseTheme.card)
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
                        .submitLabel(.send)
                        .onSubmit { sendCustom() }
                    Button {
                        sendCustom()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(custom.trimmingCharacters(in: .whitespaces).isEmpty
                                        ? MuseTheme.subInk.opacity(0.4) : MuseTheme.accent)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 110)   // 避开悬浮按钮和宿主底部栏
        }
    }

    private func sendCustom() {
        let text = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        custom = ""
        onPick(text)
    }
}

// MARK: - 设置页

struct SettingsPage: View {
    @ObservedObject var store: ChatWebStore
    let onToast: (String) -> Void
    @State private var confirmClear = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("设置")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(MuseTheme.ink)
                    Text("登录的是 muse.ai，账号就是你自己的 Muse 账号")
                        .font(.system(size: 14))
                        .foregroundStyle(MuseTheme.subInk)
                }
                .padding(.top, 18)

                VStack(spacing: 0) {
                    row(icon: "arrow.clockwise", title: "刷新聊天页") {
                        store.reload()
                        onToast("正在刷新")
                    }
                    Divider().padding(.leading, 58)
                    row(icon: "house.fill", title: "回到 Muse 首页") {
                        store.loadHome()
                        onToast("正在打开首页")
                    }
                    Divider().padding(.leading, 58)
                    row(icon: "trash.fill", title: "清除登录缓存", destructive: true) {
                        confirmClear = true
                    }
                }
                .museCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("关于")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(MuseTheme.ink)
                    Text("Muse 插件 v0.1.0\n在 Gnoix 里打开就能跟 Muse 聊天，本质是 muse.ai 的 WebView 壳，登录状态保存在本机。清除登录缓存后需要重新登录。")
                        .font(.system(size: 14))
                        .foregroundStyle(MuseTheme.subInk)
                        .lineSpacing(4)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .museCard()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 110)
        }
        .alert("清除登录缓存？", isPresented: $confirmClear) {
            Button("取消", role: .cancel) {}
            Button("清除", role: .destructive) {
                store.clearLoginData { onToast("已清除，请重新登录") }
            }
        } message: {
            Text("会退出 muse.ai 登录，下次打开要重新登录。")
        }
    }

    private func row(icon: String, title: String, destructive: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(destructive ? Color.red : MuseTheme.accent)
                    .frame(width: 26)
                Text(title)
                    .font(.system(size: 16))
                    .foregroundStyle(destructive ? Color.red : MuseTheme.ink)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(MuseTheme.subInk.opacity(0.6))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
