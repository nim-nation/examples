#!/bin/sh
# Package one app from the monorepo into dist/<app>/ for production:
#
#   dist/<app>/
#     <app>            release binary (built for THIS os/arch)
#     ui-dist/         Vite build output (only apps with ui/)
#     .env.example     runtime config template
#     run.sh           loads .env into the process env (Inertia apps only:
#                      their binaries read process env, never a .env file)
#     README.md        how to run this bundle
#
# Nothing else travels: no deps/, no nimony.paths, no node_modules, no
# monorepo. Usage: sh scripts/package.sh <app>
#
# Inertia apps: the bundle expects a static host in front (see the bundle
# README) until stratus grows static asset serving (nimony/plans/10).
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
run_cmd="./$app"

sh "$root/bootstrap.sh" "$app"
mkdir -p "$out"
rm -f "$out/$app"
(cd "$dir" && nimony c -d:release -o:"$out/$app" src/main.nim)
echo "binary: dist/$app/$app"

if [ -d "$dir/ui" ]; then
  (cd "$root" && pnpm install --frozen-lockfile >/dev/null && pnpm --filter "$uipkg" build >/dev/null)
  rm -rf "$out/ui-dist"
  cp -R "$dir/ui/dist" "$out/ui-dist"
  printf 'STRATUS_PORT=%s\nSTRATUS_INERTIA_ENTRY=%s\n' "$port" "$entry" > "$out/.env.example"
  run_cmd="./run.sh"
  {
    printf '%s\n' '#!/bin/sh'
    printf '%s\n' "# Run $app with the .env next to this script loaded into the process"
    printf '%s\n' '# environment (the binary itself reads process env only).'
    printf '%s\n' 'set -eu'
    printf '%s\n' 'here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)'
    printf '%s\n' 'if [ -f "$here/.env" ]; then'
    printf '%s\n' '  set -a; . "$here/.env"; set +a'
    printf '%s\n' 'fi'
    printf 'exec "$here/%s" "$@"\n' "$app"
  } > "$out/run.sh"
  chmod +x "$out/run.sh"
  echo "ui:     dist/$app/ui-dist (entry $entry, run via ./run.sh)"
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
$run_cmd
\`\`\`
EOF
if [ -d "$dir/ui" ]; then
cat >> "$out/README.md" <<'EOF'

## Serving the UI

The server only renders the Inertia shell, which loads the entry module
(STRATUS_INERTIA_ENTRY, default /assets/app.js). It does not serve static
files yet, so put a reverse proxy in front: serve ui-dist/ under
/assets/ and proxy everything else (including the /live socket upgrade)
to this binary. See nimony/plans/09-production-readiness.md and
nimony/plans/10-stratus-static-assets.md.
EOF
else
cat >> "$out/README.md" <<'EOF'

State lives next to the binary: sessions.db* (SQLite/WAL) is created in
the working directory. Back that up, and keep the directory writable.
EOF
fi
echo "bundle: $out"
find "$out" -type f | sort
