import { createInertiaApp, pulseLive } from '@nimgular/drift'
import type { InertiaComponent } from '@nimgular/drift'
import '@examples/ui/app.css'
import Chat from '@examples/ui/pages/Chat.tsx'

const pages: Record<string, InertiaComponent> = {
  Chat: Chat as InertiaComponent,
}

createInertiaApp({
  resolve: (name) => {
    const page = pages[name]
    if (!page) throw new Error(`drift: unknown page "${name}" in the live example`)
    return page
  },
  live: pulseLive('/live'),
  progress: { color: '#7c9cff' },
  title: (title) => (title ? `${title} · Nimony live` : 'Nimony live'),
})
