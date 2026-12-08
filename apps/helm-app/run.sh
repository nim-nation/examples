#!/bin/sh
# Build and run the helm session+CSRF demo (SQLite store via breeze).
# Optional config: cp .env.example .env in this directory (port, cookie key).
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
nimony=${NIMONY:-nimony}
cd "$root"
mkdir -p bin
"$nimony" c -o:bin/helm-app apps/helm-app/main.nim
cd apps/helm-app
exec "$root/bin/helm-app"