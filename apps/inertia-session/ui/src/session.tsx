import { createInertiaApp } from '@nimgular/drift'
import type { InertiaComponent } from '@nimgular/drift'
import '@examples/ui/app.css'
import Subscribe from '@examples/ui/pages/Session.tsx'

const pages: Record<string, InertiaComponent> = {
  Session: Subscribe as InertiaComponent,
}

createInertiaApp({
  resolve: (name) => {
    const page = pages[name]
    if (!page) throw new Error(`drift: unknown page "${name}" in the session example`)
    return page
  },
  progress: { color: '#7c9cff' },
  title: (title) => (title ? `${title} · Nimony session` : 'Nimony session'),
})
