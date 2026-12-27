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
| API | Ruby on Rails, PostgreSQL | Health check, ERSE file download and parsing (not scheduled or stored yet) |
| Quality | RSpec, GitHub Actions | Set up |
| Web tests | Vitest | Planned |

## Run it locally

Requires Docker.

```bash
docker compose up --build
```

- Web: http://localhost:5173
- API health check: http://localhost:3000/health

Run the API checks:

```bash
docker compose exec api bundle exec rspec
docker compose exec api bin/rubocop
```

To run the API or the web app outside Docker, start only the database with `docker compose up -d db`, then use `bin/rails server` in `api/` (Ruby 4.0.10) or `npm install && npm run dev` in `web/` (Node.js 26).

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
