# ADR 0003 — Deploying on Kubernetes

**Status:** accepted

- One image, two workloads: `roadlink-api` (Puma) and `roadlink-worker` (Sidekiq).
- Migrations run in a dedicated **Job** before rollout (`SKIP_DB_PREPARE=true` on pods),
  so replicas never race on a migration. Migrations must be backward compatible
  (expand → migrate → contract) because old and new pods run side by side.
- Probes: `/healthz` (liveness, no dependency checks to avoid restart storms) and
  `/readyz` (readiness: PostgreSQL + Redis).
- Zero-downtime rollouts: `maxUnavailable: 0`, `preStop` sleep, PodDisruptionBudget,
  HPA on CPU, topology spread across zones.
- Hardening: non-root, read-only root filesystem, dropped capabilities, `restricted`
  Pod Security, NetworkPolicy limiting ingress to the ingress controller.
- Kustomize overlays: `local` (kind, in-cluster Postgres/Redis), `staging`, `production`
  (managed PostgreSQL/Redis, secrets created outside git).
