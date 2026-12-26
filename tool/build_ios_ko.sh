#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $(uname -s) != Darwin ]]; then
  echo "iOS 빌드에는 macOS와 Xcode가 필요합니다." >&2
  exit 1
fi
xcodebuild -version
flutter --version
bash tool/prepare_font.sh
flutter pub get
flutter build ios --release --no-codesign \
  --dart-define="DANDANAPI_APPID=${DANDANAPI_APPID:-}" \
  --dart-define="DANDANAPI_KEY=${DANDANAPI_KEY:-}" \
  --dart-define="KAZUMI_APPID=${KAZUMI_APPID:-}" \
  --dart-define="KAZUMI_KEY=${KAZUMI_KEY:-}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Payload"
ditto build/ios/iphoneos/Runner.app "$stage/Payload/Runner.app"
assets="$stage/Payload/Runner.app/Frameworks/App.framework/flutter_assets"
test -s "$assets/assets/fonts/NotoSansCJKkr-Regular.otf"
grep -q 'NotoSansCJKkr' "$assets/FontManifest.json"
grep -q '사용하기 전에' "$assets/assets/statements/statements.txt"
out="$PWD/build/Kazumi_2.5.1_KO_unsigned.ipa"
(cd "$stage" && zip -qry result.ipa Payload && unzip -tq result.ipa)
mv "$stage/result.ipa" "$out"
shasum -a 256 "$out"
