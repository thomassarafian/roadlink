# Roadlink : texte pour le CV / LinkedIn

## Titre court
**Roadlink** : plateforme de réservation de bus multi-pays (projet personnel, open source)
Ruby on Rails 8 · React Native (Expo) · PostgreSQL · Redis · Sidekiq · Kubernetes · GitHub Actions

## Description (3 à 5 lignes)
Conception et développement d'une plateforme complète de réservation de voyages en bus
sur plusieurs marchés européens : API Rails partagée entre le site web et une application
mobile React Native (iOS/Android), déployée sur Kubernetes. Le projet couvre le *build*
(fonctionnalités) et le *run* (fiabilité, incidents, migration d'API).

## Réalisations
- **API Ruby on Rails 8** : recherche de trajets, plan de sièges en temps réel, réservation
  en deux temps (blocage 15 min puis paiement), annulation avec règle de remboursement,
  authentification JWT, erreurs localisées (fr/en/de/es), back-office de feature flags.
- **Zéro double réservation** : verrous de sièges atomiques dans Redis (script Lua) et index
  unique partiel PostgreSQL ; idempotence (`Idempotency-Key`) pour les réseaux mobiles instables.
- **Migration vers une API commune de groupe** : couche anti-corruption, déploiement progressif
  par marché et par pourcentage (feature flags), *shadow reads*, circuit breaker partagé
  via Redis, remboursement automatique en cas d'échec.
- **Application React Native (Expo, TypeScript)** : recherche, sélection des sièges, paiement
  avec compte à rebours, mes voyages ; TanStack Query, stockage sécurisé du token, i18n,
  horaires affichés dans le fuseau de la gare.
- **Kubernetes** : manifests Kustomize (local/staging/production), sondes liveness/readiness,
  HPA, PDB, Job de migration, CronJob, NetworkPolicy, conteneurs non-root en lecture seule.
- **Qualité et run** : 57 specs RSpec + 14 tests Jest, CI GitHub Actions (tests, RuboCop,
  ESLint, Brakeman, validation kubeconform, build d'image), logs JSON avec `request_id`,
  runbook d'incidents de production, ADR.
- **IA dans le développement** : instructions GitHub Copilot versionnées
  (`.github/copilot-instructions.md`) qui encadrent les conventions du projet.

## Version anglaise (one-liner)
*Roadlink: multi-market bus booking platform. Rails 8 API shared by a React Native app,
PostgreSQL/Redis, Sidekiq, Kubernetes. Double-booking prevention, idempotent APIs,
feature-flagged migration to a group-wide API with circuit breaker and shadow reads, CI/CD.*
