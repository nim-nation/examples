#!/bin/sh
# Package one app from the monorepo into dist/<app>/ for production:
#
#   dist/<app>/
#     <app>            release binary (built for THIS os/arch)
#     ui-dist/         Vite build output (only apps with ui/)
#     .env.example     runtime config template
#     README.md        how to run this bundle
#
# Nothing else travels: no deps/, no nimony.paths, no node_modules, no
# monorepo. Usage: sh scripts/package.sh <app>
#
# Inertia apps: the binary serves its own build. It reads ui-dist/assets at
# boot (the adapter ui path) and answers /assets/* from memory, so no
# reverse proxy is needed.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
app=${1:?usage: package.sh <app>}
dir="$root/apps/$app"
out="$root/dist/$app"
if [ ! -f "$dir/$app.nimble" ]; then
  echo "package: no app package apps/$app" >&2
  exit 1
fi

# Per-app runtime defaults (single source: kept in sync with src/main.nim).
port=""; entry=""; uipkg=""
case "$app" in
  inertia-live)    port=18084; entry=/assets/app.js; uipkg=@examples/inertia-live-ui ;;
  inertia-session) port=18086; entry=/assets/app.js; uipkg=@examples/inertia-session-ui ;;
  helm-app)        port=8099 ;;
esac

sh "$root/bootstrap.sh" "$app"
mkdir -p "$out"
rm -f "$out/$app" "$out/run.sh"
(cd "$dir" && nimony c -d:release -o:"$out/$app" src/main.nim)
echo "binary: dist/$app/$app"

if [ -d "$dir/ui" ]; then
  (cd "$root" && pnpm install --frozen-lockfile >/dev/null && pnpm --filter "$uipkg" build >/dev/null)
  rm -rf "$out/ui-dist"
  cp -R "$dir/ui/dist" "$out/ui-dist"
  # The bundle must not ship an entry the binary cannot serve.
  test -f "$out/ui-dist/assets/app.js" || {
    echo "package: ui-dist/assets/app.js missing after the Vite build" >&2
    exit 1
  }
  printf 'STRATUS_PORT=%s\nSTRATUS_INERTIA_ENTRY=%s\n' "$port" "$entry" > "$out/.env.example"
  echo "ui:     dist/$app/ui-dist (entry $entry)"
else
  [ -f "$dir/.env.example" ] && cp "$dir/.env.example" "$out/.env.example"
fi

cat > "$out/README.md" <<EOF
# $app — production bundle

Built by \`scripts/package.sh $app\` from the examples monorepo
(\`dist/$app/\`, gitignored: rebuild it, do not commit it).
The binary is built for this OS/arch only.

## Run

\`\`\`sh
cp .env.example .env   # adjust values as needed
./$app
\`\`\`
EOF
if [ -d "$dir/ui" ]; then
cat >> "$out/README.md" <<'EOF'

## Serving the UI

The binary serves the Vite build itself. On boot it reads ui-dist/assets
(relative to this directory) into memory and answers GET /assets/<file>:
the entry /assets/app.js plus chunks and the CSS the shell links. No
reverse proxy or static host is needed. Run the binary from this
directory (the .env and ui-dist paths are relative to it), or rebuild and
restart after changing ui-dist: the assets are a boot-time snapshot.
EOF
else
cat >> "$out/README.md" <<'EOF'

State lives next to the binary: sessions.db* (SQLite/WAL) is created in
the working directory. Back that up, and keep the directory writable.
EOF
fi
echo "bundle: $out"
find "$out" -type f | sort
