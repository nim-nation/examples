# inertia-live

Live props de pulse sobre un server Inertia de stratus: un chat en el que
dos pestañas reciben el mismo mensaje por broadcast, y la pestaña que
envía no recibe su propio broadcast dos veces (se excluye por
`X-Socket-Id` y usa la respuesta del redirect).

## Correr

```sh
# desde la raíz del repo, una vez:
sh bootstrap.sh inertia-live
pnpm install

# terminal 1: server :18084
cd apps/inertia-live && nimony c -o:../../bin/inertia-live src/main.nim && ../../bin/inertia-live

# terminal 2: UI Vite :5176 (proxyea API y socket /live al server)
cd apps/inertia-live/ui
PORT=5176 STRATUS_TARGET=http://localhost:18084 pnpm dev -- --bypass-lock
```

Abrir http://localhost:5176/ en dos pestañas y mandar un mensaje desde
una: la otra se actualiza sola.

Config por entorno: al arrancar, `loam/boot` carga el `.env` del cwd
si existe (el env del proceso gana sobre el archivo), y demokit lee
del proceso. Defaults sin `.env` ni env: `STRATUS_PORT` (default
18084) y `STRATUS_INERTIA_ENTRY` (default `/src/live.tsx`).

En un bundle (`make dist APP=inertia-live`) el mismo binario sirve el
build: `STRATUS_INERTIA_ENTRY=/assets/app.js` y `ui-dist/assets` en el cwd
del binario (corrélo desde `dist/inertia-live/`). No hace falta Vite ni un
proxy.

La página `Chat` y el layout compartidos viven en `packages/ui`
(`@examples/ui`); el entry de este demo está en `ui/src/live.tsx`.
