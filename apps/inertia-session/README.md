# inertia-session

Sesiones, flash y errores de validación de helm integrados con Inertia:
un formulario (subscribe) que al fallar redirige con errores nombrados
que sobreviven el redirect, y al tener éxito redirige con un mensaje
flash de bienvenida.

## Correr

```sh
# desde la raíz del repo, una vez:
sh bootstrap.sh inertia-session
pnpm install

# terminal 1: server :18086
cd apps/inertia-session && nimony c -o:../../bin/inertia-session src/main.nim && ../../bin/inertia-session

# terminal 2: UI Vite :5177 (proxyea API al server)
cd apps/inertia-session/ui
PORT=5177 STRATUS_TARGET=http://localhost:18086 pnpm dev -- --bypass-lock
```

Abrir http://localhost:5177/subscribe: enviar vacío muestra los dos
errores; enviar nombre y un email válido muestra el flash de bienvenida.
`/fragment` demuestra `preserveFragment` (409 + `X-Inertia-Redirect`).

Config por entorno: al arrancar, `loam/boot` carga el `.env` del cwd
si existe (el env del proceso gana sobre el archivo), y demokit lee
del proceso. Defaults sin `.env` ni env: `STRATUS_PORT` (default
18086) y `STRATUS_INERTIA_ENTRY` (default `/src/session.tsx`).

En un bundle (`make dist APP=inertia-session`) el mismo binario sirve el
build: `STRATUS_INERTIA_ENTRY=/assets/app.js` y `ui-dist/assets` en el cwd
del binario (corrélo desde `dist/inertia-session/`). No hace falta Vite ni un
proxy.

La página `Session` y el layout compartidos viven en `packages/ui`
(`@examples/ui`); el entry de este demo está en `ui/src/session.tsx`.
