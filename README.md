# AutoBrain Mobile (Flutter)

The **mobile app** for AutoBrain — an AI-powered car enthusiast companion.
Split out of the `autobrain` monorepo (`frontend/`) into this private repo so
the mobile and web apps can evolve and version independently.

> [!NOTE]
> The web app lives in the [autobrain](https://github.com/CannonFodder151/autobrain)
> repo (`frontend/`) and is built for web by its Docker image. This repo is the
> iOS / Android home for the same Flutter codebase.

## Structure

```
lib/
  main.dart          entrypoint
  app.dart           MaterialApp + auth gate
  core/
    config.dart      --dart-define build configuration
    api_client.dart  HTTP client (REST + uploads + exports)
    auth_state.dart  auth token + session (provider)
    models.dart      typed API models
    offline_cache.dart  SQLite cache for offline mode
    theme.dart
  screens/
    auth/            login, register, reset password, server setup
    home/            dashboard
    vehicles/        list, add (with rego lookup), timeline
    services/        history, add, AI prediction, export
    fuel/            tracker, add, efficiency graph
    diagnostics/     AI diagnosis + add-to-service
    mods/            tracker, build sheet export
    receipts/        OCR scan + apply to service/inventory
    parts/           inventory, reorder suggestions
    valuation/       resale value estimator
    analytics/       spend, TCO, insights, forecast
    admin/           user admin, server settings, licence
    settings/        account, licence, notifications
  widgets/           shared widgets
test/                model unit tests
web/                 Flutter web build config (mirrored into autobrain)
```

## Environment variables & pinning

API endpoints are compiled in via `--dart-define` (no runtime env file):
- `API_BASE_URL` (default `http://localhost:8000/api/v1`)
- `WS_BASE_URL` (default `ws://localhost:8000/ws`)
- `CARTO_API_KEY` (optional, for maps)

Pinned dependencies (do not bump without a reason/license):
- `flutter_blue_plus: 1.32.8` (2.x is paid commercial) — see `pubspec.yaml`.
- Play-locked package identity: `com.autobrainservice.app` (`namespace` + `applicationId` + `MainActivity.kt` package). See runbook.
- Machine keystore signer SHA1 `F3:79:19:3F:F7:28:54:BE:46:01:6E:CB:FF:43:DC:15:DF:BF:FB:4C` (alias `autobrain`).

## Build

Flutter SDK is required. Regenerate platform boilerplate (Android/iOS/Web
folders beyond the config files committed here) with:

```bash
flutter create . --platforms=android,ios,web --org com.autobrain
flutter pub get
```

Configure API endpoints at build time:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://host/api/v1 \
                   --dart-define=WS_BASE_URL=wss://host/ws
flutter build ios --release --dart-define=API_BASE_URL=https://host/api/v1 \
                   --dart-define=WS_BASE_URL=wss://host/ws   # requires macOS + Xcode
```

Release `.aab` (Play artifact) — see runbook for full steps:

```bash
flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://hosted.autobrainservice.app/api/v1 \
  --dart-define=WS_BASE_URL=wss://hosted.autobrainservice.app/ws
```

## Offline mode

API responses are cached to SQLite (`offline_cache.dart`). Screens that
currently rely on live data degrade gracefully on failure; the cache layer is
the intended extension point for full offline queues.

## Tests

```bash
flutter test
```

## Reading a red check: "failed" vs "never ran"

A red X in the checks tab is ambiguous by default, and on this repo the
ambiguity has been expensive. **A job with 0 executed steps and no runner
assigned did not run — it is not a test failure.** Nothing was compiled, nothing
was asserted, and there is no log to read. The most common cause is the GitHub
account's billing / spending limit (`The job was not started because recent
account payments have failed or your spending limit needs to be increased`),
which blocks metered GitHub-hosted runners only. Self-hosted runners
(`gh-runner-autobrain-mobile`, `gh-runner-autobrain-arm64`) are unmetered, so a
release `.aab` can succeed while `Analyze` and `.ipa` sit red in the same
window — that combination is the tell.

Tells, cheapest first:

| Signal | Meaning |
| --- | --- |
| job has **0 steps** | never dispatched — check billing, not the code |
| `runner_name` is empty | no runner was ever assigned |
| `Analyze` red but a release workflow green | metered-vs-self-hosted split, i.e. billing |
| red within seconds of the push, no log output | did not run |

```bash
# confirm the signature from the API
gh api repos/CannonFodder151/autobrain-mobile/actions/runs/<run>/jobs \
  -q '.jobs[] | {name, conclusion, runner_name, steps: (.steps | length)}'
```

`scripts/dispatch-block-monitor.sh` watches for exactly this signature
(`conclusion == "failure" && steps.length == 0 && runner_name == ""`) and
posts to Discord `#ops`. It deliberately runs from the dev box on cron rather
than from a scheduled workflow: a GitHub-hosted job burns metered minutes, and
while the account is over its limit its own dispatch would be blocked too — the
watchdog would stop watching exactly when it is needed. State lives in
`~/.autobrain-dispatch-block-seen`; a run is reported once and re-asserted every
`REALERT_HOURS` (default 24) while it stays blocked, so a long block keeps
nagging instead of going quiet. `DRY_RUN=1` prints instead of posting.

## Versioning

The mobile app versions independently from the web app. `scripts/bump-version.sh`
in `autobrain` accepts `--mobile` to bump this repo's `pubspec.yaml` alongside a
release.

## Docs & runbooks (autobrain repo)

- API spec: `autobrain/docs/API-spec.md`
- Mobile release runbook: `autobrain/docs/Engineering/mobile-release.md`
- Mobile app split notes: `autobrain/docs/Engineering/mobile-app-split.md`
- Shared changelog (single source for web + mobile): `autobrain/CHANGELOG.md` — mirrored into this repo on every sync; GitHub Releases here use it.

## iOS runner (GitHub-hosted macOS)

AUT-1054: iOS builds run on GitHub-hosted `macos-26` (arm64, Xcode 26.6 / iOS 26.5 SDK +
CocoaPods preinstalled; Flutter installed by `subosito/flutter-action@v2`).
The old self-hosted iMac (`Nathans-iMac-Pro`, offline since Oct) is retired.
Hosted macOS is free here because the repo is public.

- No runner to provision, patch, or reboot. The image is refreshed by GitHub;
  `macos-26` currently ships Xcode 26.6 / iOS 26.5 SDK; `macos-15` (Xcode 16.4) is rejected by App Store Connect (iOS 26 SDK minimum).
- `release-ios.yml` is still `workflow_dispatch` only (signing secrets).
- Verify the runner: dispatch **Test iOS Runner** (`test-runner.yml`).
- If `macos-26` is deprecated, bump the label in `release-ios.yml` and
  `test-runner.yml` to the current `macos-*` image and re-run the probe.
- Runner billing failures show as 0-step jobs; **CI Billing Monitor** alerts on
  them. Because the repo is public, standard hosted runners should never bill.

The old self-hosted provisioning script (`scripts/macos/provision-runner.sh`,
`install-fastlane.yml`) is kept only for reference; `release-ios.yml` uses
`xcodebuild` directly and does not need fastlane.

