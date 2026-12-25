# Changelog

All notable changes to this project are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/).

> This is the single shared changelog for BOTH the hosted (web) app (`frontend/`)
> and the mobile app (`CannonFodder151/autobrain-mobile`). Every feature or
> user-facing change ships with an entry here under `[Unreleased]` — see
> `CONTRIBUTING.md` for the frontend-parity + changelog rules.


## [Unreleased]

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
