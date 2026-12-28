# Muse · Gnoix 插件

打开就能在 Gnoix 里跟 Muse 聊天，不用切 App。

## 这是什么

本质是一个 **WebView 壳**：插件里嵌了一个 WKWebView，加载
[https://muse.ai](https://muse.ai)。你在里面登录**自己的 Muse
账号**，聊天、历史记录、额度都和官方 App / 网页版同一套。插件本身不存
账号密码，登录状态（cookie）由系统持久保存，关掉 Gnoix 再开不用重新登录。

导航和文析插件一致：宿主底部 Tab 栏保留，插件不用底部 Tab，改用右下角
悬浮按钮，点开向上展开菜单（聊天 / 快捷提问 / 设置），不和宿主底部重叠。

- **聊天**：muse.ai 全屏，顶部加载进度条，左右滑前进/后退，
  加载失败有重试按钮。切到别的页再回来不重载，对话位置不丢。
- **快捷提问**：常用问题点一下自动填进聊天输入框（JS 注入，
  填不进去自动复制到剪贴板，粘贴发送）；也能自己写一句。
- **设置**：刷新、回 Muse 首页、清除登录缓存（退出登录）。

## 怎么构建（只有 Linux，必须靠 GitHub Actions 的 macOS runner）

1. 把本目录推到你自己的 GitHub 仓库（公开私有都行）。
2. 打开仓库 Actions 页 → **Build Muse plugin** → **Run workflow**
   （推到 main 也会自动触发）。
3. 跑完在 Artifacts 下载 `muse.gnoixplugin.zip`，解压得到
   `muse.gnoixplugin`。
4. 在 Gnoix 里：设置 → 插件管理 → 从文件导入插件，选
   `muse.gnoixplugin`（不要在「文件」App 里先解压它本身）。
5. 确认插件开关开启，彻底划掉 Gnoix 后台重新打开，底部 Tab 里
   出现「Muse」，点开登录即可聊天。

本地有 Mac 的话：先 `git clone https://github.com/oilycn/Gnoix.git`
到本目录下，`brew install xcodegen && xcodegen generate`，再用 Xcode
构建 MusePlugin scheme，把产物 framework 和 manifest.json 打包成
`muse.gnoixplugin/` 目录再 zip。

> 注意：本脚手架尚未在 Actions 上实际跑过，第一次构建可能要修
> PluginKit 契约细节（宿主更新后 apiVersion/符号变化时尤其如此）。
> muse.ai 网页改版后，快捷提问的输入框注入可能失效，届时会自动
> 退到剪贴板方案，不影响正常聊天。

## 说明

非官方插件，与 Muse / Meta 无关；只是把 muse.ai 装进 Gnoix 的壳。
请只登录你自己的账号。

<!-- rebuild trigger 2026-12-28: previous run cancelled in queue -->

<!-- UI fix build retrigger -->

<!-- retrigger 2 -->
