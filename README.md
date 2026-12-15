# Roadlink — multi-market bus booking platform

[![CI](https://github.com/thomassarafian/roadlink/actions/workflows/ci.yml/badge.svg)](https://github.com/thomassarafian/roadlink/actions/workflows/ci.yml)

Roadlink is a full-stack portfolio project: an online bus ticket booking platform
operating in several European markets. It covers the full lifecycle of a production
service: **build** (features for web & mobile) and **run** (reliability, incidents,
Kubernetes).

| | Stack |
|---|---|
| **API** | Ruby 3.3 · Ruby on Rails 8 (API mode) · PostgreSQL 16 · Redis 7 · Sidekiq · JWT · Faraday · Rack::Attack |
| **Mobile** | React Native · Expo SDK 58 · TypeScript · Expo Router · TanStack Query · SecureStore |
| **Infra** | Docker · Kubernetes (Kustomize: local / staging / production) · GitHub Actions · GHCR |
| **Quality** | RSpec (57 specs) · WebMock · Jest + Testing Library (14 tests) · RuboCop · ESLint · Brakeman · kubeconform |
| **AI** | `.github/copilot-instructions.md`: conventions for GitHub Copilot and other assistants |

## Features

**Customers (mobile app and website share the same API)**
- Station autocomplete, trip search by day, passengers and sort (earliest / cheapest / fastest)
- Live seat map (free / on hold / taken), refreshed every 15 s
- Booking with a 15 min seat hold and countdown, payment, e-ticket job
- My trips, cancellation with refund rule (free until 24 h before departure)
- Times shown in the **station's** time zone, multi-currency prices (EUR, PLN)
- Localized UI (en, fr) and localized API errors (en, fr, de, es)

**Platform / reliability**
- **No double booking**: atomic Redis seat holds (Lua) + PostgreSQL partial unique index → [ADR 0001](docs/adr/0001-seat-locking.md)
- **Idempotent booking creation** (`Idempotency-Key`) for flaky mobile networks
- **Migration to a group "Common API"** behind an anti-corruption layer, with feature flags
  per market and percentage, shadow reads, circuit breaker and automatic refund → [ADR 0002](docs/adr/0002-common-api-migration.md)
- Redis cache for search (timetable cached, availability computed live)
- Rate limiting shared across pods, structured JSON logs with `request_id`
- Kubernetes: probes, HPA, PDB, migration Job, CronJob, NetworkPolicy, hardened pods → [ADR 0003](docs/adr/0003-kubernetes-deployment.md)
- [Incident runbook](docs/runbooks/production-incidents.md) for on-call style investigations

See [docs/architecture.md](docs/architecture.md) and the [API reference](docs/api.md).

## Repository layout

```
backend/            Rails API (app/services holds the business logic)
mobile/             Expo / React Native app (src/app = screens, src/api = client & hooks)
infra/k8s/          Kustomize base + overlays (local, staging, production)
docs/               Architecture, ADRs, runbooks, API reference
.github/            CI/CD workflows, Copilot instructions
docker-compose.yml  PostgreSQL + Redis + API + worker
```

## Getting started

### Option A — Docker Compose
```bash
docker compose up --build -d
docker compose exec api bin/rails db:seed
curl localhost:3000/readyz
```

### Option B — local Ruby
Requires Ruby 3.3, PostgreSQL 16 and Redis 7 running locally.
```bash
cd backend
bundle install
bin/rails db:prepare db:seed
bin/rails server                      # API on :3000
bundle exec sidekiq -q default -q low  # in another terminal
```

Demo accounts: `demo@roadlink.dev` / `password123` and `admin@roadlink.dev` / `password123` (admin).
Seeded routes: Paris ⇄ Lyon, Lyon → Marseille, Paris → Berlin, Berlin → Munich → Milan,
Barcelona ⇄ Madrid, Berlin → Warsaw, Paris → Barcelona, for the next 14 days.

### Mobile app
```bash
cd mobile
npm install
cp .env.example .env    # set EXPO_PUBLIC_API_URL (Android emulator: http://10.0.2.2:3000)
npx expo start          # press i (iOS simulator), a (Android) or scan the QR code
```

### Kubernetes (local cluster with kind)
```bash
docker build -t roadlink-api:local backend
kind create cluster --name roadlink
kind load docker-image roadlink-api:local --name roadlink
kubectl apply -k infra/k8s/overlays/local
kubectl -n roadlink wait --for=condition=complete job/roadlink-migrate --timeout=180s
kubectl -n roadlink port-forward svc/roadlink-api 3000:80
```

## Tests and checks

```bash
cd backend && bundle exec rspec && bundle exec rubocop && bundle exec brakeman -q
cd mobile && npm run typecheck && npm run lint && npm test
kustomize build infra/k8s/overlays/production | kubeconform -strict -summary
```

All of these run in CI on every pull request ([.github/workflows/ci.yml](.github/workflows/ci.yml)).
