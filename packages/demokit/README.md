# demokit

Paquete Nimony interno del monorepo (no se publica): el único código que
los demos Inertia comparten textual. Vive en `packages/` y se consume
por link file en `deps/` (ver `bootstrap.sh` en la raíz); nunca se clona.

## API

- `portFromEnv(fallback: uint16): uint16` — `STRATUS_PORT` o el fallback
  si falta o no parsea.
- `entryFromEnv(fallback: string): string` — `STRATUS_INERTIA_ENTRY` o
  el fallback. Es el entry de Vite que el shell Inertia debe cargar.
- `installConsoleLogger()` — instala un `newConsoleLogger()` en
  `std/logging` (los handlers son thread-local: llamar antes de servir).

Fuera de alcance a propósito: política de arranque (cargar `.env`,
salir con error). Eso es `loam/boot` en cada ejecutable
(helm-app e inertia-* hacen `loadOrExit(@[".env"])` al boot):
`loadEnv` aplica el archivo al proceso —el env del proceso gana
sobre el archivo— y recién ahí estos helpers leen con `getEnv`. El
core de loam y el kernel de stratus no saben nada de esto.

Si un helper nuevo lo usa una sola app, va en esa app, no acá. Esto solo
crece cuando dos o más demos lo comparten de verdad.
