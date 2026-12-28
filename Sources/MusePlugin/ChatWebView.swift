import SwiftUI
import WebKit
import UIKit

/// 聊天页的 WKWebView 持有者：单例常驻，切页不销毁、不重载，登录状态和对话位置都保留。
/// cookie 用 WKWebsiteDataStore.default() 持久化，关掉 Gnoix 再开不用重新登录。
@MainActor
final class ChatWebStore: NSObject, ObservableObject, WKNavigationDelegate {
    static let shared = ChatWebStore()

    static let homeURL = URL(string: "https://muse.ai")!

    let webView: WKWebView
    @Published var progress: Double = 0
    @Published var isLoading = false
    @Published var loadFailed = false

    private var progressObservation: NSKeyValueObservation?

    private override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()          // 持久化 cookie / 登录状态
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = true   // 左右滑前进/后退
        // Safari 移动端 UA，避免 muse.ai 把 WebView 当成不支持的浏览器
        webView.customUserAgent =
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) " +
            "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
            let value = view.estimatedProgress
            Task { @MainActor in
                guard let self else { return }
                // 节流：变化太小不发布，避免频繁重绘拖慢点击响应
                if value >= 1 || abs(value - self.progress) > 0.03 {
                    self.progress = value
                }
            }
        }

        loadHome()
    }

    func loadHome() {
        loadFailed = false
        webView.load(URLRequest(url: Self.homeURL))
    }

    func reload() {
        loadFailed = false
        if webView.url == nil {
            loadHome()
        } else {
            webView.reload()
        }
    }

    /// 清除登录缓存（cookie + 本地存储），清完回首页重新登录。
    func clearLoginData(completion: @escaping () -> Void) {
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        WKWebsiteDataStore.default().removeData(
            ofTypes: types,
            modifiedSince: .distantPast
        ) { [weak self] in
            Task { @MainActor in
                self?.loadHome()
                completion()
            }
        }
    }

    /// 把一句话填进网页的聊天输入框。成功返回 true；找不到输入框返回 false，
    /// 调用方走剪贴板兜底。兼容 textarea 和 contenteditable 两种输入框，
    /// 并派发 input 事件让前端框架感知到变化。
    func injectPrompt(_ text: String, completion: @escaping (Bool) -> Void) {
        let escaped = text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\n", with: "\\n")
        let js = """
        (function() {
          var el = document.querySelector('textarea')
                || document.querySelector('[contenteditable="true"]');
          if (!el) return false;
          el.focus();
          if (el.tagName === 'TEXTAREA' || el.tagName === 'INPUT') {
            var setter = Object.getOwnPropertyDescriptor(
              window.HTMLTextAreaElement.prototype, 'value').set;
            setter.call(el, '\(escaped)');
          } else {
            document.execCommand('selectAll', false, null);
            document.execCommand('insertText', false, '\(escaped)');
          }
          el.dispatchEvent(new Event('input', { bubbles: true }));
          return true;
        })()
        """
        webView.evaluateJavaScript(js) { result, _ in
            completion((result as? Bool) == true)
        }
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        loadFailed = false
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        progress = 1
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        if (error as NSError).code != NSURLErrorCancelled { loadFailed = true }
    }

    func webView(_ webView: WKWebView,
                 didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
        isLoading = false
        if (error as NSError).code != NSURLErrorCancelled { loadFailed = true }
    }

    /// target=_blank 的链接在当前 WebView 里打开，不新开窗口（插件里没有窗口管理）。
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}

struct ChatWebView: UIViewRepresentable {
    let store: ChatWebStore

    func makeUIView(context: Context) -> WKWebView { store.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
