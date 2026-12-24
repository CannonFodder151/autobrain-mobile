# Xcode Cloud workflow — autobrain-mobile

This document defines the Xcode Cloud workflow to create in **App Store Connect**
for the `autobrain-mobile` repo (`CannonFodder151/autobrain-mobile`).

Xcode Cloud workflow configuration lives in App Store Connect (there is no
public API for creating workflows), so this doc is the authoritative spec. The
`.ci/` shell scripts below are committed to the repo and executed by Xcode Cloud
during the workflow.

## 1. Connect the repository

- Provider: GitHub
- Repository: `CannonFodder151/autobrain-mobile`
- Branch to configure from: `release/v0.3.325+271` (track `main` for CI builds)

## 2. Build actions

Configure two build actions in the workflow:

| Action | Command / Xcode setting | Purpose |
|--------|------------------------|---------|
| Test | `flutter test` (Xcode Cloud "Test" action) | Run the Dart/test suite on every build |
| Archive | Xcode `archive` of scheme `Runner`, configuration `Release`, export method `app-store` | Produce the signed `.ipa` for TestFlight / App Store |

Xcode Cloud auto-detects Flutter from `pubspec.yaml` and runs `flutter pub get`
before the Xcode build phase. The `.ci/` scripts hook into that lifecycle:

- `.ci/ci_post_clone.sh` — verifies Flutter + Xcode + workspace after clone
- `.ci/ci_pre_build.sh` — locks iOS 15.0 + `TARGETED_DEVICE_FAMILY=1,2` (AUT-2983), enforces `CARTO_API_KEY` present
- `.ci/ci_post_build.sh` — verifies the exported `.ipa` contains `CARTO_API_KEY` and the API/WS host (AUT-5084)

## 3. Environment variables

Set these as Xcode Cloud workflow environment variables (App Store Connect →
Workflow → Environment). Never commit credential values to the repo.

| Variable | Value | Notes |
|----------|-------|-------|
| `CARTO_API_KEY` | `<secret>` | CARTO basemap API key; required, else watermarked tiles ship (AUT-4691/AUT-5084) |
| `API_BASE_URL` | `https://hosted.autobrainservice.app/api/v1` | Dart define |
| `WS_BASE_URL` | `wss://hosted.autobrainservice.app/ws` | Dart define |
| `MOBILE_STORE_BUILD` | `true` | Dart define |

Dart defines reach the shipped `.ipa` only via the Xcode `DART_DEFINES` build
setting; do not rely on `flutter build` `--dart-define` alone (AUT-5084).

## 4. Code signing (configured in the Xcode Cloud UI)

Xcode Cloud manages signing through App Store Connect, not repo secrets:

- **App Store Connect API key**: `.p8` with **App Manager** role; note Key ID + Issuer ID
- **Apple Distribution certificate**: `.p12` (the team holds distribution certs only)
- **Team ID**: 10-character Apple Developer Team identifier
- **Provisioning profile**: optional — use `xcodebuild -allowProvisioningUpdates` so Xcode Cloud creates/refreshes the distribution profile from the API key (AUT-4355). A manual `App Store` profile for `com.autobrain.autobrain` is only needed to pin a specific profile.

See `docs/APPLE_SIGNING_CREDENTIALS.md` for obtaining these.

Bundle ID: `com.autobrain.autobrain`
Export method: `app-store` (TestFlight and App Store both use app-store; the team has no Development cert)
`ios/ExportOptions.plist` carries the committed default (`method: app-store`, `uploadBitcode: false`, `stripSwiftSymbols: true`).

## 5. Trigger branches

| Branch | Build actions | When |
|--------|--------------|------|
| `main` | Test + Archive | Every push (CI) |
| `release/*` | Archive | Release cuts (TestFlight beta / App Store) |
| `develop` (optional) | Test | Pre-release validation |

Do not enable `pull_request` builds on signing material; keep signing secrets out of auto-fired jobs (see `release-ios.yml` reasoning, AUT-4766).

## 6. Versioning

Mobile versions are bumped independently of web via `scripts/bump-version.sh --mobile`
in the `autobrain` monorepo, which updates this repo's `pubspec.yaml`
(`version: 0.3.325+271` at the time of this config). The archive build number is
derived from `pubspec.yaml` (`version` after `+`).

## References

- AUT-1460: Configure Xcode Cloud workflow (this task)
- AUT-2983: iOS 15.0 + universal binary lock
- AUT-4355: `-allowProvisioningUpdates` migration
- AUT-4691 / AUT-5084: CARTO_API_KEY must reach the shipped binary
- AUT-4766: dispatch-only triggers, no `push` on signing workflows
- `.github/workflows/release-ios.yml`: existing self-hosted release pipeline (reference for signing/dart-define behavior)
- `ios/fastlane/Fastfile`: `ci` / `beta` / `release` lanes (mirrors this config)
