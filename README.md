# nim-nation examples

Monorepo de demos full-stack del stack Nimony: aplicaciones que importan
**varios** paquetes a la vez. No viven en los repos de cada paquete porque
cada repo debe compilar standalone, con solo sus dependencias declaradas;
un demo que mezcla helm + breeze + siphon (o pulse + stratus, o helm +
Inertia) rompería ese contrato en cualquiera de ellos. Acá sí: cada app es
su propio paquete Nimony y declara todo lo que importa.

```
apps/
  helm-app/          paquete Nimony: sesiones helm + CSRF + SQLite (breeze)
  inertia-live/      paquete Nimony: live props de pulse sobre stratus
    ui/              paquete pnpm: entry Vite del demo live
  inertia-session/   paquete Nimony: sesiones/flash/validación de helm + Inertia
    ui/              paquete pnpm: entry Vite del demo session
packages/
  demokit/           paquete Nimony interno: helpers compartidos de los demos
packages/ui/         paquete pnpm @examples/ui: pages/views compartidos + config Vite
```

- [apps/helm-app](apps/helm-app/README.md) — sesiones + CSRF + SQLite
- [apps/inertia-live](apps/inertia-live/README.md) — live props (pulse)
- [apps/inertia-session](apps/inertia-session/README.md) — sesiones + flash (helm)
- [packages/demokit](packages/demokit/README.md) — helpers internos compartidos
- [packages/ui](packages/ui/README.md) — core pnpm compartido de la UI

## Requisitos

- Toolchain Nimony en `PATH`: `nimony` 0.6.5, `pnak` 0.1.0 y `nifler`
  junto a pnak (pnak parsea los `.nimble` con nifler). Sin esto,
  `bootstrap.sh` no corre.
- `git` en `PATH` (pnak clona las dependencias externas con git).
- Solo para la UI: Node.js + pnpm, y un checkout de drift hermano de este
  repo (en el layout del workspace: `nimony/drift/` junto a `nimony/examples/`):

  ```sh
  git clone https://github.com/nim-nation/drift ../drift   # desde nimony/
  ```

  Sin ese checkout, `pnpm install` falla; el lado Nimony no lo necesita.

## Nimony (pnak)

No hay manifiesto raíz: cada paquete tiene su `<paquete>.nimble` (con
`srcDir = "src"`), su lockfile `pnak.nif` y su `deps/` (gitignored).
Las dependencias externas se pinnean por tag (`URL#vX.Y.Z`) en el `.nimble`
y `pnak pin` congela el closure exacto en `pnak.nif`; ese lockfile sí se
commitea. `nimony.paths` se genera por app y no se versiona.

Los paquetes internos (`packages/*`) no se clonan nunca: el consumidor
declara `requires "file://../../../packages/demokit"` y `bootstrap.sh`
escribe el *link file* `deps/demokit` con la ruta relativa a `packages/`
(resuelta desde `deps/`). pnak detecta el link file, no clona, lee el
`.nimble` del paquete linkeado para las deps transitivas y lo referencia
en `nimony.paths`.

```sh
sh bootstrap.sh                 # todos los paquetes: link files + pnak fetch
sh bootstrap.sh inertia-live    # uno solo
make pin                        # pnak pin en todos: commitear los pnak.nif
```

Ojo con el lockfile: en pnak 0.1.0 `pnak fetch` desde `pnak.nif` pierde la
línea `src` del paquete en `nimony.paths` (plan 07 del workspace). Acá es
inofensivo porque las apps se compilan por path (`src/main.nim`, también
importando módulos vecinos de su propio `src/`), verificado con los tests
de integración. Si eso cambia, el upstream es el fix.

## Correr

```sh
make build                      # bootstrap + compila las tres apps en bin/
./bin/inertia-live              # :18084 (entry /src/live.tsx)
./bin/inertia-session           # :18086 (entry /src/session.tsx)
./apps/helm-app/run.sh          # helm-app: compila si falta y corre en :8099
```

