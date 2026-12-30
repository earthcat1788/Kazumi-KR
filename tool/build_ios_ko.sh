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
flutter test test/sync_preview_test.dart test/korean_release_test.dart test/korean_settings_test.dart
if [[ -n "${DANDANAPI_APPID:-}" && -n "${DANDANAPI_KEY:-}" ]]; then echo "DanDanPlay configured"; else echo "DanDanPlay missing credentials"; fi
python3 tool/gamer_index.py
dart tool/check_gamer.dart
dart tool/check_cache.dart
dart tool/check_korean_metadata.dart
dart tool/check_titles.dart
dart tool/check_subtitle_store.dart
dart tool/check_subdl.dart
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
dart analyze --no-fatal-warnings lib/korean 2>&1 | grep 'error -' || true
if ! flutter build ios --verbose --release --no-codesign \
  --dart-define="DANDANAPI_APPID=${DANDANAPI_APPID:-}" \
  --dart-define="DANDANAPI_KEY=${DANDANAPI_KEY:-}" \
  --dart-define="KAZUMI_APPID=${KAZUMI_APPID:-}" \
  --dart-define="KAZUMI_KEY=${KAZUMI_KEY:-}" > "$stage/build.log" 2>&1; then
  grep -Ei 'error:|fatal error|BUILD FAILED|No space left|Command .*failed' "$stage/build.log" | grep -viE 'dart.defines|APPID|_KEY|base64' | cut -c1-380 | tail -45 || true
  exit 1
fi
mkdir "$stage/Payload"
ditto build/ios/iphoneos/Runner.app "$stage/Payload/Runner.app"
assets="$stage/Payload/Runner.app/Frameworks/App.framework/flutter_assets"
test -s "$assets/assets/fonts/NotoSansCJKkr-Regular.otf"
test -s "$assets/assets/statements/ko_titles.json"
test -s "$assets/assets/statements/ko_index.json"
grep -q 'NotoSansCJKkr' "$assets/FontManifest.json"
grep -q '사용하기 전에' "$assets/assets/statements/statements.txt"
out="$PWD/build/Kazumi_2.5.2_KO_unsigned.ipa"
(cd "$stage" && zip -qry result.ipa Payload && unzip -tq result.ipa)
mv "$stage/result.ipa" "$out"
shasum -a 256 "$out"
