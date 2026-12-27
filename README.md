# Tarifa Watch

> **Status: work in progress.** You can describe a home and see its 5 cheapest offers. Accounts and alerts do not exist yet.

Tarifa Watch will tell households in mainland Portugal **when it is worth switching electricity supplier**, instead of making them check a comparison site.

## Planned for the first version

- Home profile: contracted power, yearly consumption, tariff type
- The 5 cheapest offers by estimated yearly cost, with a breakdown
- Email alert when switching would save more than an amount you choose
- Daily import of the offers published by ERSE, the Portuguese energy regulator

## Stack

| Part | Technology | Status |
|---|---|---|
| Web | React, TypeScript, Vite, TanStack Query | Home form and ranking screen, in European Portuguese |
| API | Ruby on Rails, PostgreSQL | Health check, ERSE offers import (run by hand, not scheduled yet), yearly cost calculation checked against the ERSE simulator, top 5 ranking endpoint |
| Quality | RSpec, GitHub Actions | Set up |
| Web tests | Vitest | Set up |

## Run it locally

Requires Docker.

```bash
docker compose up --build
```

- Web: http://localhost:5173
- API health check: http://localhost:3000/health

Load the tax rules. Run this again after pulling changes to `api/db/seeds.rb`:

```bash
docker compose exec api bin/rails db:seed
```

Import the current offers from ERSE. This contacts ERSE at most once a day; pass a path to import a zip you already have:

```bash
docker compose exec api bin/rails erse:import
docker compose exec api bin/rails "erse:import[tmp/offers.zip]"
```

Get the 5 cheapest offers for a home:

```bash
curl "http://localhost:3000/ranking?contracted_power_kva=6.9&tariff_type=flat&yearly_kwh=5000"
curl "http://localhost:3000/ranking?contracted_power_kva=6.9&tariff_type=two_period&yearly_kwh_peak=3000&yearly_kwh_off_peak=2000"
```

Run the API checks:

```bash
docker compose exec api bundle exec rspec
docker compose exec api bin/rubocop
```

Run the web checks:

```bash
docker compose exec web npm test
docker compose exec web npm run lint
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
