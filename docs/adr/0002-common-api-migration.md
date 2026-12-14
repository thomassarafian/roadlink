# ADR 0002 — Migrating partner inventory to the group Common API

**Status:** in progress

## Context
The group exposes a **Common API** shared by all its brands. Some operators'
inventory must move from our database to that API, market by market, without
downtime and without changing the mobile app.

## Decision
- `Inventory::Gateway` selects a provider per trip:
  `operator.inventory_source == "common_api"` **and** the `common_api_inventory`
  feature flag is on for the user / market.
- `Inventory::CommonApi::Mapper` is an anti-corruption layer: the rest of the code
  never sees Common API vocabulary (`"01A"` labels, `OCCUPIED` states, amounts with exponents).
- **Progressive rollout** with `FeatureFlag`: per market (`allowed_markets`) and by
  percentage (deterministic CRC32 bucketing, so a user never switches provider mid-funnel).
  Flags are changed at runtime via `PATCH /api/v1/admin/feature_flags/:key`.
- **Shadow reads** (`common_api_shadow_reads`): while legacy is primary, a background
  job compares both inventories and logs `inventory_shadow_mismatch` events.
- **Resilience**: 1 s connect / 3 s read timeouts, GET retries, a Redis-backed circuit
  breaker shared by all pods. Reads fall back to legacy; **writes never fall back**
  (a reservation must be recorded by the system that owns the seat). If the reservation
  fails after payment, the payment is refunded (compensating action).

## Rollout plan
1. Shadow reads at 100 % in staging, then production; fix mismatches.
2. `common_api_inventory` on for one market (e.g. DE) at 5 % → 25 % → 100 %.
3. Repeat per market; then remove the legacy path and the flag.
