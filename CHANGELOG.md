# Changelog

All notable changes to this project are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/).

> This is the single shared changelog for BOTH the hosted (web) app (`frontend/`)
> and the mobile app (`CannonFodder151/autobrain-mobile`). Every feature or
> user-facing change ships with an entry here under `[Unreleased]` — see
> `CONTRIBUTING.md` for the frontend-parity + changelog rules.


## [Unreleased]

## [0.3.365] - 2026-12-26

### Fixed (AUT-2437)
- fix(backend): gate /ws/fleet/telemetry with authenticate_ws so unauthenticated WS clients are rejected with 4401 before accept (PR #2351, closes AUT-2437)

## [0.3.364] - 2026-12-26

### Fixed (AUT-2379)
- fix(tests): rebuild SQLite schema fresh in test_aut207_token_lifecycle and test_aut3447_passkey to avoid stale-file CI failures (PR #2287)

## [0.3.363] - 2026-12-26

### Added (AUT-2106)
- feat(backend): cart + fitment lookup APIs (PR #2055)

## [0.3.362] - 2026-12-26

### Added (AUT-1765)
- test(backend): Fleet-Lite QA acceptance tests (AC1-AC6) for AUT-404 multi-vehicle management

## [0.3.361] - 2026-12-26

### Fixed (AUT-2362)
- fix(alembic): merge alembic multiple heads into a single head by chaining h1o2u3s4e5h6o7l8d9 off both m3rge09 and aut2243_sel_vehicle (PR #2254, closes #2250)

## [0.3.360] - 2026-12-26

### Fixed (AUT-2254)
- fix(tests): correct vehicle-selection test path to /auth/me so selected_vehicle_id is surfaced (PR #2166)

### Fixed (AUT-2257)
- fix(alembic): guard hosted-shaped upgrade/downgrade for selected_vehicle_id migration (PR #2172)

### Fixed (AUT-2258)
- fix(alembic): make vehicle-selection migration idempotent + break sqlite FK cycle via use_alter=True (PR #2181)

## [0.3.359] - 2026-12-25

### Fixed (AUT-2306)
- fix(backend): return Household object from add_vehicle_to_household instead of _out dict, resolving 'dict object has no attribute id' in test_household_crud_end_to_end (PR #2221)

## [0.3.358] - 2026-12-25

### Added (AUT-1675)
- feat(frontend): Ownership Insights report UI + PDF export (AUT-405 Phase 1) — web report screen with readiness score/band/confidence/heuristic label, factor rows, valuation estimate range + drivers + market freshness, trend table with 'Not enough history yet' state, TCO totals/monthly spend/12-month forecast + basis + heuristic label + insights, canonical disclaimer, sample-data marker, and PDF download via GET /vehicles/{id}/insights-pack/export?format=pdf. Entry gated behind INSIGHTS_PACK_ENABLED.
## [0.3.357] - 2026-12-25

### Added (AUT-1034)
- feat(security): add app-level security response headers middleware (HSTS, X-Content-Type-Options nosniff, X-Frame-Options DENY, Referrer-Policy no-referrer) (PR #2156)

## [0.3.356] - 2026-12-25

### Fixed (AUT-2081)
- fix(backend): resolve backend ai_fallbacks CI test collection failure by correcting estimate_value_fallback import and predict_service assertions (AUT-2081)

## [0.3.355] - 2026-12-25

### Added (AUT-1677)
- feat(aut-1677): wire INSIGHTS_PACK_ENABLED env flag across compose tiers + gating tests (PR #2008)

## [0.3.354] - 2026-12-25

### Changed (AUT-2052)
- fix(docker-compose): expose INSIGHTS_PACK_ENABLED env var across all backend tiers (default/demo/hosted/prod) (AUT-2052)

## [0.3.353] - 2026-12-25

### Fixed (AUT-1034)
- fix(security): parameterize SQL in engineer search (AUT-1034)

## [0.3.352] - 2026-12-25

### Fixed (AUT-2093)
- fix(alembic): unify migration heads into single head `m3rge09` (merge aut402_repair_hints + aut908_db_indexes), resolve repair_hints FK violation on fresh DB by validating authored_by/reviewed_by against users (AUT-2093)

## [0.3.351] - 2026-12-25

### Added (AUT-2155)
- feat(frontend): Community Garage build-sheet publish/unpublish UI with opt-in field gating (share scope) + share link generation in the build editor; author can hide a build from the feed while keeping it editable

## [0.3.350] - 2026-12-25

### Added (AUT-1675)
- feat(frontend): Ownership Insights report UI + PDF export — readiness score, valuation, trend and TCO cards, sample-data banner, graceful 404/403 gating behind `INSIGHTS_PACK_ENABLED`, PDF export via `GET /vehicles/{id}/insights-pack/export?format=pdf`, plus unit widget tests

## [0.3.349] - 2026-12-25

### Added (AUT-1749)
- feat(frontend): household multi-vehicle UI — household list/create/pending invites, shared dashboard, member and vehicle management, owner export ZIP, shared vehicle badge, flag-gated home tile (`HOUSEHOLDS_ENABLED`)

## [0.3.341] - 2026-12-21

### Added (AUT-1658)
- feat(reminders): configurable per-vehicle reminder cadence (`service_reminder_repeat_days`, 0..90, default 0 = once per cycle) via Alembic migration `aut1658_reminder_cycle`

### Fixed (AUT-1658)
- fix(reminders): cycle-aware dedupe — `NotificationDelivery.cycle_key` keys alerts by kind + service/cycle so a new cycle re-alerts while preventing duplicates within a cycle; legacy NULL `cycle_key` rows keep one-shot semantics
- fix(reminders): rego `today` UnboundLocalError — `today` initialized before all branches in `_check_pref` (rego branch now works when `service_due_days` disabled)

### Fixed (AUT-856)
- fix(ci): add pytest-cov to AI requirements for health score coverage gate

## [0.3.338] - 2026-12-20

### Added (AUT-1652)
- feat(mobile): honest coverage badge with generic/enhanced/limited states, plain-language tier explanations, explicit limited reason codes + safe next steps, and store-safe copy driven by server-provided `coverageVersion`

### Added (AUT-1654)
- feat(service-plan): explainable per-vehicle service-plan API with structured basis/rationale, heuristic confidence, diagnostic safety handling, server-side telemetry, and default-off `SERVICE_PLAN_ENABLED` rollout flag (AUT-400 Phase 0)

## [0.3.337] - 2026-12-20

### Added (AUT-1649)
- feat(coverage): publish versioned coverage registry v1 (`GET /api/v1/coverage/matrix`, generic-only with explicit `enhanced: none`) and `enhanced_coverage_enabled` feature flag default OFF for AUT-401 Phase 0

## [0.3.336] - 2026-12-20

### Fixed (AUT-1552)
- fix(hosted): switch MinIO pin to arm64-capable `pgsty/minio` mirror — `elestio/minio`'s arm64 manifest ships amd64 binaries (`Exec format error` on the aarch64 Oracle VM), which left MinIO unhealthy and backend/frontend/dongle stuck in `created`

## [0.3.335] - 2026-12-20

### Fixed (AUT-1552)
- fix(hosted): map hosted compose `postgres-data`/`hub-data` volumes to the live EP5 external volumes (`autobrain-postgres-data`, `hub_data`) so a stack sync/redeploy preserves existing data instead of creating empty project-prefixed volumes

## [0.3.334] - 2026-12-20

### Security (AUT-1509)
- fix(security): bump `pgvector/pgvector:pg17` to `1.0.0-pg17@sha256:5b07d56d...` (Debian 13.8), `nginx/nginx-unprivileged:stable-alpine` to `1.30.9@sha256:4d4a6da0...`, and python base images to `python:3.13.18-slim-trixie@sha256:608ead88...` to clear trivy base-image scan CVEs; suppress residual unfixed-by-image CVEs in `.trivyignore` with reachability justifications

### Added (AUT-1568)
- feat(obd): persist live OBD-II PID sessions with REST ingest + WebSocket streaming, CSV/KML export, freeze frame/readiness/Mode 6 snapshots, generic DTC description enrichment, and enriched DTC details in AI diagnostics
## [0.3.333] - 2026-12-20

### Fixed (AUT-1465)
- chore(deploy): bump demo/default compose digest pins to the clean 0.3.331 images (backend 0bece3ed, ai 1c17d8e8, demo frontend 1236e1c5, default frontend d9784f38) — removes the broken 0.3.327 digest pin that caused the default.autobrainservice.app crash loop

### Fixed (AUT-1467)
- ci: add merge-conflict-marker, compileall, app.main import and passkey regression gates
- ci: post-build backend container smoke test (/health, /api/v1/auth/config, login 401, no Celery VersionMismatch)
- ci: external synthetic monitor for default/demo/hosted health with Discord alerts

## [0.3.332] - 2026-12-20
### Fixed (AUT-328)
- fix(frontend): wrap backend-unreachable screen in MaterialApp so a failed boot probe renders the retry UI instead of crashing with a null-check error

### Fixed (AUT-2081)
- fix(backend): resolve backend ai_fallbacks CI test collection failure by correcting estimate_value_fallback import and predict_service assertions (AUT-2081)
- test(frontend): capture real App Store screenshots (login + signup) for 6.9/6.7/6.5/5.5 iPhone and 12.9 iPad sizes, with dimension/content verification script

### Fixed (AUT-3813)
- fix(qa): resolve SEVERITY_RULES NameError in backend AI fallback diagnose_fallback so the rule-based diagnostic fallback no longer crashes; add unit tests covering all rule-based AI fallbacks (diagnostics, service prediction, valuation, mod impact, odometer, receipts, parts guide, condition)

## [0.3.331] - 2026-12-20

### Fixed (AUT-1087)
- fix(ci): pin MinIO to `elestio/minio@sha256:25348a25...` (official image layout; elestio rebuild of MinIO RELEASE.2025-09-07T16-13-09Z built 2025-10-15) — upstream `minio/minio` Docker Hub images are gone and `quay.io/minio/minio` requires auth, breaking the Security pin guard and Portainer deploys
- fix(ci): detect auto-bump by HEAD change in `build-shop.yml` (AUT-296) so Shop image builds skip cleanly when there are no unreleased changes instead of failing PR creation

## [0.3.330] - 2026-12-20

### Fixed (AUT-1088)
- fix(ci): respect CI `DATABASE_URL` in `backend/tests/conftest.py` (normalize to asyncpg, fall back to localhost:5432 instead of hardcoding 172.22.0.1:5433), fixing backend test connection failures

## [0.3.329] - 2026-12-20

### Fixed (AUT-1466)
- fix(backend): bump redis-py 5.2.1 -> 6.4.0 to satisfy Celery/kombu Redis transport requirement (>=6.1.0) and eliminate VersionMismatch crash on Default

## [0.3.328] - 2026-12-20

### Fixed (AUT-1451)
- fix(ci): resolve merge conflict markers in `backend/tests/test_car_check_ai.py` and `backend/app/services/passkey.py` introduced by PR #1441 merge, which caused backend CI tests to fail with SyntaxError

## [0.3.327] - 2026-11-28

### Fixed (AUT-1091)
- fix(ci): prevent `auto-bump.sh` from modifying `CHANGELOG.md` when no unreleased changes exist

### Added (AUT-743)
- docs(secrets): add Kubernetes section and rotation procedures to secret-file-pattern.md

### Fixed (AUT-1151)
- fix(env): update `.env.example` stale backup DNS references to backup service

## [0.3.326] - 2026-11-28

### Added (AUT-1031)
- feat(deps): Configure Dependabot for automated dependency updates across all ecosystems (Docker, Python, npm, pub, GitHub Actions)
- feat(deps): Add auto-merge workflow for Dependabot patch/minor PRs with passing CI

## [0.3.325] - 2026-11-27

### Security (AUT-895)
- Pin floating base image tags to immutable digests to fix trivy scan findings (GH #1050):
  - `docker/runner/Dockerfile`: pin `ghcr.io/actions/actions-runner:latest` to `sha256:6d0b2d80d80f143f77dcb676e50920100bbb547e39e883454d57f45ab8c31300`
  - `docker/frontend/Dockerfile`: pin `ghcr.io/cirruslabs/flutter:3.38.2` to `sha256:f207a06162d1335cf44e4cc8ed997d605ab41dbd88fdc70e528fb32f2c663ef0`

## [0.3.324] - 2026-11-26

### Added (AUT-6415)
- feat(docker): merge dongle-server + backup GUI into backend container (AUT-6415)

### Fixed (AUT-4821)
- fix(backup): `run_backup_offsite` now raises `RuntimeError` when `_push_offsite` returns `False`, so Celery reports FAIL instead of SUCCESS on a silent no-op; regression test added in `test_backup_offsite.py::test_push_failure_raises` (AUT-4821)

### Added (AUT-3857)
- feat(health-score): Vehicle Health Score deterministic-first module with rule-based fallback + 9Router enrichment; `GET /vehicles/{id}/health-score` endpoint (AUT-3857)

### Added (AUT-322)
- chore(mobile): mobile release v0.3.311+253 — `release-mobile.yml` `promote_to_production` flag now promotes the closed-testing release to Google Play production (staged rollout 10% → 50% → 100%); shared changelog entry for mobile GitHub Release (AUT-322)
