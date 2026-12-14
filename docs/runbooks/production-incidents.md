# Runbook — production incidents

Every API error carries a `request_id` (also in the `X-Request-Id` header). Ask
support for it: it is the fastest way to find the matching JSON log lines.

```bash
kubectl -n roadlink logs -l app.kubernetes.io/name=roadlink-api --since=30m | grep <request_id>
```

## 1. Readiness failing / pods not Ready
```bash
kubectl -n roadlink get pods
kubectl -n roadlink describe pod <pod>          # events, probe failures, OOMKilled?
kubectl -n roadlink exec deploy/roadlink-api -- curl -s localhost:3000/readyz
```
`/readyz` returns `{"checks":{"database":false|true,"redis":false|true}}`:
check the managed PostgreSQL / Redis status before restarting anything.

## 2. Common API errors (`inventory_unavailable`, 503 on confirm)
- Logs: `event=circuit_open circuit=common_api`, `event=inventory_reserve_failed`.
- Customers were **not charged** (automatic refund). Seat maps fall back to legacy data.
- Mitigation: lower the rollout without a deploy:
  ```bash
  curl -X PATCH https://api.roadlink.dev/api/v1/admin/feature_flags/common_api_inventory \
    -H "Authorization: Bearer $ADMIN_TOKEN" -H 'Content-Type: application/json' \
    -d '{"feature_flag":{"enabled":false}}'
  ```
- Contact the Common API team with timestamps and our `Idempotency-Key` (`roadlink-<booking reference>`).

## 3. "Seat already taken" complaints
- Expected under contention: the API answers `409 seats_unavailable` with the seats.
- Check for real double bookings (must return 0 rows; enforced by a unique index):
  ```sql
  SELECT trip_id, seat_number, count(*) FROM passengers WHERE active GROUP BY 1, 2 HAVING count(*) > 1;
  ```

## 4. Pending bookings not expiring / seats stuck "held"
- Sidekiq backlog? `kubectl -n roadlink logs deploy/roadlink-worker`
- Run the safety net by hand:
  ```bash
  kubectl -n roadlink create job --from=cronjob/roadlink-expire-bookings expire-manual-$(date +%s)
  ```
- Redis holds have a TTL: they free themselves after 15 minutes at most.

## 5. Bad deploy
```bash
kubectl -n roadlink rollout undo deployment/roadlink-api
kubectl -n roadlink rollout undo deployment/roadlink-worker
```
Migrations are backward compatible, so rolling back the code does not require rolling back the schema.

## After the incident
Write a short blameless post-mortem: timeline, impact (bookings, markets), root cause,
what made detection slow, follow-up actions with owners.
