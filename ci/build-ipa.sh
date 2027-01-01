#!/bin/bash
set -euo pipefail
sudo xcode-select -s /Applications/Xcode_16.2.app || sudo xcode-select -s /Applications/Xcode.app
brew install xcodegen
xcodegen generate
set -o pipefail
xcodebuild -project WeatherGlass.xcodeproj -scheme WeatherGlass -configuration Release -sdk iphoneos -derivedDataPath build CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO build
mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/WeatherGlass.app Payload/
rm -f WeatherGlass-unsigned.ipa
zip -qr WeatherGlass-unsigned.ipa Payload
TAG="ipa-${GITHUB_RUN_NUMBER:-0}"
gh release create "$TAG" WeatherGlass-unsigned.ipa --title "WeatherGlass IPA $TAG" --notes "auto build" || true
