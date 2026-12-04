# 声屿 SoundHarbor（纯手机端零服务器多音源音乐播放器）

**声屿（SoundHarbor）** 是一款 Android 多音源音乐播放器。内置音源由手机直连，可在线播放，也可按音源授权下载。可选的酷狗音源使用你配置的兼容 API。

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
   - **酷狗音乐（可选）**：配置兼容 KuGouMusicApi 的服务地址后，可搜索和在线播放。
3. **离线优先播放器 & 后台控制**
   - 基于 `just_audio` + `just_audio_background`，支持锁屏封面、通知栏切歌、耳机线控、倍速播放（`0.75x - 1.5x`）、随机与循环模式。
   - 播放歌曲时自动检测本地已下载文件，命中则直接离线播放、零流量消耗。

---

## 配置酷狗音源

1. 准备一个手机可访问、已经具备曲库访问授权的 [KuGouMusicApi 兼容服务](https://github.com/MakcRe/KuGouMusicApi)。服务需要能响应 `/search` 与 `/song/url`，上游所需的登录和设备认证由服务端处理。
2. 在 App 打开「音源」→「酷狗音乐」→「设置」，填入服务地址。服务运行在同一局域网的电脑上时，使用电脑的局域网 IP，例如 `http://192.168.1.10:3000`。
3. 在搜索页选择「酷狗音乐」，搜索并点选歌曲。App 会在每次播放前查询标准音质的播放地址。该音源仅支持在线播放，能否播放取决于服务的授权和返回的音频。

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
