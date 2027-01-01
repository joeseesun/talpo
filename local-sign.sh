#!/bin/bash
# Signs Voco.app using Developer ID if available, otherwise local ad-hoc signing.
set -euo pipefail
app="${1:?usage: local-sign.sh <path-to-Voco.app>}"
dev_id="Developer ID Application: xiangyang qiao (BRCU3DPFH4)"

ent="$(mktemp "${TMPDIR:-/tmp}/voco-ent.XXXXXX.plist")"
trap 'rm -f "$ent"' EXIT
cat > "$ent" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.device.audio-input</key><true/>
</dict>
</plist>
PLIST

if security find-identity -v -p codesigning 2>/dev/null | grep -F "$dev_id" >/dev/null 2>&1; then
  echo "Signing with $dev_id"
  codesign --force --options runtime --timestamp --entitlements "$ent" --sign "$dev_id" "$app"
else
  echo "Developer ID not found; ad-hoc signing $app"
  codesign --force --entitlements "$ent" --sign - "$app"
fi
codesign --verify --deep --strict "$app"
