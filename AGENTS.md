# examples — agent notes

Monorepo (repo nim-nation/examples): demos full-stack que importan varios
paquetes nim-nation a la vez. La raíz del workspace nimony/ es solo un
conjunto de checkouts hermanos; este repo es autosuficiente del lado
Nimony. Leer antes de editar: `AGENTS.md` de la raíz del workspace
(ADL, boundaries, boot policy) y `stratus/docs/composition.md`.

## Layout

- `apps/<app>/` — paquete Nimony por demo: `<app>.nimble`, `pnak.nif`,
  `src/main.nim`. Entry points se compilan por path desde el dir de la app
  (o desde la raíz: nimony encuentra el `nimony.paths` de la app).
- `packages/<pkg>/` — paquetes internos del monorepo. Nimony: `demokit`
  (helpers de env/logging compartidos por dos o más apps; nada de
  librerías genéricas, eso va a su propio repo; el bootstrap solo linkea
  dirs con `.nimble`). pnpm: `packages/ui/` (`@examples/ui`, abajo).
- `packages/ui/` — core pnpm compartido: pages, views
  (Layout, InertiaLog, app.css, types), la factory de Vite
  (`src/vite.ts`, export `@examples/ui/vite`) y el entry del demo
  completo estilo stratus (`src/views/app.tsx`).
- `apps/inertia-*/ui/` — paquete pnpm mínimo por demo: entry
  (`src/live.tsx` / `src/session.tsx`) + `vite.config.ts` de una línea
  sobre la factory. Las pages nuevas van a `packages/ui/src/pages/` (core), no a
  la app.

## Reglas pnak

- `bootstrap.sh` es la única puerta: regenera los link files de
  `deps/` para cada `packages/*` que el `.nimble` declare con
  `file://../../../packages/<name>` y corre `pnak fetch|pin` en el dir
  de la app. No escribir deps/ a mano ni agregar `-p:` a scripts.
- Link file: archivo plano `deps/<name>` (sin extensión), una línea con
  la ruta **relativa al dir `deps/`** (`../../../packages/<name>` desde
  `apps/<app>/deps/`). pnak deriva el nombre del paquete del último
  segmento de la URL del `requires`: por eso el `file://` relativo.
  Con nombre bare (`requires "demokit"`) la resolución depende de
  packages.json/GitHub y es no determinista — no usar.
- Commiteado: `<app>.nimble`, `pnak.nif`, `bootstrap.sh`, `Makefile`.
  Gitignored: `deps/`, `nimony.paths` (generados). Esto difiere de la
  convención del resto del stack (allá nimony.paths se commitea y
  pnak.nif no) porque acá el lockfile es el contrato del monorepo: cada
  app pinea su closure exacto y el fetch reproduce eso. Caveat pnak
  0.1.0: fetch desde `pnak.nif` pierde la línea `src` en nimony.paths;
  verificado inofensivo compilando por path (incluye imports a módulos
  vecinos del mismo `src/`). No "arreglar" a mano el bloque pnak.
- Al agregar una dep externa: línea `requires "URL#vX.Y.Z"` en el
  `.nimble` de la app (solo deps directas, pnak resuelve transitivas),
  `make pin`, commitear el `pnak.nif` actualizado.
- Packaging: `scripts/package.sh <app>` (`make dist APP=<app>`) genera
  `dist/<app>/` (gitignored, no commitear bundles): binario release +
  `ui-dist/` si hay UI + `.env.example` + README. Las apps cargan
  `.env` con `loam/boot` al boot (process env gana), como helm-app:
  nada de wrappers shell. El binario es para el
  OS/arch de build. Los bundles Inertia sirven su propio `ui-dist/`: el
  adapter (`inertia(ui = "ui-dist/assets")`) lo lee al boot y responde
  `/assets/*` desde memoria, con no-cache + ETag. No hay proxy. Un rebuild
  de la UI requiere reiniciar el binario (snapshot del boot).
- Al agregar una app: crear `apps/<app>/<app>.nimble` + `src/main.nim` +
  `README.md` (qué demuestra y cómo correrla), sumarla a la lista de
  paquetes del README raíz y correr `make pin` (bootstrap y el Makefile
  descubren las apps solas desde `apps/*/`). Si es un demo Inertia,
  además: paquete `apps/<app>/ui/` inscripto en `pnpm-workspace.yaml`,
  tsconfig que extienda la base, drift con la profundidad correcta.
- Al agregar un paquete interno: crear `packages/<name>/<name>.nimble`
  + `src/`, declararlo en el consumidor con
  `requires "file://../../../packages/<name>"` y correr el bootstrap
  (detecta el link file desde el propio `.nimble`).

## Reglas pnpm

- Workspace en la raíz: `pnpm-workspace.yaml` (packages + `catalog:`),
  `pnpm-lock.yaml` commiteado, `tsconfig.base.json` compartido. Install
  solo en la raíz (`pnpm install`); nunca lockfiles por paquete.
- `@nimgular/drift` NO va en el catalog: es `file:` a `drift/` hermano
  y la ruta relativa depende de la profundidad del paquete
  (`packages/ui/`: `../../../drift`; `apps/*/ui/`: `../../../../drift`). No está en
  npm y su `dist` no se versiona: con ese checkout ausente, `pnpm
  install` falla y eso es esperado (el lado Nimony no lo necesita).
- Imports cross-package explícitos con extensión (`@examples/ui/pages/
  Chat.tsx`): `allowImportingTsExtensions` está en la base a propósito.
- `pnpm run typecheck` y `pnpm run build` en la raíz cubren los tres
  paquetes; correrlos tras tocar cualquier cosa en `packages/ui/`.

## Verificar

```sh
make build && make test        # bootstrap + release + integración (curl)
pnpm install && pnpm run typecheck && pnpm run build
```

Un clon limpio (sin `deps/`, `nimony.paths`, `node_modules`) debe pasar
`sh bootstrap.sh <app>` + compilación de cada app; la UI además necesita
el checkout hermano `drift/`.
