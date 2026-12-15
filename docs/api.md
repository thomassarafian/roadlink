# API reference (v1)

Base URL: `http://localhost:3000`. JSON everywhere. Auth: `Authorization: Bearer <JWT>`.
Errors: `{ "error": { "code", "message", "details", "request_id" } }`, with `message`
localized via `Accept-Language` (en, fr, de, es).

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/healthz` | – | Liveness probe |
| GET | `/readyz` | – | Readiness probe (PostgreSQL + Redis) |
| POST | `/api/v1/auth/signup` | – | `{ user: { email, password, full_name, locale } }` → `{ token, user }` |
| POST | `/api/v1/auth/login` | – | `{ email, password }` → `{ token, user }` (rate limited per IP and per account) |
| POST | `/api/v1/auth/logout` | ✔ | Revokes **all** the user's tokens, on every device → 204 |
| GET | `/api/v1/me` | ✔ | Current user |
| GET | `/api/v1/stations?q=lyon` | – | Station autocomplete |
| GET | `/api/v1/trips/search?origin=PARBER&destination=LYSPD&date=2027-01-15&passengers=2&sort=price` | – | Trips for a day (`sort`: departure, price, duration) |
| GET | `/api/v1/trips/:id` | – | Trip with `seat_map` (`available` / `held` / `booked`) |
| POST | `/api/v1/bookings` | ✔ | `{ trip_id, passengers: [{ full_name, seat_number }] }`, header `Idempotency-Key` |
| GET | `/api/v1/bookings` | ✔ | My bookings (`?status=confirmed`) |
| GET | `/api/v1/bookings/:reference` | ✔ | Booking details |
| POST | `/api/v1/bookings/:reference/confirm` | ✔ | `{ payment_token }` (`tok_visa` OK, `tok_declined` → 402) |
| POST | `/api/v1/bookings/:reference/cancel` | ✔ | Cancel (refund if > 24h before departure) |
| GET | `/api/v1/admin/feature_flags` | admin | List flags |
| PATCH | `/api/v1/admin/feature_flags/:key` | admin | `{ feature_flag: { enabled, rollout_percentage, allowed_markets } }` |

## Example session

```bash
TOKEN=$(curl -s -X POST localhost:3000/api/v1/auth/login -H 'Content-Type: application/json' \
  -d '{"email":"demo@roadlink.dev","password":"password123"}' | jq -r .token)

curl -s "localhost:3000/api/v1/trips/search?origin=PARBER&destination=LYSPD&date=$(date -d tomorrow +%F)" | jq '.data[0]'

curl -s -X POST localhost:3000/api/v1/bookings -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: application/json' -H "Idempotency-Key: $(uuidgen)" \
  -d '{"trip_id": 1, "passengers": [{"full_name": "Ana Silva", "seat_number": "3B"}]}'
```
