# Package: inertia-session
# Full-stack demo: helm sessions/flash/validation errors integrated with
# a stratus Inertia server. App package of the examples monorepo: build
# from this directory after running bootstrap.sh inertia-session from the
# repo root. The demokit requires is an in-repo package linked from deps/
# by bootstrap.sh (not cloned).
version       = "0.1.0"
author        = "nim-nation"
description   = "helm sessions + flash demo over stratus/http/inertia"
license       = "MIT"
srcDir        = "src"

requires "nim >= 0.6.5"
requires "https://github.com/nim-nation/stratus#v0.5.2"
requires "https://github.com/nim-nation/jot#v0.1.0"
requires "https://github.com/nim-nation/helm#v0.1.0"
requires "https://github.com/nim-nation/loam#v0.2.0"
requires "file://../../../packages/demokit"
