## The live-props demo: one Nimony server, pulse for the socket, drift for
## the page. Open two tabs and send a message; both update, and the tab that
## sent it does not get its own broadcast twice.
##
##   cd apps/inertia-live
##   sh ../../bootstrap.sh inertia-live   # once, from the repo root
##   nimony c -o:../../bin/inertia-live src/main.nim
##   ../../bin/inertia-live
##
## Then, in apps/inertia-live/ui/ (pnpm workspace member of this repo):
##   PORT=5176 STRATUS_TARGET=http://localhost:18084 pnpm dev -- --bypass-lock

import std/[syncio, strutils, locks, json, logging]
import stratus
import jot
import pulse
import pulse/stratus
import pulse/inertia
import demokit
import loam/boot

{.feature: "assumeSync".}

const LiveChannelName = "chat"

var messages: seq[string] = @[]
var msgLock: Lock
initLock(msgLock)

let hub = newHub()
let live = newLiveHub(hub)

# Boot: carga .env (si existe) al proceso vía loam/boot, como helm-app.
# El env del proceso gana sobre el archivo; demokit lee del proceso.
let configEnv = loadOrExit(@[".env"])

installConsoleLogger()

proc snapshot(): seq[string] =
  acquire(msgLock)
  result = messages
  release(msgLock)

proc chatPage(x: Exchange) {.passive.} =
  x.respond(page("Chat")
    .live("messages", snapshot(),
      listeners = @[liveListener(livePublic(LiveChannelName),
                                 @["message.created"])])
    .withTitle("Live chat"))

proc sendMessage(x: Exchange) {.passive.} =
  var text = ""
  try:
    var doc = parseJson(x.get(Body()))
    text = doc{"text"}.getStr().strip()
  except:
    text = ""

  if text.len == 0:
    x.respond(page("Chat")
      .put("messages", snapshot())
      .error("text", "Write a message first.")
      .withTitle("Live chat"), status = 422)
    return

  acquire(msgLock)
  messages.add text
  let next = messages
  release(msgLock)

  ## The envelope carries the new value, so every other tab applies it
  ## without a reload. The origin tab is excluded by X-Socket-Id and gets
  ## the same data from the redirect's page response.
  discard live.publishTo(x, public(LiveChannelName), "message.created",
                         %*{"messages": next})
  x.respond(redirect("/"))

proc onLive(s: Session) {.passive.} =
  liveLoop(s)

let app = stratus(newGraph())
  .around(inertiaMiddleware(inertia(
    version = "1",
    title = "Nimony × drift — live",
    entry = entryFromEnv("/src/live.tsx"),
    ui = "ui-dist/assets")))
  .mount("/", routes()
    .get("/", chatPage)
    .post("/messages", sendMessage)
    .ws("/live", hub, onLive))

proc main() {.passive, raises.} =
  info("inertia live on ", portFromEnv(18084'u16))
  info("entry ", entryFromEnv("/src/live.tsx"))
  run(app, defaultConfig(portFromEnv(18084'u16)))

try:
  main()
except:
  echo "server failed"
