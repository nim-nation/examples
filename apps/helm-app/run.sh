#!/bin/sh
# Build and run the helm session+CSRF demo (SQLite store via breeze).
# Optional config: cp .env.example .env in this directory (port, cookie key).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$here/../.." && pwd)
nimony=${NIMONY:-nimony}
if [ ! -f "$here/nimony.paths" ]; then
  sh "$root/bootstrap.sh" helm-app
fi
mkdir -p "$root/bin"
(cd "$here" && "$nimony" c -o:"$root/bin/helm-app" src/main.nim)
cd "$here"
exec "$root/bin/helm-app"
