# nim-nation examples

Demos full-stack del stack Nimony: aplicaciones que importan **varios**
paquetes a la vez. No viven en los repos de cada paquete porque cada repo
debe compilar standalone, con solo sus dependencias declaradas; un demo que
mezcla helm + breeze + siphon (o pulse + stratus, o helm + Inertia) rompería
ese contrato en cualquiera de ellos. Acá sí: este repo declara todo.

| Demo |[`apps/helm-app/main.nim`](apps/helm-app/main.nim) | Sesiones server-side con helm, CSRF y store SQLite vía breeze; cookie jar con `curl` |
|---|---|---|
| `apps/inertia-live` | Live props de pulse sobre stratus: dos pestañas, un mensaje, broadcast sin eco al emisor |
| `apps/inertia-session` | Sesiones + flash + errores de validación de helm integrados con Inertia |

Las dependencias se pinnean por tag (`URL#vX.Y.Z`) en `examples.nimble` y se
resuelven con `pnak fetch` en `deps/`; nada de paths de hermanos.

## Correr

```sh
pnak fetch
nimony c -o:bin/inertia-live apps/inertia-live/main.nim
STRATUS_PORT=18084 ./bin/inertia-live
```

Para la UI de Inertia (live/session), `ui/` trae la app Vite del repo de
stratus: `pnpm install` y `pnpm dev` con `STRATUS_TARGET` apuntando al
puerto del demo elegido (ver el comentario de cabecera de cada `main.nim`).

El demo de helm trae su propio launcher: `./apps/helm-app/run.sh`
(compila y corre; `.env` opcional en `apps/helm-app/`).

## Tests

```sh
sh tests/inertia_extras.sh   # live props + sesiones Inertia (puertos 18084/18086)
sh tests/helm_session.sh     # sesión + CSRF + SQLite end-to-end (puerto 18099)
```

CI corre ambos como job `integration` separado (cada script compila su app,
levanta el servidor y ejercita con `curl`). El job `build` compila las tres
apps en release.