# Tarifa Watch: project plan

> Working name. Tells a household in mainland Portugal **when it is worth switching electricity supplier**, instead of making them check a comparison site.

## 1. Scope

**MVP user story:** I describe my home and my current contract. I see the 5 cheapest offers by yearly cost. I get an email when switching would save me more than the amount I chose.

| In the MVP | Later | Out |
|---|---|---|
| Home profile (contracted power, yearly kWh, flat or two-period tariff) | Price history charts | Switching supplier on the user's behalf |
| Current contract (picked from the list or typed in) | Web push notifications | Gas and dual offers |
| Top 5 with cost breakdown | Several homes per user | Azores and Madeira |
| Email alert with a savings threshold | Smart-meter file import | Business customers |
| Daily data import | Indexed offers, three-period tariff, social tariff | |

ERSE's own simulator already compares offers and reads invoices with AI. The difference here is **monitoring over time**: history, alerts, and an explanation of what changed.

## 2. Data source

ERSE, the Portuguese energy regulator, publishes its offers as CSV.

- Simulator and CSV link: https://simuladorprecos.erse.pt/
- Column descriptions (xlsx): https://www.erse.pt/media/mr4puo2e/metadata.xlsx
- Simulator manual, June 2026: https://www.erse.pt/media/5cen41xv/manual-simulador_jun26.pdf
- VAT on electricity bills: https://www.erse.pt/media/tcsfm4n2/ersexplica_iva-fatura_2025.pdf

Format, checked against the file published on 27 December 2026 (868 offers, 16,122 price rows):

- The current zip path is the `csvPath` value in `https://simuladorprecos.erse.pt/config/Settings.json`. It contains spaces.
- The zip holds `CondComerciais.csv` (conditions) and `Precos_ELEGN.csv` (prices), linked by `COD_Proposta`.
- UTF-8 with BOM, CRLF, `;` separator, decimal comma, backslashes in the zip's internal paths.
- Fields are not quoted. Quotation marks are plain text, so standard CSV parsing fails.
- Small numbers can use scientific notation (`2E-05`).
- Offers have start and end dates. An empty end date means open-ended. The start date can be empty too.
- The energy columns change meaning with the tariff type: the first is flat, peak or "fora de vazio".
- One price row can hold electricity and gas prices side by side. `Escalao` is the gas tier and says nothing about electricity.
- Some price rows are zero or empty: the supplier does not sell that combination. Read as real prices, zeros would top the ranking.
- Regulated gas prices (`CUR...`) have no matching offer.
- `FiltroNovosClientes` says that the **discount** is only for new customers, not that the offer is.
- Suppliers appear only as a code (`EDPC`, `END`). There is no display name.

**Open question:** no reuse terms were found. Email ERSE before the public launch, credit the source in the UI, and download at most once a day.

## 3. Cost calculation

A pure Ruby object with no database access: `Tariffs::YearlyCost.call(profile:, price:, rules:)`.

```
energy  = sum(kWh per period * price per kWh)
power   = daily power price * 365
excise  = total kWh * 0.001
media   = 2.85 * 12                 (audiovisual contribution, none below 400 kWh per year)
total   = energy + power + excise + media + mandatory services - discounts + VAT
```

VAT rules from the June 2026 manual:

| Component | VAT |
|---|---|
| General rule | 23% |
| First 200 kWh per 30 days, contracted power up to 6.9 kVA | 6% |
| Fixed term of the network access tariff, up to 3.45 kVA | 6% |
| Audiovisual contribution | 6% |

Notes:

- Rates live in a dated `tax_rules` table, because they change by law.
- The 6% power rule applies only to the network access part, so that regulated value has to be stored too.
- The 200 kWh are split between periods in proportion to their consumption (ERSE VAT document).
- Excise pays 23%.
- The simulator leaves out the DGEG fee (about EUR 1 per year, the same for every offer), and so does this app.
- Fixed discounts and mandatory services include VAT. Percentage discounts do not: 23% is added on power, and the energy VAT mix on energy.
- `db/seeds.rb` holds the values and their sources. Network access prices change every January.
- Large families and social tariff users have different rules. Leave them out of the MVP and **say so in the UI**.
- Use `BigDecimal`, never floats.

**Acceptance test:** choose 6 profiles, run them by hand in the ERSE simulator, save the results as fixtures, and match them to within EUR 1 per year. Document any difference that remains.

**Result, 27 December 2026:** the 6 profiles match for the regulated tariff and for the offers checked in the specs. Remaining difference: the simulator seems to count the discount per kWh twice. Only two Endesa offers are clearly affected, by up to EUR 5 per year. The app counts it once.

## 4. Architecture

- **API:** Rails (API mode), PostgreSQL, Solid Queue for jobs, RSpec
- **Web:** React, TypeScript, Vite, TanStack Query, Vitest (Jest-compatible API)
- **Mobile and desktop:** installable PWA first, without a service worker: browsers no longer need one to install an app, and every screen needs current prices. Offline use or web push would need one. Capacitor or Tauri only if a native feature is needed
- **Delivery:** monorepo (`/api`, `/web`), Docker Compose, GitHub Actions

```
Daily job -> download -> validate -> import in one transaction
          -> recalculate homes -> create alerts -> send email
```

### Data model