## Producción (dist/)

```sh
make dist APP=inertia-live        # o helm-app / inertia-session
```

Genera `dist/<app>/` (gitignored): binario release para el OS/arch de
build, `ui-dist/` si la app tiene UI, `.env.example` y un README de
corrida. Nada del monorepo viaja adentro.

Los bundles Inertia leen `.env` al arrancar vía `loam/boot` (como
helm-app; el env del proceso gana sobre el archivo). En el repo no hay
`.env`: los demos corren con los defaults de dev (`/src/*.tsx`, Vite
sirve). `make dist` **genera** `.env.example` en `dist/<app>/` con el
entry del bundle (`/assets/app.js`) y el puerto; copiarlo a `.env` en el
mismo directorio desde el que corrés el binario (`ui` y `.env` son relativos
al cwd). El binario sirve `ui-dist/` él mismo (el
adapter lo lee al boot, sin proxy); un rebuild de la UI requiere reiniciar.
Las
apps siguen usando configs de desarrollo (`development*`, store en
memoria en inertia-session, key conocida de fallback en helm-app si falta
la env).

### Deuda antes de producción

Los bundles ya no necesitan proxy, pero los demos **no son producción**:

- `helm-app`: `developmentSessionConfig` + `developmentCsrfConfig`, y una
  key conocida de fallback si falta `ANCHOR_COOKIE_KEY`.
- `inertia-session`: `newMemoryStore()` (las sesiones se pierden al
  reiniciar) + `developmentSessionConfig`.
- `inertia-live`: estado, hub y mensajes en memoria; una sola instancia.
- `inertia-live`/`inertia-session`: `inertia(version = "1")` es una
  constante: el handshake de versión no invalida el cliente después de un
  rebuild de la UI. La versión tiene que salir del build (hash del entry;
  ver `stratus/docs/enhancements/vite-assets.md`).

El hardening —`APP_ENV=production`, sin key de fallback, store SQLite y
configs de producción— es el workstream B de
*nimony/plans/09-production-readiness.md*.

## UI (pnpm workspace)

Workspace pnpm en la raíz (`pnpm-workspace.yaml` + `pnpm-lock.yaml`
commiteado). Versiones compartidas en `catalog:`; cada demo Inertia tiene
su paquete UI mínimo (entry + `vite.config.ts`) y consume las pages/views
compartidas de `@examples/ui` (core en `packages/ui/`), que también exporta la
factory de Vite (`@examples/ui/vite`).

```sh
pnpm install                    # una sola vez, en la raíz
cd apps/inertia-live/ui
PORT=5176 STRATUS_TARGET=http://localhost:18084 pnpm dev -- --bypass-lock
cd ../../inertia-session/ui
PORT=5177 STRATUS_TARGET=http://localhost:18086 pnpm dev -- --bypass-lock

pnpm run typecheck               # raíz: tsc en los 3 paquetes
pnpm run build                   # raíz: vite build en los 3 paquetes
```

Excepción documentada: `@nimgular/drift` no está publicado en npm (su
`dist/` no se versiona), así que cada paquete UI lo consume como
dependencia `file:` al checkout hermano `drift/` (la raíz del workspace
está en `nimony/`, junto a este repo), con la ruta relativa según la
profundidad de cada paquete. `pnpm install` requiere ese checkout; el
lado Nimony es standalone y no lo necesita (por eso CI no instala la UI).
Publicar drift en npm es el plan 08 del workspace `nimony/plans/`.

## Tests

```sh
make test
sh tests/inertia_extras.sh   # live props + sesiones Inertia (puertos 18084/18086)
sh tests/helm_session.sh     # sesión + CSRF + SQLite end-to-end (puerto 18099)
```

CI (`.github/workflows/ci.yml`) corre el job `build` en matriz por app
(una leg por cada paquete de `apps/`: bootstrap + compilación release,
con artefacto por app) y después el job `integration` con ambos scripts
contra servidores reales `curl`. No instala la UI (drift, ver arriba).
