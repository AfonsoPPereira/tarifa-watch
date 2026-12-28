# Tarifa Watch

> **Status: work in progress.** You can see the 5 cheapest offers for a home, create an account, compare them with your current contract, and get an email when switching saves at least the amount you choose.

Tarifa Watch will tell households in mainland Portugal **when it is worth switching electricity supplier**, instead of making them check a comparison site.

## Planned for the first version

- Home profile: contracted power, yearly consumption, tariff type
- The 5 cheapest offers by estimated yearly cost, with a breakdown
- Email alert when switching would save more than an amount you choose
- Daily import of the offers published by ERSE, the Portuguese energy regulator

## Stack

| Part | Technology | Status |
|---|---|---|
| Web | React, TypeScript, Vite, TanStack Query | Home form, ranking, accounts, current contract and alert settings, in European Portuguese |
| API | Ruby on Rails, PostgreSQL | Health check, ERSE offers import (scheduled daily in production), yearly cost calculation checked against the ERSE simulator, top 5 ranking, accounts, homes and contracts, savings alerts by email |
| Quality | RSpec, GitHub Actions | Set up |
| Web tests | Vitest | Set up |

## Run it locally

Requires Docker.

```bash
docker compose up --build
```

- Web: http://localhost:5173
- API health check: http://localhost:3000/health
- Emails: http://localhost:8025. Nothing leaves your computer: [Mailpit](https://mailpit.axllent.org) catches every email

Load the tax rules. Run this again after pulling changes to `api/db/seeds.rb`:

```bash
docker compose exec api bin/rails db:seed
```

Import the current offers from ERSE. This contacts ERSE at most once a day; pass a path to import a zip you already have:

```bash
docker compose exec api bin/rails erse:import
docker compose exec api bin/rails "erse:import[tmp/offers.zip]"
```

Send the savings alerts that are due. In production this happens after the daily import:

```bash
docker compose exec api bin/rails alerts:send
```

Get the 5 cheapest offers for a home:

```bash
curl "http://localhost:3000/api/ranking?contracted_power_kva=6.9&tariff_type=flat&yearly_kwh=5000"
curl "http://localhost:3000/api/ranking?contracted_power_kva=6.9&tariff_type=two_period&yearly_kwh_peak=3000&yearly_kwh_off_peak=2000"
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

Run the end-to-end tests. They build the production image, start it on port 3100 with throwaway data and test it in Chromium, from an anonymous ranking to the alert email. They need Node.js 26 on your computer:

```bash
cd web
npm install
npx playwright install chromium # once
npm run e2e
```

To run the API or the web app outside Docker, start only the database with `docker compose up -d db`, then use `bin/rails server` in `api/` (Ruby 4.0.10) or `npm install && npm run dev` in `web/` (Node.js 26).

## Production

One container serves the web app and the API, and imports the offers every day. It needs PostgreSQL and two variables:

| Variable | Value |
|---|---|
| `DATABASE_URL` | PostgreSQL connection string |
| `SECRET_KEY_BASE` | Output of `openssl rand -hex 64` |

Alerts also need a mail server. Without one the app works, but no alert is sent:

| Variable | Value |
|---|---|
| `SMTP_ADDRESS`, `SMTP_PORT` | Mail server, usually on port 587 |
| `SMTP_USERNAME`, `SMTP_PASSWORD` | Credentials. When set, the connection must support STARTTLS |
| `MAIL_FROM` | Sender, such as `Tarifa Watch <alerts@your-domain>` |
| `APP_URL` | Public address of the app, for the link in the email |

```bash
docker build -t tarifa-watch .
docker run -p 3000:3000 -e DATABASE_URL=... -e SECRET_KEY_BASE=... tarifa-watch
```

It prepares the database when it starts, listens on `PORT` (3000 by default) and expects a proxy that provides HTTPS. The host must keep it running all day: a container that sleeps misses the import.

### Install as an app

Once the app has an HTTPS address, Chrome and Edge offer to install it on phones and computers. In Safari, use "Add to Home Screen" or "Add to Dock". On your own computer, http://localhost:5173 can be installed too. The app needs an internet connection.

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
