# Package: demokit
# Internal package of this monorepo: shared plumbing for the demos under
# apps/. Consumers depend on it through a deps/ link file (see
# bootstrap.sh), never through a clone: the requires below points at the
# in-repo path so pnak derives the package name demokit.
version       = "0.1.0"
author        = "nim-nation"
description   = "Shared demo plumbing: env port/entry helpers and console logging setup"
license       = "MIT"
srcDir        = "src"

requires "nim >= 0.6.5"
