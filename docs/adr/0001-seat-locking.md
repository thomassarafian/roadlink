# ADR 0001 — Preventing double bookings

**Status:** accepted

## Context
Several customers (web + mobile, several countries) can pick the same seat at the same
moment. Payment takes 30 s to several minutes. We must never sell a seat twice, and
the seat map must reflect seats that are "being paid for".

## Decision
Two layers:

1. **Redis seat hold** (`SeatHold`): a Lua script checks and sets every requested seat
   in one atomic operation, with a 15 min TTL and the booking reference as owner.
   All-or-nothing: if one seat is taken, none are held.
2. **PostgreSQL partial unique index** `passengers(trip_id, seat_number) WHERE active`:
   the final guarantee. If Redis is flushed or a hold expires mid-request, the insert
   fails with `RecordNotUnique` and the API answers `409 seats_unavailable`.

Unpaid bookings are expired by a Sidekiq job scheduled at creation, plus a CronJob
safety net every 5 minutes (in case jobs are lost).

## Consequences
- Fast rejection under contention without database row locks.
- Redis can be flushed during an incident without corrupting data.
- `Idempotency-Key` on `POST /bookings` makes mobile retries on flaky networks safe.
