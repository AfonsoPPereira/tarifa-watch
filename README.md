# Tarifa Watch

[![CI](https://github.com/AfonsoPPereira/tarifa-watch/actions/workflows/ci.yml/badge.svg)](https://github.com/AfonsoPPereira/tarifa-watch/actions/workflows/ci.yml)

Tells households in mainland Portugal **when it is worth switching electricity supplier**. Comparison sites answer the question on the day you ask. Tarifa Watch checks the published offers every day and emails you when switching saves at least the amount you choose.

| The 5 cheapest offers | Your contract and alerts | The email |
|---|---|---|
| ![Ranking of offers by yearly cost](docs/images/ranking.png) | ![Current contract and alert settings](docs/images/home.png) | ![Email that announces a saving](docs/images/email.png) |

The screenshots show invented offers. The interface is in European Portuguese.

## What it does

- Ranks offers by estimated yearly cost, with taxes and a breakdown, without an account
- Compares them with your current contract, picked from the list or typed from the invoice
- Emails you when an offer saves enough, and does not repeat itself
- Imports the offers that ERSE, the Portuguese energy regulator, publishes every day
- Installs on phones and computers

Not included: gas, solar panels, businesses, three-period tariffs and the islands.

## Try it

You need Docker, and ports 1025, 3000, 5173, 5432 and 8025 free.

```bash
git clone https://github.com/AfonsoPPereira/tarifa-watch.git
cd tarifa-watch
docker compose up --build --detach --wait
docker compose exec api bin/rails demo:load
```

Open http://localhost:5173. The page can take a minute to answer the first time, while npm installs its packages. Try it without an account, or log in as `demo@example.com` with the password `tarifa-watch-demo`.

The demo account has a contract and an alert that is due. Send it, then read it at http://localhost:8025, where [Mailpit](https://mailpit.axllent.org) catches every email:

```bash
docker compose exec api bin/rails alerts:send
```

`demo:load` only fills an empty database. To start again, `docker compose down --volumes` deletes all local data.

### Use the real offers

```bash
docker compose exec api bin/rails erse:import
```

This downloads the current file from ERSE, at most once a day, and withdraws the invented offers. To import a zip that you already have, copy it to `api/tmp/` and pass its path: `bin/rails "erse:import[tmp/offers.zip]"`.

## How it works

```mermaid
flowchart LR
  ERSE[ERSE file] -->|daily job| Import[Check and import]
  Import --> DB[(PostgreSQL)]
  DB --> Cost[Yearly cost and ranking]
  Cost --> API[Rails API]
  API --> Web[React app]
  Cost -->|one job per home| Email[Alert email]
```

| Part | Technology |
|---|---|
| API and jobs | Ruby on Rails, PostgreSQL, Solid Queue |
| Web | React, TypeScript, Vite, TanStack Query |
| Tests | RSpec, Vitest, Playwright with axe |
| Delivery | Docker, GitHub Actions |

### Decisions

- **Bad files never replace good data.** Missing columns, no offers or absurd prices fail the import, and the last valid one stays. Each import is one transaction.
- **Imports are idempotent.** The same file changes nothing. A price change closes the old row and opens a new one, so the price history is kept.
- **Costs are checked against the regulator.** Six home profiles were run by hand in ERSE's simulator and saved as test fixtures. The regulated tariff and the offers checked match to within EUR 1 per year. One difference is known: the simulator seems to count a per-kWh discount twice, which affects two offers by up to EUR 5 per year.
- **Money is never a float.** Prices are decimals in the database and in Ruby, and strings in JSON. Tax rates are records with dates, because they change.
- **No alert spam.** An offer is announced again only when it saves at least EUR 10 more than last time, or after the contract changes. An alert is recorded only if the mail server accepts the email.
- **One container in production.** Rails serves the web app and runs the jobs, and PostgreSQL holds the queue. There is no Redis, no CORS and no second service to deploy.
- **Sessions are cookies, not tokens in the browser's storage.** They are signed, `HttpOnly` and `SameSite=Strict`, and stored in the database so that logging out ends them.

[docs/PLAN.md](docs/PLAN.md) has the data model, the format of the ERSE file and the full reasoning.

### Known limits

- Email addresses are not confirmed, and accounts cannot be deleted from the interface.
- Indexed offers are left out of the ranking, because their price changes with the market.
- The alert email has not been tested with a real mail provider, nor the installed app on a physical phone.

## Development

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

## Data and licence

Offers come from [ERSE's price simulator](https://simuladorprecos.erse.pt/). Results are estimates: always confirm the conditions with the supplier. This project is not affiliated with ERSE.

The code is available under the [MIT licence](LICENSE). It does not cover ERSE's data.
