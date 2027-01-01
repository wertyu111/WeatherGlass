#!/bin/bash
set -u
LOG="$RUNNER_TEMP/build.log"
exec > >(tee -a "$LOG") 2>&1

dump_log() {
  rc=$1
  tail -c 30000 "$LOG" > "$RUNNER_TEMP/body.txt"
  echo "=== BUILD FAILED rc=$rc ==="
  if [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_REPOSITORY:-}" ]; then
    gh issue create --repo "$GITHUB_REPOSITORY" --title "CI build log run ${GITHUB_RUN_NUMBER} rc=${rc}" --body-file "$RUNNER_TEMP/body.txt" || true
  fi
  exit "$rc"
}

sudo xcode-select -s /Applications/Xcode_16.2.app || sudo xcode-select -s /Applications/Xcode.app || dump_log 1
brew install xcodegen || dump_log 2
xcodegen generate || dump_log 3
xcodebuild -project WeatherGlass.xcodeproj -scheme WeatherGlass -configuration Release -sdk iphoneos -derivedDataPath build CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO build || dump_log 4

mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/WeatherGlass.app Payload/ || dump_log 5
rm -f WeatherGlass-unsigned.ipa
zip -qr WeatherGlass-unsigned.ipa Payload || dump_log 6

TAG="ipa-${GITHUB_RUN_NUMBER}"
gh release create "$TAG" WeatherGlass-unsigned.ipa --title "琉璃天气 IPA $TAG" --notes "自动打包" || gh release upload "$TAG" WeatherGlass-unsigned.ipa --clobber || dump_log 7
echo "=== DONE ==="
