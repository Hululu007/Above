# Above · 聚合版

当前版本：**1.0.2**（未签名 IPA 由 GitHub Actions 构建）。仓库：<https://github.com/Xg-ju/Above>

一个 App 看三个平台：**抖音 · 红果短剧 · 人人影视**。

架构是 **Go 核心 + UIKit 壳**：

- **Go 核心**（`Frameworks/MyDouyinCore.xcframework`，来自 MyDouyin 的 `cmd/ioscore`）在进程内起一个只监听 `127.0.0.1` 的 HTTP 服务。平台接口、Cookie、代理、HLS/DASH 转封装、图片防盗链全在核心里跑，UIKit 壳一个字节都不直接请求站点。
- **UIKit 壳**（`ios/AidenK`）只做三件事：调 `MyDouyinCoreStart` 拿 `apiBaseUrl` + `token`、请求 `/api/v1/modes/{mode}/feed|detail|play|search`、用 AVPlayer 播核心给出的播放地址和请求头。

## 界面

- **六项顶部导航**：发现、搜索、片库、资源、音乐、我的。悬浮胶囊固定在顶部，当前项高亮；左侧按钮直接进入插件市场、已安装插件和订阅导入。
- **统一首页混合流**：顶部「全部 / 抖音 / 红果 / 人人」平台筛选。全部时按平台分区铺横滑卡片，再给一条三平台交叉混排的「为你推荐」；选中某个平台后切换成该平台自己的真实频道（抖音推荐/精选，红果刷剧/推荐/真人剧/漫剧/榜单，人人精选/片库/榜单）。
- **详情页**：竖版海报背景、年份/地区/集数/评分、简介、选集横滑、相关推荐。
- **播放器**：AVPlayer + 核心返回的 headers，竖屏短视频 `resizeAspectFill`，横屏剧集 `resizeAspect`；手势切集、进度拖动、断点续播、每 12 秒回传观看进度。
- **搜索**：一次查询并发打三个平台，按平台分区展示结果。
- **订阅入口**：「资源 → 导入插件订阅」或顶部胶囊左侧菜单，可保存订阅索引地址；插件包安装仍走 `.zip` / `.mdp` / 市场。
- **外观与主题**：「我的 → 外观与主题」可切换深空、午夜蓝、暮色紫、暖棕、纯黑五种预设，也可以从相册选图，并调节暗度与模糊；背景会应用到六个主页面，播放器保持纯黑。
- **插件**：内核自带插件体系（manifest + TypeScript 钩子）。「我的 → 插件管理」可以从插件市场一键安装，也可以贴 `.zip` / `.mdp` / bundle JSON 直链或从「文件」里导入；装好后插件作为新平台出现在首页平台栏，并参与搜索；左滑卸载。内置插件（懂片帝、微信读书）只展示、不卸载，也不占平台栏。
- **我的**：外观与主题、平台登录态（抖音扫码 / 导入 Cookie，红果与人免登录）、插件管理、清除封面缓存、内核状态。

## SideStore 源

在 SideStore → Sources → + 添加：

```
https://raw.githubusercontent.com/Xg-ju/Above/sidestore/source.json
```

源 JSON 在 `sidestore` 分支维护；每次发布新 Release 后，把新版本插到 `apps[0].versions` 最前面即可让 SideStore 检查到更新。

## 构建

没有 Mac 也能出包：推到 GitHub 后 Actions 自动在 `macos-26` 上构建未签名 IPA，并发布成 Release。

本地（有 Xcode 时）：

```bash
cd ios
xcodegen generate
xcodebuild -project AidenK.xcodeproj -scheme AidenK -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO build
```

CI 打包脚本：`scripts/ci-build-ipa.sh`。

## 说明

- 抖音未登录时推荐流往往为空，登录入口在「我的 → 抖音」；红果、人人免登录。
- 插件规范跟 i短剧（idj）的 JS 插件不同：Above 用的是 MyDouyin 核心的 manifest + TypeScript 钩子，不能直接导入 idj 插件文件。
- 本项目只做客户端聚合壳，内容版权归各平台所有，请自行确认使用场景。
