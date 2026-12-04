# 声屿 SoundHarbor（纯手机端零服务器多音源音乐播放器）

**声屿（SoundHarbor）** 是一款完全运行在 **Android 手机本地** 的开源多音源音乐播放器，**不需要自建或部署任何后端服务器**。App 直接从手机端并发请求合法的公开免费曲库 API、在线流式播放，并将音频缓存到手机本地实现离线听歌。

---

## 核心特性

1. **零服务器纯端侧架构**
   - 所有搜索、解析、下载与曲库管理全部在手机内完成。
   - 本地 SQLite（`sqflite`）管理已下载歌曲、我喜欢的音乐、自建歌单与搜索历史。
2. **多音源插件化并发搜索（默认免 Key 开箱即用）**
   - **Internet Archive**：海量公有领域古典乐、现场录音、环境白噪音，支持自动解析合集内全部音轨并批量免费下载（`MP3 / M4A / OGG / FLAC`）。
   - **Audius**：开放独立音乐平台，支持直听以及下载创作者开放下载权限的作品。
   - **Openverse**：聚合 Freesound、Wikimedia Commons 等 CC 协议音频，全量免费下载。
   - **Jamendo（可选）**：在 App「音源」设置页填入自己免费申请的 Client ID 即可直连启用。
3. **离线优先播放器 & 后台控制**
   - 基于 `just_audio` + `just_audio_background`，支持锁屏封面、通知栏切歌、耳机线控、倍速播放（`0.75x - 1.5x`）、随机与循环模式。
   - 播放歌曲时自动检测本地已下载文件，命中则直接离线播放、零流量消耗。

---

## 如何打包安装到你的 Android 手机

> 当前项目已包含完整的 Android 原生工程配置、应用图标及自动构建脚本。你可以通过以下任意一种方式生成 APK 安装包：

### 方式一：GitHub Actions 云端免费自动打包（推荐，本地无需装任何 SDK）
1. 在 GitHub 创建一个新仓库，将 `sound_harbor` 目录下的所有文件推送到 `main` 分支。
2. 打开仓库顶部的 **Actions** 标签页，运行 **Build Android APK** 工作流。
3. 构建完成后，在页面底部的 **Artifacts** 下载 `sound-harbor-apks` 压缩包，解压得到 `app-arm64-v8a-release.apk`（现代安卓手机首选）或 `app-release.apk`（通用版），传到手机直接安装即可。

### 方式二：在电脑上本地打包
如果你电脑上已安装 Flutter SDK、Java 17 与 Android SDK：
```powershell
cd C:\Users\Administrator\.gemini\antigravity\scratch\sound_harbor
.\build_apk.ps1
```
编译产物位于：`build\app\outputs\flutter-apk\app-release.apk`。

---

## 如何扩展新的合法音源

只需在 `lib/sources/` 新建一个实现 `MusicSource` 抽象类的文件，并在 `lib/sources/source_registry.dart` 中注册即可，例如挂载你自己的 WebDAV / Navidrome / Subsonic 私人曲库。
