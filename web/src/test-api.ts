import { vi } from 'vitest'
import type { RankedOffer } from './api'

type Answer = (body: Record<string, string>, url: URL) => Response | Promise<Response>

// Stands in for the API: one answer per "METHOD /path". Others fail the test.
export function fakeApi(answers: Record<string, Answer>) {
  const routes: Record<string, Answer> = {
    'GET /session': () => Response.json({ email: null }),
    ...answers,
  }
  const requests: { route: string; body: Record<string, string>; url: URL }[] = []

  vi.stubGlobal('fetch', async (path: string, { method = 'GET', body }: RequestInit = {}) => {
    const url = new URL(path, 'http://localhost')
    const route = `${method} ${url.pathname.replace(/^\/api/, '')}`
    const answer = routes[route]
    if (!answer) throw new Error(`Unexpected request: ${route}`)

    const sent = body ? JSON.parse(String(body)) : {}
    requests.push({ route, body: sent, url })
    return answer(sent, url)
  })

  return { routes, sentTo: (route: string) => requests.filter((request) => request.route === route) }
}

export const noContent = () => new Response(null, { status: 204 })
export const rejected = (...fields: string[]) =>
  Response.json({ errors: Object.fromEntries(fields.map((field) => [field, ['is invalid']])) }, { status: 422 })

export const offer: RankedOffer = {
  code: 'ACME_01',
  name: 'Luz Simples',
  supplier: 'Acme',
  tariff_type: 'flat',
  ends_on: null,
  new_customer_discount: false,
  restricted: false,
  restrictions: null,
  yearly_cost: {
    total: '1016.94',
    energy: '820.0',
    power: '158.23',
    taxes: '38.71',
    mandatory_services: '0.0',
    discounts: '0.0',
  },
  yearly_saving: null,
}
