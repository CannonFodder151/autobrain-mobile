# App Store Review Prep — AutoBrain iOS

**Issue:** AUT-334 (AUT-301.8: App Store review prep + submission)
**Repo:** `CannonFodder151/autobrain-mobile` (private)
**Branch:** `feat/aut-334-app-store-review-prep`
**App:** AutoBrain (Flutter iOS)
**Bundle ID:** `com.autobrain.autobrain`
**Version:** `0.3.40+296` (pubspec `version: 0.3.40+296`)
**Owner:** Mobile Release Engineer (agent `94fa93b9-0f26-44a2-bd87-4595acbed593`)
**Submission:** human-gated — do NOT auto-submit; requires human approval before pushing a `v*` tag / running the release lane.

---

## Status of App Store review requirements

| Requirement | Status | Evidence |
|---|---|---|
| Demo account for review team | ⬜ needs setup | see § Demo account below |
| Review notes | ✓ this document | `docs/app-store-review-notes.md` |
| In-app account deletion | ✓ implemented | `frontend/lib/screens/home/home_screen.dart:182` → `delete-account.html` |
| IAP verification | ✓ implemented | `frontend/lib/services/iap_service.dart` + `backend/app/services/iap.py` |
| Privacy policy URL | ✓ live | `https://autobrainservice.app/privacy.html` (HTTP 200 verified) |
| Xcode Cloud build lane | ✓ configured | `.xcodecloud/workflows/app-store.yml` (triggers on `v*` tags) |
| GitHub Actions release lane | ✓ configured | `.github/workflows/release-ios.yml` (`lane: release`, `altool --upload-app`) |
| Human-gated submission | ✓ design | no `v*` tag pushed; no `workflow_dispatch` fired by this prep |

---

## 1. Demo account (needs setup — human action)

Apple requires a demo/review account so the review team can sign in and exercise account-bound features (licence, IAP restore, trips, settings).

**Create in the hosted environment** (`https://hosted.autobrainservice.app`):
- Email: `appstore-review@autobrainservice.app` (suggested; verify it is not a real user)
- Password: set a strong review-team password, share via 1Password / secrets, not here
- Licence state: active Garage subscription (so IAP restore + licence screens are reviewable)
- Add 1–2 sample vehicles and a logged trip so the review team sees the app populated

Record the credentials in the release notes / App Store Connect "Review Information" → demo account field. Do not commit real credentials to this repo.

---

## 2. Review notes (App Store Connect → Review Information)

Suggested text for the App Store Connect review notes:

```
App: AutoBrain (iOS)
Bundle ID: com.autobrain.autobrain
Version: 0.3.40+296

Demo account (required to sign in):
- Email: appstore-review@autobrainservice.app
- Password: <share via 1Password/secrets — not in this repo>

What to test:
1. Sign in with the demo account → Home shows vehicles, trips, rego lookup.
2. Settings → License → view active Garage subscription; IAP restore works.
3. Settings → License → (top-right menu) "Delete account" opens https://autobrainservice.app/delete-account.html in Safari (per Apple 5.1.1(v) a direct deletion link is acceptable).
4. Privacy policy: https://autobrainservice.app/privacy.html (linked from the app/website).
5. In-app purchases: Enthusiast/Garage monthly/yearly via App Store; verified server-side against the App Store API (POST /billing/iap/verify).
6. BLE dongle provisioning (NSBluetoothAlwaysUsageDescription declared in Info.plist) — not reviewable without hardware; note for the reviewer.

Notes:
- The app uses store-native IAP (App Store) for subscriptions; Stripe is the web-only fallback.
- No exempt encryption (ITSAppUsesNonExemptEncryption=false); HTTPS + SHA-256 only.
- Location / Bluetooth / Camera / Photos purpose strings declared in Info.plist.
```

Submit these notes in App Store Connect under **My Apps → AutoBrain → [version] → App Information → Review Information**.

---

## 3. In-app account deletion ✓ (already implemented)

`lib/screens/home/home_screen.dart` exposes a "Delete account" menu item (top-right, shown when licensed and not admin) that calls `_openDeleteAccount()` → launches `https://autobrainservice.app/delete-account.html` in an external browser.

Apple guideline 5.1.1(v) permits a direct link to a web deletion flow where the app does not perform deletion natively. The page is live (HTTP 200) and explains the email-based deletion request (`sales@autobrainservice.app`, subject "Account deletion request"), what gets deleted, and permanence.

Verified live:
- `https://autobrainservice.app/delete-account.html` → 200
- `https://autobrainservice.app/privacy.html` → 200

---

## 4. IAP verification ✓ (already implemented)

