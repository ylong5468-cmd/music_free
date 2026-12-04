$ErrorActionPreference = "Stop"

Write-Host "=== 声屿 SoundHarbor Android APK 一键打包脚本 ===" -ForegroundColor Cyan

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "错误: 未检测到 Flutter SDK。请先安装 Flutter 并添加到 PATH，或将项目推送到 GitHub 使用 Actions 云端打包。" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path "android\gradlew.bat")) {
    Write-Host "正在补全 Gradle Wrapper..." -ForegroundColor Yellow
    $tmp = Join-Path $env:TEMP ("sh_scaffold_" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    Push-Location $tmp
    flutter create --platforms=android --project-name scaffold_tmp .
    Pop-Location
    Copy-Item "$tmp\android\gradlew" "android\gradlew" -Force
    Copy-Item "$tmp\android\gradlew.bat" "android\gradlew.bat" -Force
    if (Test-Path "$tmp\android\gradle\wrapper\gradle-wrapper.jar") {
        Copy-Item "$tmp\android\gradle\wrapper\gradle-wrapper.jar" "android\gradle\wrapper\gradle-wrapper.jar" -Force
    }
    Remove-Item $tmp -Recurse -Force
}

Write-Host "1/4 拉取依赖 (flutter pub get)..." -ForegroundColor Green
flutter pub get

Write-Host "2/4 静态检查 (flutter analyze)..." -ForegroundColor Green
flutter analyze

Write-Host "3/4 运行单元测试 (flutter test)..." -ForegroundColor Green
flutter test

Write-Host "4/4 编译 Release APK (flutter build apk --release)..." -ForegroundColor Green
flutter build apk --release

$apk = "build\app\outputs\flutter-apk\app-release.apk"
if (Test-Path $apk) {
    Write-Host "`n打包成功! APK 路径: $((Resolve-Path $apk).Path)" -ForegroundColor Cyan
} else {
    Write-Host "未找到输出的 APK 文件。" -ForegroundColor Red
    exit 1
}
