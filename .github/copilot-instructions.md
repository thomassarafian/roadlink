# Instructions for AI coding assistants (GitHub Copilot, Claude, …)

This file is read automatically by GitHub Copilot. It encodes the team's conventions
so that generated code fits the codebase instead of fighting it.

## Project map
- `backend/` — Ruby on Rails 8 API (Ruby 3.3), PostgreSQL, Redis, Sidekiq.
- `mobile/` — Expo / React Native app (TypeScript, Expo Router, TanStack Query).
- `infra/k8s/` — Kustomize base + overlays (`local`, `staging`, `production`).
- `docs/` — architecture, ADRs and runbooks. Read the relevant ADR before changing a design.

## Backend rules
- Business logic lives in `app/services` as small objects with a `.call` entry point.
  Controllers only parse params, call one service and render a serializer.
- Errors always use the shared envelope `{ error: { code, message, details, request_id } }`;
  never build error JSON by hand. Add each new code to **every** file in `config/locales/`.
  - In booking services (`app/services/bookings`), raise
    `Bookings::Error.new(:code, status:, details:)`.
  - In controllers, call `render_error(:code, status:)` (see `ApplicationController`).
    Never raise `Bookings::Error` for non-booking errors (auth, admin, health…).
- Read params with Rails 8 `params.expect(...)`, not `params.require(...).permit(...)`:
  malformed input must answer 400, not 500.
- Anything touching seat inventory goes through `Inventory::Gateway`. Never call the
  Common API client from a controller or a model.
- Concurrency: PostgreSQL constraints are the source of truth; Redis (seat holds,
  cache, circuit breaker) is an optimisation and must be safe to flush.
- Every external HTTP call: explicit timeouts, the circuit breaker, a WebMock spec.
- Log with hashes: `Rails.logger.info(event: "snake_case_event", ...)` (JSON in production).
- Write a request spec for every new endpoint and a service spec for every new service.
  Run `bundle exec rspec && bundle exec rubocop` before proposing a change.

## Mobile rules
- Screens live in `src/app` (Expo Router). Everything else goes in `src/components`,
  `src/api`, `src/utils`.
- Server state only through TanStack Query hooks in `src/api/hooks.ts`.
- User-facing strings only through `t()` with keys in `src/i18n` (en + fr minimum).
- Show trip times in the **station** time zone (`formatTime(iso, station.time_zone)`).
- Run `npm run typecheck && npm run lint && npm test`.

## Kubernetes rules
- Never commit secrets. Reference `roadlink-secrets`.
- Every container: resources, probes, non-root, read-only root filesystem.
- Validate with `kustomize build infra/k8s/overlays/<env> | kubeconform -strict`.

## Reviewing AI output
Generated code is reviewed like any other code: check edge cases (time zones,
currencies, concurrency, retries), and make sure tests assert behaviour, not implementation.