| Table | Main columns |
|---|---|
| `users` | email, password_digest |
| `sessions` | user_id |
| `homes` | user_id, contracted_power_kva, tariff_type, yearly_kwh, yearly_kwh_peak, yearly_kwh_off_peak |
| `contracts` | home_id (unique), offer_id (optional), prices, mandatory services, discounts |
| `suppliers` | code, name |
| `offers` | supplier_id, external_code (unique), name, indexed, new_customer_discount, starts_on, ends_on, mandatory services, discounts |
| `offer_prices` | offer_id, contracted_power_kva, tariff_type, power_per_day, energy prices, valid_from, valid_to |
| `import_runs` | status, checksum, row counts, error, started_at, finished_at |
| `tax_rules` | kind, value, valid_from, valid_to |
| `alert_rules` | home_id (unique), min_yearly_saving, active |
| `alerts` | home_id, offer_id, yearly_saving, sent_at |

`offer_prices` is never overwritten. A price change closes the old row and opens a new one, which gives price history for free.

`valid_to` is exclusive, and null while the price is current. Offers that leave the file are kept without current prices.

Only electricity offers open to households are stored: 288 of the 868 offers on 27 December 2026. Gas, dual and business-only offers are left out.

### Endpoints

```
POST   /api/user                    sign up
GET    /api/session                 POST   /api/session    DELETE /api/session
GET    /api/homes                   POST   /api/homes      PATCH  /api/homes/:id
PUT    /api/homes/:id/contract      DELETE /api/homes/:id/contract
GET    /api/homes/:id/ranking       top 5 with the saving over the contract
GET    /api/ranking                 top 5, breakdown, data date (no account)
GET    /api/offers?contracted_power_kva=&tariff_type=
PUT    /api/homes/:id/alert_rule    minimum saving, on or off
GET    /api/homes/:id/alerts        last 20 alerts sent
```

The ranking keeps the best offer of each supplier, leaves out indexed offers, and compares flat and two-period prices for two-period homes. It includes discounts for new customers and offers with joining restrictions, and flags both.

A contract keeps a copy of its prices, even when picked from an offer, so later changes to the offer do not alter it. Changing the power or tariff type of a home removes the contract, because its prices no longer apply.

Every home with a contract and an active rule is checked after the daily import, in a job of its own. The email announces the cheapest offer in the ranking that the home does not already have. An offer is announced again only when it saves at least EUR 10 more than in its last alert, or after the contract changes. The alert is recorded only if the mail server accepts the email; otherwise the job tries again.

`alert_rules.frequency` was dropped: an offer is not announced twice, so a weekly option would only delay the news.

The interface shows one home per user. `homes.name` waits for several homes, and `contracts.started_on` for a feature that uses it.

### Decisions worth explaining in the README

1. **Bad files never replace good data.** Missing columns, zero offers or absurd prices fail the run and keep the last valid import.
2. **Imports are idempotent.** Same checksum, no work.
3. **No alert spam.** Do not repeat an alert unless the offer changes or the saving grows by EUR 10. Each offer is compared with its own last alert, so two offers that take turns as the cheapest are announced once each.
4. **Users see how old the data is.** The ranking always shows the import date.

## 5. Screens

1. **Try it:** home profile form and top 5, without an account
2. **Offer detail:** cost breakdown and conditions
3. **My home:** current contract, possible saving, alert settings
4. **Alerts:** what was sent and why
5. **Sign up and log in**

## 6. Work plan

One pull request per row. Assumes about one per week with a few hours available, so roughly 3 months to the public launch.

| PR | Content | Done when |
|---|---|---|
| 1 | Repo, Docker Compose, CI, health check | CI is green on an empty app |
| 2 | Download and parse the ERSE file | A small fixture parses, and a broken file fails clearly |
| 3 | Offers schema and idempotent import | Running it twice changes nothing |
| 4 | `YearlyCost` and tax rules | The 6 ERSE reference profiles match |
| 5 | Ranking endpoint | Returns top 5 with a breakdown |
| 6 | Profile form and ranking screen | Works on a phone without an account |
| 7 | **First public demo** | URL works, daily import runs |
| 8 | Accounts, homes, current contract | A user sees only their own homes |
| 9 | Alert rules and email | Threshold respected, no duplicates |
| 10 | PWA, accessibility, end-to-end test | Installs on phone and desktop |
| 11 | README, screenshots, licence, seed data | A stranger can run it in 10 minutes |

**Stop and add it to the CV after PR 11.** Next candidates: price history, web push, smart-meter import.

## 7. Working with Claude Code

Keep this file at `docs/PLAN.md` and start each session with one PR only:

> Read docs/PLAN.md. Implement PR 2 only. Write the specs first, using a small fixture. Do not start PR 3. List any assumption about the ERSE format that the real file contradicts.

Review every diff before you commit. In an interview you will be asked to explain it.

## 8. Before going public

- [ ] No secrets in the Git history (`master.key`, `.env`, SMTP credentials)
- [ ] Commits use a personal email
- [ ] ERSE contacted about reuse, source credited
- [ ] "Estimates only, confirm with the supplier" visible in the UI
- [ ] Email addresses confirmed before alerts are sent: today anyone can sign up with somebody else's
- [ ] Short privacy note and account deletion, since consumption data is personal
- [ ] Employer's rules on personal projects checked
