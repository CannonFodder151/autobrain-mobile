# PHEV dual-source mobile (AUT-461 / AUT-421.3)

## Entry points
- Home feature grid shows **PHEV** for vehicles with `powertrain == 'PHEV'` and
  **Electricity** for any non-ICE vehicle (logs charge sessions via
  `/vehicles/{id}/electricity`). Vehicle create/edit already exposes the PHEV
  powertrain option.
- `PhevScreen` (`lib/screens/phev/phev_screen.dart`) has three tabs:
  - **Metrics** — combined `kWh/100km`, `L/100km`, unified `$/100km`, EV vs fuel
    cost split, distance/energy breakdown and pricing assumptions, with period
    selector (30d / 90d / 12m / all time).
  - **Timeline** — unified newest-first feed of charge, fuel and trip events.
  - **Advice** — AI-enhanced or rule-based mode-switch recommendations with
    priority, recommended mode and estimated savings per 100 km.

## Backend contract consumed (AUT-459)
- `GET /vehicles/{id}/phev/metrics?period_days=`
- `GET /vehicles/{id}/phev/timeline`
- `GET /vehicles/{id}/phev/recommendations`
- `GET /vehicles/{id}/phev/export.csv` (`?fy=YYYY` optional)
- `GET/POST/PATCH/DELETE /vehicles/{id}/electricity` for charge sessions

If the backend routes are absent (404), the screen shows a retryable message
naming AUT-459.

## CSV export platform behaviour
Mobile has no user-visible filesystem picker, so the authenticated dual-source
CSV is downloaded into app temp storage and handed to the OS share/save sheet
(`downloadBytes` → `share_plus` on iOS/Android). On web the same call triggers a
browser download. Export menu offers current Australian FY or all time.
