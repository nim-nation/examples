## Shared plumbing for the full-stack demos in this monorepo.
##
## Only the parts the Inertia demos duplicated verbatim live here: reading
## the demo port / Inertia entry from the environment, and installing a
## console logger. Package policy (exit-on-error .env handling) stays out:
## see loam/boot in the helm-app demo.

import std/[envvars, logging, strutils]

proc portFromEnv*(fallback: uint16): uint16 =
  ## STRATUS_PORT, or fallback when unset or unparsable.
  let s = getEnv("STRATUS_PORT")
  if s.len == 0:
    fallback
  else:
    try:
      uint16(parseInt(s))
    except:
      fallback

proc entryFromEnv*(fallback: string): string =
  ## STRATUS_INERTIA_ENTRY (the Vite entry the server shell loads), or
  ## fallback when unset.
  let s = getEnv("STRATUS_INERTIA_ENTRY")
  if s.len == 0: fallback else: s

proc installConsoleLogger*() =
  ## Install a console logger. std/logging handlers are thread-local; call
  ## this before serving, like the inline addHandler it replaces.
  var logger = newConsoleLogger()
  addHandler(logger)
