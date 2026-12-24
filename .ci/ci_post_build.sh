#!/usr/bin/env bash
# Xcode Cloud post-build script for autobrain-mobile (Flutter iOS).
# Runs after the Xcode build/archive. Verifies the exported .ipa and that the
# CARTO_API_KEY + API/WS host dart defines reached the Dart compile (AUT-5084).
set -euo pipefail

echo "== Xcode Cloud post-build: autobrain-mobile =="

ipa="$(ls build/ios/ipa/*.ipa 2>/dev/null | head -1 || true)"
if [[ -z "${ipa:-}" ]]; then
  echo "::notice::No .ipa under build/ios/ipa/; Xcode Cloud may export to a different path."
  exit 0
fi
echo "IPA produced: $ipa"

if [[ -z "${CARTO_API_KEY:-}" ]]; then
  echo "::error::CARTO_API_KEY unset at post-build verification time."
  exit 1
fi

payload="$CI_BUILD_PATH/ipa-payload"
rm -rf "$payload"; mkdir -p "$payload"
unzip -q -o "$ipa" -d "$payload"

# Only presence is checked; the key is never logged.
grep -r -a -F -q -- "$CARTO_API_KEY" "$payload" \
  || { echo "::error::CARTO_API_KEY not in the exported .ipa payload (AUT-5084)"; exit 1; }
grep -r -a -F -q -- "hosted.autobrainservice.app" "$payload" \
  || { echo "::error::API/WS host missing from .ipa payload"; exit 1; }
echo "post-build: CARTO_API_KEY + API/WS host verified in .ipa payload"

echo "post-build: complete"
