#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
font=assets/fonts/NotoSansCJKkr-Regular.otf
mkdir -p assets/fonts
temp=$(mktemp "$font.XXXXXXXX")
trap 'rm -f "$temp"' EXIT
cat tool/font/Noto.part.?? > "$temp"
echo "9de3c3586bcfda9f6d56c3df4348d3074ce65be72e8bfeeb324c370a2573ab06  $temp" | shasum -a 256 -c -
mv "$temp" "$font"
