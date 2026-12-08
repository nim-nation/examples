# Package: helm-app
# Full-stack demo: helm server-side sessions + anchor CSRF, SQLite store
# via breeze, .env via loam/boot. App package of the examples monorepo:
# build from this directory after running bootstrap.sh helm-app from the
# repo root.
version       = "0.1.0"
author        = "nim-nation"
description   = "helm sessions + CSRF demo with a SQLite store via breeze"
license       = "MIT"
srcDir        = "src"

requires "nim >= 0.6.5"
requires "https://github.com/nim-nation/vessel#v0.1.0"
requires "https://github.com/nim-nation/stratus#v0.5.2"
requires "https://github.com/nim-nation/siphon#v0.1.0"
requires "https://github.com/nim-nation/anchor#v0.1.0"
requires "https://github.com/nim-nation/helm#v0.1.0"
requires "https://github.com/nim-nation/breeze#v0.5.0"
requires "https://github.com/nim-nation/loam#v0.2.0"