- Mobile: `lib/services/iap_service.dart` — `InAppPurchase.instance`, `queryProductDetails`, `buyNonConsumable`, `restorePurchases`, server verification POST `/billing/iap/verify`.
- Backend: `backend/app/services/iap.py` — `verify_and_grant` verifies Apple transactions against `https://api.storekit.itunes.apple.com/inApps/v1/transactions/{id}` using an App Store Connect API key ES256 JWT (`IAP_APPLE_ISSUER_ID` / `IAP_APPLE_KEY_ID` / `IAP_APPLE_PRIVATE_KEY`). Replay protection, bundle-id validation, renewal refresh via `/auth/me`.
- Products (catalog `GET /billing/iap/catalog`): `com.autobrainservice.app.{enthusiast,garage}.{monthly,yearly}` for platform `ios`.

Apple App Store Connect API key required (`APP_STORE_CONNECT_API_KEY` secret bound per task context). Required for server-side verification and for `xcodebuild -allowProvisioningUpdates` / `altool` upload.

---

## 5. Privacy policy URL ✓ (already live)

`https://autobrainservice.app/privacy.html` — HTTP 200 verified. Canonical URL declared in the page (`rel=canonical`, `og:url`). Covers data collection, AI training opt-out, export/delete rights, and security.

Enter this URL in App Store Connect → My Apps → AutoBrain → App Information → Privacy Policy URL (also in the Version's Review Information).

---

## 6. Submission path — human-gated

Two lanes exist; neither is auto-triggered by this prep.

**Xcode Cloud (preferred):** `.xcodecloud/workflows/app-store.yml`
- Triggers on any `v*` tag push.
- Installs Flutter, `flutter pub get`, generates `DART_DEFINES` (API_BASE_URL, WS_BASE_URL, MOBILE_STORE_BUILD=true, CARTO_API_KEY from Xcode Cloud repo secret), archives `Runner` scheme (Release, `generic/platform=iOS`, `-allowProvisioningUpdates`), exports with `method: app-store`.
- Signing: automatic via Xcode Cloud ↔ App Store Connect connection (AUT-433); distribution certificate type.
- Metadata pinned: `app_id: com.autobrain.autobrain`, `bundle_version: 1.0.0`.
- Requires Xcode Cloud repo secret `CARTO_API_KEY` (else fail-closed; no watermarked map).
- Human action: push tag `v0.3.40+297` (build number strictly higher than any prior upload) to start the build/upload to App Store Connect review queue.

**GitHub Actions fallback:** `.github/workflows/release-ios.yml`
- `workflow_dispatch` only (never on push) with inputs `version` + `lane` (`release`).
- Builds `.ipa`, uploads via `xcrun altool --upload-app` using `APPLE_STORE_API_KEY`, publishes a GitHub Release, posts Discord notes.
- Secrets required: `IOS_CERT_P12_BASE64`, `IOS_CERT_PASSWORD`, `IOS_TEAM_ID`, `APPLE_STORE_API_KEY` (or `APPLE_STORE_KEY_ID`/`APPLE_STORE_ISSUER_ID`), `CARTO_API_KEY`, optional `IOS_PROVISIONING_PROFILE_BASE64`.

**Human gate:** this prep intentionally does NOT push a `v*` tag and does NOT dispatch `release-ios.yml`. A human (release engineer / Nathan) must approve and execute the submission after reviewing these notes and the demo account.

---

## 7. Pre-flight checklist before submission

- [ ] Demo account created in hosted env; credentials shared out-of-band
- [ ] Review notes copied into App Store Connect Review Information
- [ ] Privacy policy URL `https://autobrainservice.app/privacy.html` entered in App Store Connect
- [ ] `CARTO_API_KEY` configured in Xcode Cloud repo secrets (else build ships watermarked map)
- [ ] App Store Connect API key bound (`APP_STORE_CONNECT_API_KEY`) and Xcode Cloud ↔ ASC connected (AUT-433)
- [ ] Next build number strictly higher than the last uploaded to App Store Connect (burned forever once used)
- [ ] Human approval obtained for submission
- [ ] Push tag `v0.3.40+<N>` (Xcode Cloud) OR dispatch `release-ios.yml lane=release` (GitHub Actions)

---

## References

- `.xcodecloud/workflows/app-store.yml` — Xcode Cloud App Store lane
- `.xcodecloud/workflows/testflight.yml` — Xcode Cloud TestFlight lane
- `.github/workflows/release-ios.yml` — GitHub Actions release lane
- `docs/APPLE_SIGNING_CREDENTIALS.md` — iOS signing credential setup
- `docs/releases/RELEASE_SECRETS_AND_CONFIG.md` — release secrets checklist
- `backend/app/services/iap.py` — server-side IAP verification
- `frontend/lib/services/iap_service.dart` — client IAP
- `frontend/lib/screens/home/home_screen.dart:182` — delete-account entry point
