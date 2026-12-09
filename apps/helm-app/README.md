# helm-app

Sesiones server-side con helm + CSRF de anchor, con store SQLite vía
breeze. Contador de visitas en sesión: cada visita suma, el token CSRF
protege el POST de reset, y todo persiste en `sessions.db`.

## Correr

```sh
cp .env.example .env   # opcional: STRATUS_PORT y ANCHOR_COOKIE_KEY
./run.sh               # bootstrapea si falta, compila y corre en :8099
```

O manual, desde la raíz del repo:

```sh
sh bootstrap.sh helm-app
cd apps/helm-app && nimony c -o:../../bin/helm-app src/main.nim && ../../bin/helm-app
```

`run.sh` deja el binario en la raíz (`bin/helm-app`) y ejecuta
con cwd en esta carpeta: ahí viven `.env` y `sessions.db`.

## Probar

```sh
curl -c /tmp/jar -s localhost:8099/          # visits=1
curl -b /tmp/jar -s localhost:8099/          # visits=2
TOKEN=$(curl -b /tmp/jar -s localhost:8099/csrf)
curl -b /tmp/jar -X POST -H "X-XSRF-TOKEN: $TOKEN" \
     -H "Origin: http://localhost:8099" localhost:8099/reset
```

Rutas: `/`, `/csrf`, `/reset`, `/health`. Usa la policy de cookies de
desarrollo (sin `Secure`) para correr en http://localhost; en producción
usar `productionSessionConfig()` + `csrfConfig(...)` y servir por HTTPS.
El manejo de `.env` (salir si falta) es de `loam/boot`, no del kernel.
