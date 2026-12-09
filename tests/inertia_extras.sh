#!/bin/sh
# Live props and sessions: the two vertical slices that need pulse and helm.
# Build both examples, start them, and check the page objects with curl.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nimony=${NIMONY:-nimony}
cd "$root"
mkdir -p nimcache
for app in inertia-live inertia-session; do
  if [ ! -f "apps/$app/nimony.paths" ]; then
    sh bootstrap.sh "$app"
  fi
done

(cd apps/inertia-live && "$nimony" c -o:"$root/nimcache/it-inertia-live" src/main.nim)
(cd apps/inertia-session && "$nimony" c -o:"$root/nimcache/it-inertia-session" src/main.nim)

STRATUS_PORT=18084 ./nimcache/it-inertia-live >/tmp/it-inertia-live.log 2>&1 &
live_pid=$!
STRATUS_PORT=18086 ./nimcache/it-inertia-session >/tmp/it-inertia-session.log 2>&1 &
session_pid=$!
cleanup() {
  kill "$live_pid" "$session_pid" ${env_pid:-0} ${dotenv_pid:-0} ${asset_pid:-0} 2>/dev/null || true
  wait "$live_pid" "$session_pid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

for url in http://127.0.0.1:18084/ http://127.0.0.1:18086/subscribe; do
  i=0
  while [ $i -lt 50 ]; do
    curl -s -o /dev/null "$url" && break
    i=$((i + 1))
    sleep 0.2
  done
done

fail() {
  echo "inertia extras integration: FAIL: $1"
  exit 1
}

# ---- live props ----------------------------------------------------------
live_page=$(curl -s -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' \
  http://127.0.0.1:18084/)
echo "$live_page" | grep -q '"liveProps":{"messages"' || fail "liveProps metadata"
echo "$live_page" | grep -q '"channel":{"type":"public","name":"chat"}' || fail "live channel"

curl -s -o /dev/null -X POST -H 'Content-Type: application/json' \
  -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' -H 'X-Socket-Id: it-tab' \
  -d '{"text":"integration message"}' http://127.0.0.1:18084/messages

live_after=$(curl -s -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' \
  http://127.0.0.1:18084/)
echo "$live_after" | grep -q 'integration message' || fail "live message stored"

# ---- sessions ------------------------------------------------------------
jar=$(mktemp "${TMPDIR:-/tmp}/inertia-session.XXXXXX")
trap 'rm -f "$jar"; cleanup' EXIT INT TERM

bad=$(curl -s -i -c "$jar" -X POST -H 'Content-Type: application/json' \
  -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' \
  -d '{"name":"","email":"bad"}' http://127.0.0.1:18086/subscribe)
echo "$bad" | grep -q '303 See Other' || fail "session error redirect"
echo "$bad" | grep -qi '^Set-Cookie: sid=' || fail "session cookie"

errors=$(curl -s -b "$jar" -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' \
  http://127.0.0.1:18086/subscribe)
echo "$errors" | grep -q '"name":"Tell us your name."' || fail "session name error"
echo "$errors" | grep -q '"email":"Enter a valid email address."' || fail "session email error"

ok=$(curl -s -i -b "$jar" -c "$jar" -X POST -H 'Content-Type: application/json' \
  -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' \
  -d '{"name":"Ada","email":"ada@example.com"}' http://127.0.0.1:18086/subscribe)
echo "$ok" | grep -q '303 See Other' || fail "session success redirect"

flash=$(curl -s -b "$jar" -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' \
  http://127.0.0.1:18086/subscribe)
echo "$flash" | grep -q '"flash":{"success":"Welcome, Ada."}' || fail "session flash"

fragment=$(curl -s -i -b "$jar" -c "$jar" -H 'X-Inertia: true' \
  -H 'X-Inertia-Version: 1' http://127.0.0.1:18086/fragment)
echo "$fragment" | grep -q '409 Conflict' || fail "fragment status"
echo "$fragment" | grep -qi '^X-Inertia-Redirect: /subscribe#plans' || fail "fragment header"

preserve=$(curl -s -b "$jar" -H 'X-Inertia: true' -H 'X-Inertia-Version: 1' \
  http://127.0.0.1:18086/subscribe)
echo "$preserve" | grep -q '"preserveFragment":true' || fail "preserveFragment"

# ---- demokit: env overrides (port + entry) -------------------------------
# package demokit feeds both inertia demos; exercise it directly with a
# non-default port and a custom entry so fallbacks cannot mask a regression.
STRATUS_PORT=18096 STRATUS_INERTIA_ENTRY=/src/custom-entry.tsx \
  ./nimcache/it-inertia-session >/tmp/it-inertia-env.log 2>&1 &
env_pid=$!
i=0
while [ $i -lt 50 ]; do
  curl -s -o /dev/null http://127.0.0.1:18096/subscribe && break
  i=$((i + 1))
  sleep 0.2
done
env_shell=$(curl -s http://127.0.0.1:18096/subscribe)
kill "$env_pid" 2>/dev/null || true
wait "$env_pid" 2>/dev/null || true
echo "$env_shell" | grep -q 'custom-entry.tsx' || fail "demokit entryFromEnv override"
echo "$env_shell" | grep -q '"component":"Session"' || fail "demokit portFromEnv override (port 18096)"

# ---- loam/boot: .env file loading ----------------------------------------
# The inertia apps load .env at boot via loam/boot (like helm-app); the
# process environment wins over the file. Run from a tmpdir whose only
# config source is the .env file.
envdir=$(mktemp -d "${TMPDIR:-/tmp}/inertia-session-env.XXXXXX")
printf 'STRATUS_PORT=18097\nSTRATUS_INERTIA_ENTRY=/src/from-dotenv.tsx\n' > "$envdir/.env"
(cd "$envdir" && unset STRATUS_PORT STRATUS_INERTIA_ENTRY && exec "$root/nimcache/it-inertia-session" >server.log 2>&1) &
dotenv_pid=$!
i=0
while [ $i -lt 50 ]; do
  curl -s -o /dev/null http://127.0.0.1:18097/subscribe && break
  i=$((i + 1))
  sleep 0.2
done
dotenv_shell=$(curl -s http://127.0.0.1:18097/subscribe)
kill "$dotenv_pid" 2>/dev/null || true
wait "$dotenv_pid" 2>/dev/null || true
rm -rf "$envdir"
echo "$dotenv_shell" | grep -q 'from-dotenv.tsx' || fail "loam .env entry loading (port 18097)"

# ---- the binary serves its own build -------------------------------------
# A production bundle is the binary plus ui-dist/ next to it: no proxy. The
# synthesized dist keeps this green in CI, which builds no Vite UI.
assetdir=$(mktemp -d "${TMPDIR:-/tmp}/inertia-assets.XXXXXX")
mkdir -p "$assetdir/ui-dist/assets"
printf 'console.log("bundled-app");\n' > "$assetdir/ui-dist/assets/app.js"
printf 'body{color:red}\n' > "$assetdir/ui-dist/assets/session.css"
(cd "$assetdir" && STRATUS_PORT=18098 STRATUS_INERTIA_ENTRY=/assets/app.js \
  exec "$root/nimcache/it-inertia-session" >server.log 2>&1) &
asset_pid=$!
i=0
while [ $i -lt 50 ]; do
  curl -s -o /dev/null http://127.0.0.1:18098/subscribe && break
  i=$((i + 1))
  sleep 0.2
done

curl -s -D "$assetdir/app.h" -o "$assetdir/app.out" http://127.0.0.1:18098/assets/app.js
grep -q '200' "$assetdir/app.h" || fail "bundle app.js status"
grep -qi '^Content-Type: text/javascript' "$assetdir/app.h" || fail "bundle app.js type"
grep -q 'bundled-app' "$assetdir/app.out" || fail "bundle app.js bytes"
grep -qi '^Cache-Control: no-cache' "$assetdir/app.h" || fail "stable name revalidates"
etag=$(grep -i '^ETag:' "$assetdir/app.h" | tr -d '\r' | cut -d' ' -f2-)
[ -n "$etag" ] || fail "bundle app.js etag"

curl -s -D "$assetdir/css.h" -o /dev/null http://127.0.0.1:18098/assets/session.css
grep -qi '^Content-Type: text/css' "$assetdir/css.h" || fail "bundle css type"

shell=$(curl -s http://127.0.0.1:18098/subscribe)
echo "$shell" | grep -q 'href="/assets/session.css"' || fail "shell links the build css"
echo "$shell" | grep -q 'src="/assets/app.js"' || fail "shell entry is the bundle"

curl -s -D "$assetdir/miss.h" -o "$assetdir/miss.out" http://127.0.0.1:18098/assets/nope.js
grep -q '404' "$assetdir/miss.h" || fail "unknown asset 404"
grep -qi '^Content-Type: application/problem+json' "$assetdir/miss.h" || fail "unknown asset is problem+json"
if grep -qi 'text/html' "$assetdir/miss.h"; then fail "unknown asset rendered as a page"; fi

fresh=$(curl -s -o /dev/null -w '%{http_code}' -H "If-None-Match: $etag" \
  http://127.0.0.1:18098/assets/app.js)
[ "$fresh" = "304" ] || fail "asset revalidation (got $fresh)"
rm -rf "$assetdir"

echo "inertia extras integration: ok"
