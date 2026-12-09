# @examples/ui (packages/ui)

Core pnpm compartido de la UI del monorepo: las pages y views que usan
los demos Inertia, el CSS y los tipos, más la factory de Vite. No es una
app: no tiene server propio (sí, para typecheck/build propios, el entry
`src/views/app.tsx` estilo demo completo de stratus).

## Exports

- `@examples/ui/pages/*` → `src/pages/*` (pages Inertia: Chat, Session,
  Subscribe, Home, Users, Feed, Labs…)
- `@examples/ui/views/*` → `src/views/*` (Layout, InertiaLog, entries)
- `@examples/ui/app.css` → `src/views/app.css`
- `@examples/ui/vite` → `src/vite.ts` (factory `demoConfig(entry)`)

Cada app Inertia tiene su paquete mínimo en `apps/<app>/ui/` con su
entry (`live.tsx`, `session.tsx`) y un `vite.config.ts` de una línea
sobre la factory. Las pages nuevas van acá (`src/pages/`), no a la app.

## Uso

```sh
pnpm install             # en la raíz del repo (workspace completo)
pnpm run typecheck       # raíz: tsc en los 3 paquetes del workspace
pnpm run build           # raíz: vite build en los 3 paquetes
```

O solo este paquete: `pnpm --filter @examples/ui run typecheck`.

Dependencias compartidas por `catalog:` en `pnpm-workspace.yaml`
(`tsconfig.base.json` en la raíz). Excepción: `@nimgular/drift` es
`file:` al checkout hermano `drift/` porque no está publicado en npm;
ver el plan 08 del workspace (`nimony/plans/08-drift-npm-publish.md`).
