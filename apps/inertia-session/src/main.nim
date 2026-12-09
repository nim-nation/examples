## Sessions, flash and validation errors with helm. The demo is a form that
## redirects back with flash on success and with named errors on failure.
##
##   cd apps/inertia-session
##   sh ../../bootstrap.sh inertia-session   # once, from the repo root
##   nimony c -o:../../bin/inertia-session src/main.nim
##   ../../bin/inertia-session
##
## Then, in apps/inertia-session/ui/ (pnpm workspace member of this repo):
##   PORT=5177 STRATUS_TARGET=http://localhost:18086 pnpm dev -- --bypass-lock

import std/[syncio, strutils, json, logging]
import stratus
import jot
import helm
import demokit
import loam/boot

# Boot: carga .env (si existe) al proceso vía loam/boot, como helm-app.
# El env del proceso gana sobre el archivo; demokit lee del proceso.
let configEnv = loadOrExit(@[".env"])

installConsoleLogger()

let sessionStore = newMemoryStore()
let sessionCfg = developmentSessionConfig()

proc subscribePage(x: Exchange) {.passive.} =
  x.respond(page("Session")
    .put("plans", @["Free", "Pro"])
    .withTitle("Subscribe"))

proc subscribe(x: Exchange) {.passive.} =
  var name = ""
  var email = ""
  try:
    var doc = parseJson(x.get(Body()))
    name = doc{"name"}.getStr().strip()
    email = doc{"email"}.getStr().strip()
  except:
    discard

  let s = sessionOf(x)
  var errors: seq[ErrorEntry] = @[]
  if name.len == 0:
    errors.add ErrorEntry(bag: "", field: "name", message: "Tell us your name.")
  if not email.contains("@"):
    errors.add ErrorEntry(bag: "", field: "email",
                          message: "Enter a valid email address.")

  if errors.len > 0:
    s.putErrors(errors)
    x.respond(redirect("/subscribe"))
    return

  s.flash("success", "Welcome, " & name & ".")
  x.respond(redirect("/subscribe"))

proc fragment(x: Exchange) {.passive.} =
  let s = sessionOf(x)
  s.markPreserveFragment()
  x.respond(redirect("/subscribe#plans"))

# The adapter carries the session providers; the rest is the usual Inertia
# composition. withSessions is outermost so the providers see the session.
let adapter = withInertiaSessions(inertia(
  version = "1",
  title = "Nimony × drift — session",
  entry = entryFromEnv("/src/session.tsx"),
  ui = "ui-dist/assets"))

let app = stratus(newGraph())
  .around(withSessions(sessionStore, sessionCfg))
  .around(inertiaMiddleware(adapter))
  .mount("/", routes()
    .get("/subscribe", subscribePage)
    .post("/subscribe", subscribe)
    .get("/fragment", fragment))

proc main() {.passive, raises.} =
  info("inertia session on ", portFromEnv(18086'u16))
  info("entry ", entryFromEnv("/src/session.tsx"))
  run(app, defaultConfig(portFromEnv(18086'u16)))

try:
  main()
except:
  echo "server failed"
