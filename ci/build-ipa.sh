#!/bin/bash
set -u
LOG="$RUNNER_TEMP/build.log"
: > "$LOG"
exec > >(tee -a "$LOG") 2>&1

publish_log() {
  if [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_REPOSITORY:-}" ]; then
    B64=$(tail -c 60000 "$LOG" | base64 | tr -d '\n')
    SHA=$(curl -sS -H "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/$GITHUB_REPOSITORY/contents/ci/last-build.log" | python3 -c 'import sys,json
try:
    print(json.load(sys.stdin).get("sha",""))
except Exception:
    print("")')
    if [ -n "$SHA" ]; then
      curl -sS -X PUT -H "Authorization: Bearer $GH_TOKEN" -H "Content-Type: application/json" -d "{\"message\":\"ci: last build log\",\"content\":\"$B64\",\"sha\":\"$SHA\",\"branch\":\"main\"}" "https://api.github.com/repos/$GITHUB_REPOSITORY/contents/ci/last-build.log" > /dev/null
    else
      curl -sS -X PUT -H "Authorization: Bearer $GH_TOKEN" -H "Content-Type: application/json" -d "{\"message\":\"ci: last build log\",\"content\":\"$B64\",\"branch\":\"main\"}" "https://api.github.com/repos/$GITHUB_REPOSITORY/contents/ci/last-build.log" > /dev/null
    fi
  fi
}

fail() {
  rc=$1
  echo "=== FAILED rc=$rc ==="
  publish_log
  exit "$rc"
}

sudo xcode-select -s /Applications/Xcode_16.2.app || sudo xcode-select -s /Applications/Xcode.app || fail 1
brew install xcodegen || fail 2
xcodegen generate || fail 3
xcodebuild -project WeatherGlass.xcodeproj -scheme WeatherGlass -configuration Release -sdk iphoneos -derivedDataPath build CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO build || fail 4

mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/WeatherGlass.app Payload/ || fail 5
rm -f WeatherGlass-unsigned.ipa
zip -qr WeatherGlass-unsigned.ipa Payload || fail 6

TAG="ipa-${GITHUB_RUN_NUMBER}"
gh release create "$TAG" WeatherGlass-unsigned.ipa --title "琉璃天气 IPA $TAG" --notes "自动打包" || gh release upload "$TAG" WeatherGlass-unsigned.ipa --clobber || fail 7
echo "=== DONE ==="
