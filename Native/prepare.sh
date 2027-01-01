#!/bin/bash
# Prepares .voco-sdk/ from cached public SherpaONNX + SenseVoice assets in ../talpo-assets.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
assets="$root/../talpo-assets"
sdk="$root/.voco-sdk"
mkdir -p "$assets"

fetch_verified() {
  local path="$assets/$1" expected="$2" url="$3"
  if [[ ! -f "$path" ]]; then
    curl --fail --location --retry 3 --continue-at - --output "$path.part" "$url"
    echo "$expected  $path.part" | shasum -a 256 -c -
    mv "$path.part" "$path"
  fi
  echo "$expected  $path" | shasum -a 256 -c -
}

base=https://huggingface.co/csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17/resolve/2365baeacb507f821a0c8120fcee3d484dba7a07
fetch_verified model.int8.onnx c71f0ce00bec95b07744e116345e33d8cbbe08cef896382cf907bf4b51a2cd51 "$base/model.int8.onnx"
fetch_verified tokens.txt f449eb28dc567533d7fa59be34e2abca8784f771850c78a47fb731a31429a1dc "$base/tokens.txt"
fetch_verified sherpa-static.tbz 49105e206cf229f1c4cb4707275bc904874c899a1304c506707ba56b40580123 https://github.com/k2-fsa/sherpa-onnx/releases/download/v1.13.3/sherpa-onnx-v1.13.3-osx-arm64-static-no-tts-lib.tar.bz2

if [[ ! -f "$sdk/lib/libsherpa-onnx-c-api.a" ]]; then
  rm -rf "$sdk"
  mkdir -p "$sdk"
  tar xjf "$assets/sherpa-static.tbz" -C "$sdk" --strip-components 1
fi
echo "Prepared .voco-sdk and verified SenseVoice assets in $assets"
