#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.local/blood:$PATH"

dest="${1:-$PWD/build}"
mkdir -p "$dest"
stage="$(mktemp -d "$dest/.voco.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
app="$stage/Voco.app"
mkdir -p "$app/Contents/"{MacOS,Resources,Resources/assets,Resources/SenseVoice,Resources/TinyASR} "$stage/Voco.iconset"

cp Info.plist "$app/Contents/"

# Generate Voco.icns from default metallic V icon
for sz in 16 32 128 256 512; do
  sips -z "$sz" "$sz" assets/voco-icon-default.png --out "$stage/Voco.iconset/icon_${sz}x${sz}.png" >/dev/null
  sips -z $((sz * 2)) $((sz * 2)) assets/voco-icon-default.png --out "$stage/Voco.iconset/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil --convert icns "$stage/Voco.iconset" --output "$app/Contents/Resources/Voco.icns"

# Prepare SherpaONNX SDK + verify SenseVoice assets
bash Native/prepare.sh
assets="$PWD/../talpo-assets"
cp "$assets/model.int8.onnx" "$assets/tokens.txt" "$app/Contents/Resources/SenseVoice/"
cp "$PWD/.voco-sdk/silero_vad.onnx" "$app/Contents/Resources/TinyASR/silero_vad.onnx"
cp assets/*-256.png "$app/Contents/Resources/assets/"
cp -R Native/Notices "$app/Contents/Resources/"

# Build release Blood binary
blood build --release voco.main -o "$app/Contents/MacOS/Voco"

bash local-sign.sh "$app"
rm -rf "$dest/Voco.app"
mv "$app" "$dest/Voco.app"
echo "Built $dest/Voco.app"
