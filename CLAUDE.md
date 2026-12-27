# Tarifa Watch: instructions for Claude Code

Tells households in mainland Portugal when it is worth switching electricity supplier.
This is a public portfolio project by a senior full-stack engineer. Code quality and a clear history matter.

Read `docs/PLAN.md` before any work. It is the source of truth for scope, data model and PR order.

## Structure

- `api/`: Ruby on Rails (API mode), PostgreSQL, Solid Queue, RSpec
- `web/`: React, TypeScript, Vite, Vitest
- One repository. `api/` must not contain its own `.git`

## Working rules

- Work on **one PR from the plan at a time**, on its own branch. Never commit to `main`.
- Check the real state of the repository first. Do not assume that earlier steps are done.
- Write tests with the code, and run tests and linters before saying a step is done.
- Small commits with conventional messages (`feat:`, `fix:`, `chore:`, `test:`, `docs:`).
- Show the diff and ask before you commit, push or open a pull request.
- Code, comments, commits and docs in English. Talk to the author in European Portuguese.
- Explain non-obvious decisions briefly. The author must be able to defend them in an interview.
- Update `README.md` when setup or status changes. Never describe unfinished features as done.

## Domain rules

- Use `BigDecimal` for prices, never floats.
- A bad ERSE file must never replace good data. Imports are transactional and idempotent.
- Tax rates are dated records, not constants.
- The ERSE file format in the plan is second-hand. Verify it against a real download and report differences.
- Tests use small fixtures and never call ERSE. Download from ERSE at most once a day.

## Never commit

`api/config/master.key`, `.env` files, credentials, or any code or data from an employer.
