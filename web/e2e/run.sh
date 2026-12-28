#!/bin/sh
# Builds the production image, starts it with the offers of the API fixtures and
# runs the end-to-end tests. Arguments go to Playwright, such as --headed.
set -eu
cd "$(dirname "$0")/.."

compose() { docker compose -f ../docker-compose.e2e.yml "$@"; }
files=$(mktemp -d)
finish() {
  status=$?
  [ "$status" -eq 0 ] || compose logs --tail 50 app
  compose down --volumes
  rm -r "$files"
}
trap finish EXIT

docker build -t tarifa-watch ..
compose up -d --wait

(cd ../api/spec/fixtures/files/erse && zip -q "$files/offers.zip" CondComerciais.csv Precos_ELEGN.csv)
compose exec -T app sh -c 'cat > tmp/offers.zip' < "$files/offers.zip"
compose exec -T app bin/rails 'erse:import[tmp/offers.zip]'

npx playwright test "$@"
