# Above · 聚合版

当前版本：**1.0.4**（未签名 IPA 由 GitHub Actions 构建）。仓库：<https://github.com/Xg-ju/Above>

一个 App 聚合多个平台：**抖音、红果短剧、人人影视、哔哩哔哩、TikTok、TVBox、懂片帝、番茄小说、微信读书、喜马拉雅、小红书、快手、看剧AI、微博、豆瓣**。

架构是 **Go 核心 + UIKit 壳**：

- **Go 核心**（`Frameworks/MyDouyinCore.xcframework`，来自 MyDouyin 的 `cmd/ioscore`）在进程内起一个只监听 `127.0.0.1` 的 HTTP 服务。平台接口、Cookie、代理、HLS/DASH 转封装、图片防盗链全在核心里跑，UIKit 壳一个字节都不直接请求站点。
- **UIKit 壳**（`ios/AidenK`）只做三件事：调 `MyDouyinCoreStart` 拿 `apiBaseUrl` + `token`、请求 `/api/v1/modes/{mode}/feed|detail|play|search`、用 AVPlayer 播核心给出的播放地址和请求头。

## 界面

- **顶部导航**：默认显示「发现、搜索、片库、资源、我的」五项，最多固定 5 个；「我的 → 导航栏」可开自定义开关、勾选内容并拖动排序。六个页面仍然常驻，隐藏的「音乐」可从资源菜单进入。悬浮胶囊固定在顶部，当前项高亮；左侧按钮直接进入插件市场、已安装插件和订阅导入。
- **统一首页混合流**：顶部「全部」加各平台筛选。全部时按平台分区铺横滑卡片；选中某个平台后切换成该平台自己的真实频道。
- **详情页**：竖版海报背景、年份/地区/集数/评分、简介、选集横滑、相关推荐。
- **播放器**：AVPlayer + 核心返回的 headers，竖屏短视频 `resizeAspectFill`，横屏剧集 `resizeAspect`；手势切集、进度拖动、断点续播、每 12 秒回传观看进度。
- **搜索**：一次查询并发打当前所有支持搜索的平台，按平台分区展示结果。
- **订阅入口**：「资源 → 导入插件订阅」或顶部胶囊左侧菜单，可保存订阅索引地址；插件包安装仍走 `.zip` / `.mdp` / 市场。
- **外观与主题**：「我的 → 外观与主题」支持跟随系统、浅色、深色三种颜色模式；可切换深空、午夜蓝、暮色紫、暖棕、纯黑五种预设，也可以从相册选图，并调节暗度与模糊；新增系统字体选择器，换字体后界面会自动重建。背景会应用到六个主页面，播放器保持纯黑。
- **插件**：内核自带插件体系（manifest + TypeScript 钩子）。「我的 → 插件管理」可以从插件市场一键安装，也可以贴 `.zip` / `.mdp` / `.idjplugin` / bundle JSON 直链或从「文件」里导入；`.idjplugin` 会由 App 转成 Above bundle 再安装。装好后插件作为新平台出现在首页平台栏，并参与搜索；左滑卸载。懂片帝、微信读书随内核预装，小红书首次启动自动挂载官方种子；看剧AI 的 i短剧插件随 App 内置，首次启动自动转换安装。
- **我的**：外观与主题、平台登录态（扫码 / 导入 Cookie，按平台能力显示）、插件管理、清除封面缓存、内核状态。

## 内置平台与登录

| 平台 | 数据接入 | 登录 |
| --- | --- | --- |
| 抖音 | 核心 `douyin` | 导入 Cookie（可扫码时显示扫码） |
| 红果短剧 | 核心 `hongguo` | 免登录 / 可选扫码 |
| 人人影视 | 核心 `renren` | 扫码或导入 Cookie |
| 哔哩哔哩 | 核心 `bili` | 扫码 + 导入 Cookie |
| TikTok | 核心 `tiktok` | 导入 Cookie |
| TVBox | 核心 `tvbox` | 免登录（在片源里配置） |
| 懂片帝 | 内置插件 `dongpian` | 导入 Cookie |
| 番茄小说 | 核心 `fanqie` | 导入 Cookie |
| 微信读书 | 内置插件 `weread` | 扫码 + 导入 Cookie |
| 喜马拉雅 | 核心 `ximalaya` | 扫码 + 导入 Cookie |
| 小红书 | 官方种子 `xhs` | 扫码 + 导入 Cookie |
| 快手 | 官方网页壳 | 网页登录 |
| 看剧AI | 内置 i短剧插件转换 | 网页登录 + 导入 Cookie |
| 微博 | 官方网页壳 | 网页登录 |
| 豆瓣 | 官方网页壳 | 网页登录 |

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
- `.idjplugin` 与 Above 的插件契约不同。1.0.4 起 App 会把 idj 的 `{manifest, files}` 转成 Above bundle，并加一层 host 适配；看剧AI 已验证可用，其他 idj 插件按同一套钩子映射，复杂插件可能需要单独适配。
- 快手、微博、豆瓣当前使用官方移动网页与网页登录（Cookie 留在 WKWebView），不是核心原生接口；要变成原生 feed/detail 需要各站签名或抓包后再补。
- 本项目只做客户端聚合壳，内容版权归各平台所有，请自行确认使用场景。
