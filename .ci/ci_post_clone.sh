#!/usr/bin/env bash
# Xcode Cloud post-clone script for autobrain-mobile (Flutter iOS).
# Runs immediately after the repo is cloned, before any build step.
set -euo pipefail

echo "== Xcode Cloud post-clone: autobrain-mobile =="
echo "Working directory: $(pwd)"
xcodebuild -version | head -1

# Xcode Cloud ships a Flutter SDK by default; verify the toolchain is present.
if ! command -v flutter >/dev/null 2>&1; then
  echo "::error::flutter not found in PATH; Xcode Cloud image must include Flutter."
  exit 1
fi
flutter --version | head -1

# Xcode Cloud needs the iOS workspace to build/archive.
[[ -f ios/Runner.xcworkspace/contents.xcworkspacedata ]] \
  || { echo "::error::ios/Runner.xcworkspace not found after clone"; exit 1; }

echo "post-clone: environment ready"
