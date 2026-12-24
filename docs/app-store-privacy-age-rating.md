# App Store Privacy Nutrition Labels + Age Rating (AUT-330)

**Issue:** AUT-330 / AUT-301.6: Privacy nutrition labels + age rating  
**Repo:** CannonFodder151/autobrain-mobile (private)  
**Bundle ID:** `com.autobrain.autobrain`  
**Owner:** Mobile Release Engineer (agent `94fa93b9-0f26-44a2-bd87-4595acbed593`)  
**Human-gated:** App Store Connect App Privacy labels and age rating are UI-only
settings — they cannot be set via the App Store Connect REST API and are not
auto-submitted. A human release engineer must open App Store Connect, paste the
declaration below into **App Information → App Privacy**, answer the age rating
questionnaire, and save per version. The code-side artifact below prefills the
labels on the first uploaded build; the human still confirms/publishes.

## 1. Privacy nutrition labels (App Privacy section)

Source of truth: `ios/Runner/PrivacyInfo.xcprivacy` (committed to this branch).
Guard: `scripts/check-privacy-info.py` + `scripts/check-privacy-info.test.sh`.

| Collected data type | Linked to user? | Purpose | Notes |
|---|---|---|---|
| Contact Info (email, name at signup) | Yes | App functionality + analytics | Bound to account on backend |
| Precise Location | Yes | App functionality + analytics | Trip start/end pins + live positions |
| User Content (photos) | Yes | App functionality + analytics | Receipt + vehicle-part photos |
| Identifiers (User ID / account ID) | Yes | App functionality + analytics | Account identifier |
| Purchase History | Yes | App functionality | IAP receipts verified server-side |

- **Data used for tracking:** No (`NSPrivacyTracking=false`). No advertising ID
  SDK, no third-party analytics/crash SDK, no analytics events posted. App does
  not share data for tracking.
- **Data NOT collected:** Health & Fitness, Financial Info, Contacts, Browsing
  History, Search History, Sensitive Info, coarse-only location, Diagnostics
  (no crash/perf SDK — vehicle OBD "diagnostics" are user-entered, not device
  telemetry), Usage Data (no app-interaction telemetry).

### Declaring in App Store Connect

1. My Apps → AutoBrain → App Information → **App Privacy**.
2. Get started → Add data type for each row above, set **Linked to user = Yes**,
   **Not linked = No**, purposes as listed.
3. Tracking: No.
4. Save + submit for review. Privacy labels publish with the next approved
   version; they are per-version and must be re-confirmed when data types
   change.

### Verification (pre-upload)

`bash scripts/check-privacy-info.test.sh` — exits 0 only when every collected
type is present, linked, purposed, tracking=false, and required API reasons are
declared.

## 2. Age rating questionnaire (App Store Connect)

Target rating: **4+**.

| Question | Answer | Rationale |
|---|---|---|
| Content: Sexual content / nudity | None | |
| Content: Horror / fear themes | None | |
| Content: Gambling / contests | None | |
| Content: Alcohol / tobacco / drugs | None | |
| Content: Medical / treatment info | None | |
| User-generated content / ads | No | Photos are user content but not shared publicly in-app (share link only) |
| Unrestricted web access | No (via in-app browser/link only) | `url_launcher` opens external browser; no embedded unfiltered browser |
| Location-based services | Yes | Necessary for trip recording (declared purpose string) |

No objectionable content → overall **4+**. Record the answer set in App Store Connect
→ My Apps → AutoBrain → App Information → Age Rating before review submission.

## 3. Supporting already-live items (AUT-334)

- Privacy policy URL: `https://autobrainservice.app/privacy.html` (HTTP 200, verified) — enter in App Store Connect App Information → Privacy Policy URL.
- In-app account deletion: implemented (`lib/screens/home/home_screen.dart`, links to `delete-account.html`).
- Review notes + demo account: see `docs/app-store-review-notes.md` (AUT-334 branch) — demo account still needs setup; human-gated.

## 4. Submission gate

Do NOT auto-submit. After the human confirms the App Privacy declaration and age rating
in App Store Connect, the release path (AUT-334) pushes a `v*` tag (Xcode Cloud) or
dispatches `.github/workflows/release-ios.yml lane=release` (GitHub Actions), both
requiring explicit human approval.
