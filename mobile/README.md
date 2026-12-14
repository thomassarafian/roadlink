# Roadlink mobile (Expo / React Native)

```bash
npm install
cp .env.example .env   # EXPO_PUBLIC_API_URL
npx expo start
npm run typecheck && npm run lint && npm test
```

- `src/app/` — screens (Expo Router): search, results, seat selection, booking/payment, my trips, account, login
- `src/api/` — typed fetch client (JWT, `Accept-Language`, `Idempotency-Key`, error envelope) and TanStack Query hooks
- `src/components/` — `SeatMap`, `TripCard`, `StationField` (autocomplete), `Countdown`, …
- `src/i18n/` — type-safe translations (en, fr)
