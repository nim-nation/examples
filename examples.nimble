# Package: examples
# Full-stack demos over the tagged nim-nation stack. This repo is an
# application collection, not a library: the demos import several packages
# at once (helm + breeze + siphon, pulse live props, Inertia sessions), so
# they cannot live inside any single package repo without breaking its
# standalone contract. Deps pin URL#vTag like every nim-nation repo.
version       = "0.1.0"
author        = "nim-nation"
description   = "Full-stack Nimony demos: sessions+SQLite, pulse live props, Inertia sessions"
license       = "MIT"
srcDir        = "src"

requires "nim >= 0.6.5"
requires "https://github.com/nim-nation/vessel#v0.1.0"
requires "https://github.com/nim-nation/jot#v0.1.0"
requires "https://github.com/nim-nation/loam#v0.2.0"
requires "https://github.com/nim-nation/siphon#v0.1.0"
requires "https://github.com/nim-nation/stratus#v0.5.2"
requires "https://github.com/nim-nation/anchor#v0.1.0"
requires "https://github.com/nim-nation/helm#v0.1.0"
requires "https://github.com/nim-nation/pulse#v0.1.0"
requires "https://github.com/nim-nation/breeze#v0.5.0"