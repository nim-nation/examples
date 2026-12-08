import solid from '@solidjs/vite-plugin'
import { defineConfig } from 'vite'
import type { UserConfig } from 'vite'

// Vite runs this file in Node; the project has no @types/node dependency.
declare const process: { env: Record<string, string | undefined> }

/**
 * Shared Vite config for the Inertia demos in this monorepo (core ui/ and
 * the per-app ui/ packages under apps/).
 *
 * Everything that is not a module or an asset belongs to the Nimony server,
 * exactly like drift's playground: the server renders the shell, Vite serves
 * the entry and the pages.
 */
export function demoConfig(input: string): UserConfig {
  const target = process.env.STRATUS_TARGET ?? 'http://localhost:8080'
  return defineConfig({
    plugins: [solid()],
    // One Vite per example can share a package; give each its own cache so
    // concurrent dep optimization does not race on rename.
    cacheDir: `.vite-${process.env.PORT ?? 5173}`,
    server: {
      port: Number(process.env.PORT ?? 5173),
      // Point the dev client at whichever Nimony example is running:
      //   STRATUS_TARGET=http://localhost:18084 pnpm dev
      proxy: {
        // Only the live socket upgrades. A general ws:true would also send
        // Vite's own HMR socket to the app server.
        '/live': {
          target,
          changeOrigin: true,
          ws: true,
        },
        '^/(?!src|@|node_modules|\\.vite)': {
          target,
          changeOrigin: true,
        },
      },
    },
    build: {
      outDir: 'dist',
      rollupOptions: {
        input,
        output: {
          entryFileNames: 'assets/app.js',
          chunkFileNames: 'assets/[name].js',
          assetFileNames: 'assets/[name][extname]',
        },
      },
    },
  })
}
