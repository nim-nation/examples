#!/bin/sh
# Bootstrap the Nimony side of this monorepo.
#
# For each app package under apps/: regenerate the deps/ link files for
# in-repo packages (packages/*) that its .nimble requires, then run pnak
# inside the app directory. External deps are cloned into apps/<app>/deps/
# by pnak as usual; in-repo packages are never cloned -- the link file
# deps/<name> holds one relative path (resolved from the deps directory)
# and pnak reads the linked package's .nimble for transitive deps.
#
# Usage:
#   sh bootstrap.sh [app ...]        pnak fetch (uses pnak.nif when present)
#   sh bootstrap.sh --pin [app ...]  pnak pin: rewrite pnak.nif, commit it
#
# With no app arguments, all app packages are bootstrapped. nimony.paths
# is generated per app and gitignored; pnak.nif is the committed lockfile.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
mode=fetch
if [ "${1:-}" = "--pin" ]; then
  mode=pin
  shift
fi
apps="$*"
if [ -z "$apps" ]; then
  for dir in "$root"/apps/*/; do
    [ -d "$dir" ] || continue
    name=$(basename "$dir")
    [ -f "$dir/$name.nimble" ] && apps="$apps $name"
  done
fi
pnak=${PNAK:-pnak}

for app in $apps; do
  dir="$root/apps/$app"
  if [ ! -f "$dir/$app.nimble" ]; then
    echo "bootstrap: no app package apps/$app ($app.nimble missing)" >&2
    exit 1
  fi
  mkdir -p "$dir/deps"
  for pkgdir in "$root"/packages/*/; do
    [ -d "$pkgdir" ] || continue
    name=$(basename "$pkgdir")
    [ -f "$pkgdir/$name.nimble" ] || continue
    if grep -q "file://../../../packages/$name" "$dir/$app.nimble"; then
      printf '%s\n' "../../../packages/$name" > "$dir/deps/$name"
      echo "link: apps/$app/deps/$name -> ../../../packages/$name"
    fi
  done
  echo "== $app: pnak $mode"
  (cd "$dir" && "$pnak" --parallel:auto "$mode" "$app.nimble")
done
