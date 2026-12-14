# Architecture

```mermaid
flowchart LR
  subgraph Clients
    M[React Native app<br/>iOS / Android]
    W[Website]
  end

  subgraph K8s[Kubernetes cluster]
    I[Ingress nginx<br/>TLS]
    A[Rails API pods<br/>Puma · HPA 2-10]
    S[Sidekiq workers]
    C[CronJob<br/>expire stale bookings]
    J[Migration Job]
  end

  PG[(PostgreSQL<br/>source of truth)]
  R[(Redis<br/>cache · seat holds · jobs · rate limits)]
  CA[Group Common API<br/>partner inventory]

  M -- JSON / JWT --> I
  W -- JSON / JWT --> I
  I --> A
  A --> PG
  A --> R
  S --> PG
  S --> R
  C --> PG
  J --> PG
  A -- "Inventory::Gateway<br/>(feature-flagged)" --> CA
  S -- shadow reads --> CA
```

## Backend layers (`backend/app`)

| Layer | Responsibility |
|-------|----------------|
| `controllers/api/v1` | HTTP only: params, auth, one service call, serializer |
| `services/bookings` | Booking lifecycle: `Create` → `Confirm` → `Cancel` / `Expire` |
| `services/inventory` | Who owns the seats: `LegacyProvider`, `CommonApiProvider`, `Gateway` |
| `services/inventory/common_api` | HTTP `Client` + `Mapper` (anti-corruption layer) |
| `services/search` | Trip search with Redis-cached timetable + live availability |
| `services/seat_hold.rb` | Atomic multi-seat holds in Redis (Lua) |
| `services/circuit_breaker.rb` | Shared (Redis) breaker for upstream calls |
| `jobs` | Expiry, notifications, shadow comparisons (Sidekiq) |
| `serializers` | Public JSON contract shared by the web and mobile clients |

## Booking state machine

```mermaid
stateDiagram-v2
  [*] --> pending: POST /bookings (seats held 15 min)
  pending --> confirmed: POST /confirm (payment OK + inventory reserved)
  pending --> expired: ExpireBookingJob / CronJob
  pending --> cancelled: POST /cancel
  confirmed --> cancelled: POST /cancel (refund if > 24h before departure)
```

## Key design decisions

- [ADR 0001 — Preventing double bookings](adr/0001-seat-locking.md)
- [ADR 0002 — Migrating to the group Common API](adr/0002-common-api-migration.md)
- [ADR 0003 — Deploying on Kubernetes](adr/0003-kubernetes-deployment.md)
