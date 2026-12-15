# Roadlink API (Rails 8)

See the [root README](../README.md) for setup and [docs/](../docs) for architecture.

```bash
bundle exec rspec                 # tests (needs PostgreSQL + Redis; Redis db 15 is flushed)
bundle exec rubocop               # style
bundle exec brakeman -q           # security
bin/rails bookings:expire_stale   # what the Kubernetes CronJob runs
```

Environment variables: `DATABASE_URL` (or `DATABASE_HOST/USER/PASSWORD`), `REDIS_URL`,
`SECRET_KEY_BASE`, `JWT_SECRET` (optional), `COMMON_API_URL`, `COMMON_API_TOKEN`,
`CORS_ORIGINS`, `ALLOWED_HOSTS` (accepted Host headers, all if empty),
`SEED_DEMO_USERS` (creates the public demo accounts outside dev/test), `RAILS_FORCE_SSL`, `SKIP_DB_PREPARE`.
