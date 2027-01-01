# 琉璃天气 (WeatherGlass)

SwiftUI 天气 App：液态玻璃质感卡片、玻璃流光背景、实时天气、7 天预报，以及可选的 AI 天气建议。

## 数据来源
- 天气与地理编码：Open-Meteo（免费、无需 API Key）
- 定位：CoreLocation（首次打开会请求定位权限）

## AI 接入
在 App 右上角的设置里填写：
- Base URL（默认 https://api.deepseek.com/v1）
- Model（默认 deepseek-chat）
- API Key

Key 存在 iOS 钥匙串里，不写进代码。任何兼容 OpenAI `/chat/completions` 的服务都能用。

## 在 GitHub 上自动打包 IPA
把项目推到 GitHub 仓库根目录，Actions 会自动运行 `.github/workflows/build-ipa.yml`，产出未签名 ipa。

## 本地构建
需要 macOS + Xcode 16，安装 `brew install xcodegen`，然后：

```bash
xcodegen generate
open WeatherGlass.xcodeproj
```

说明：未签名 ipa 不能直接装到手机上，需要自己的签名证书（或越狱/自签工具）。
