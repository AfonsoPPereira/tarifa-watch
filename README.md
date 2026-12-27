# Tarifa Watch

> **Status: work in progress.** The project is at the setup stage. No features are available yet.

Tarifa Watch will tell households in mainland Portugal **when it is worth switching electricity supplier**, instead of making them check a comparison site.

## Planned for the first version

- Home profile: contracted power, yearly consumption, tariff type
- The 5 cheapest offers by estimated yearly cost, with a breakdown
- Email alert when switching would save more than an amount you choose
- Daily import of the offers published by ERSE, the Portuguese energy regulator

## Stack

| Part | Technology | Status |
|---|---|---|
| Web | React, TypeScript, Vite | Scaffolded |
| API | Ruby on Rails, PostgreSQL | Next |
| Quality | RSpec, Vitest, GitHub Actions | Planned |

## Run it locally

Requires Node.js.

```bash
cd web
npm install
npm run dev
```

## Roadmap

1. Project foundation: Rails API, Docker Compose, CI
2. ERSE data import
3. Yearly cost calculation, checked against the ERSE simulator
4. Ranking screen and first public demo
5. Accounts, alerts and email
6. Installable app (PWA)

The full plan is in [docs/PLAN.md](docs/PLAN.md).

## Data

Offers come from [ERSE's price simulator](https://simuladorprecos.erse.pt/). Results will be estimates: always confirm the conditions with the supplier. This project is not affiliated with ERSE.
