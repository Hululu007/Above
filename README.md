# AidenK · 聚合版

一个 App 看三个平台：**抖音 · 红果短剧 · 人人影视**。

架构是 **Go 核心 + UIKit 壳**：

- **Go 核心**（`Frameworks/MyDouyinCore.xcframework`，来自 MyDouyin 的 `cmd/ioscore`）在进程内起一个只监听 `127.0.0.1` 的 HTTP 服务。平台接口、Cookie、代理、HLS/DASH 转封装、图片防盗链全在核心里跑，UIKit 壳一个字节都不直接请求站点。
- **UIKit 壳**（`ios/AidenK`）只做三件事：调 `MyDouyinCoreStart` 拿 `apiBaseUrl` + `token`、请求 `/api/v1/modes/{mode}/feed|detail|play|search`、用 AVPlayer 播核心给出的播放地址和请求头。

## 界面

- **统一首页混合流**：顶部「全部 / 抖音 / 红果 / 人人」平台筛选。全部时按平台分区铺横滑卡片，再给一条三平台交叉混排的「为你推荐」；选中某个平台后切换成该平台自己的真实频道（抖音推荐/精选，红果刷剧/推荐/真人剧/漫剧/榜单，人人精选/片库/榜单）。
- **详情页**：竖版海报背景、年份/地区/集数/评分、简介、选集横滑、相关推荐。
- **播放器**：AVPlayer + 核心返回的 headers，竖屏短视频 `resizeAspectFill`，横屏剧集 `resizeAspect`；手势切集、进度拖动、断点续播、每 12 秒回传观看进度。
- **搜索**：一次查询并发打三个平台，按平台分区展示结果。
- **我的**：平台登录态（抖音扫码 / 导入 Cookie，红果与人免登录）、清除封面缓存、内核状态。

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
- 本项目只做客户端聚合壳，内容版权归各平台所有，请自行确认使用场景。
