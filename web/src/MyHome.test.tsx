import { screen, waitFor, within } from '@testing-library/react'
import { afterEach, expect, it, vi } from 'vitest'
import type { AlertRule, Contract, SavedHome } from './api'
import { fakeApi, noContent, offer, rejected } from './test-api'
import { renderApp, text } from './test-render'

afterEach(() => vi.unstubAllGlobals())

const contract: Contract = {
  power_per_day: '0.4',
  flat_per_kwh: '0.2',
  peak_per_kwh: null,
  off_peak_per_kwh: null,
  mandatory_services_per_year: '0.0',
  offer: null,
}
const home: SavedHome = {
  id: 7,
  contracted_power_kva: '6.9',
  tariff_type: 'flat',
  yearly_kwh: '5000.0',
  contract: null,
  alert_rule: null,
}

// An account whose saved home changes like in the real API.
function account({ saved, loggedIn = true }: { saved?: SavedHome; loggedIn?: boolean } = {}) {
  let current = saved
  const api = fakeApi({
    'GET /session': () => Response.json({ email: loggedIn ? 'ana@example.com' : null }),
    'DELETE /session': noContent,
    'GET /homes': () => Response.json(current ? [current] : []),
    'POST /homes': (body) => {
      current = { ...home, ...body } as SavedHome
      return Response.json(current, { status: 201 })
    },
    'PATCH /homes/7': (body) => {
      current = { ...current, ...body } as SavedHome
      return Response.json(current)
    },
    'PUT /homes/7/contract': () => {
      current = { ...current!, contract }
      return noContent()
    },
    'DELETE /homes/7/contract': () => {
      current = { ...current!, contract: null }
      return noContent()
    },
    'PUT /homes/7/alert_rule': (body) => {
      current = { ...current!, alert_rule: body as unknown as AlertRule }
      return noContent()
    },
    'GET /homes/7/alerts': () => Response.json([]),
    'GET /homes/7/ranking': () =>
      Response.json({
        data_date: '2026-12-27',
        current_cost: current?.contract ? { ...offer.yearly_cost, total: '1200.0' } : null,
        offers: [{ ...offer, yearly_saving: current?.contract ? '183.06' : null }],
      }),
    'GET /offers': () =>
      Response.json([
        { code: 'ACME_01', name: 'Luz Simples', supplier: 'Acme', indexed: false },
        { code: 'BRISA_01', name: 'Mercado', supplier: 'Brisa', indexed: true },
      ]),
  })
  return api
}

it('creates an account and keeps the home already typed in', async () => {
  const api = account({ loggedIn: false })
  api.routes['GET /ranking'] = () => Response.json({ data_date: '2026-12-27', current_cost: null, offers: [offer] })
  api.routes['POST /user'] = ({ email }) => Response.json({ email }, { status: 201 })
  const user = renderApp()

  await user.type(screen.getByLabelText('Consumo por ano'), '4200')
  await user.click(screen.getByRole('button', { name: 'Ver as 5 mais baratas' }))
  await screen.findByText('Acme')
  await user.click(screen.getByRole('button', { name: 'Entrar' }))
  await user.click(screen.getByRole('button', { name: 'Ainda não tenho conta' }))
  await user.type(screen.getByLabelText('Email'), 'ana@example.com')
  await user.type(screen.getByLabelText('Palavra-passe'), 'correct horse battery')
  await user.click(screen.getByRole('button', { name: 'Criar conta' }))

  expect(await screen.findByLabelText('Consumo por ano')).toHaveValue(4200)
  await user.click(screen.getByRole('button', { name: 'Guardar casa' }))

  expect(await screen.findByText('6,9 kVA e 4200 kWh por ano')).toBeInTheDocument()
  expect(api.sentTo('POST /homes')[0].body).toEqual({
    contracted_power_kva: '6.9',
    tariff_type: 'flat',
    yearly_kwh: '4200',
  })
})

it.each([
  [() => new Response(null, { status: 401 }), 'Email ou palavra-passe errados'],
  [() => new Response(null, { status: 429 }), 'Demasiadas tentativas'],
])('explains a failed login', async (answer, message) => {
  account({ loggedIn: false }).routes['POST /session'] = answer
  const user = renderApp()

  await user.click(await screen.findByRole('button', { name: 'Entrar' }))
  await user.type(screen.getByLabelText('Email'), 'ana@example.com')
  await user.type(screen.getByLabelText('Palavra-passe'), 'wrong')
  await user.click(screen.getByRole('button', { name: 'Entrar' }))

  expect(await screen.findByRole('alert')).toHaveTextContent(message)
})

it('shows the saving after a contract is picked from the list', async () => {
  const api = account({ saved: home })
  const user = renderApp()

  await screen.findByRole('option', { name: 'Mercado (indexada)' })
  expect(screen.queryByText(/Poupa/)).not.toBeInTheDocument()
  await user.selectOptions(screen.getByLabelText('Oferta contratada'), 'Luz Simples')
  await user.click(screen.getByRole('button', { name: 'Guardar contrato' }))

  expect(text(await screen.findByText(/^Poupa/))).toBe('Poupa 183,06 € por ano')
  expect(screen.getByText('Contrato atual').closest('section')).toHaveTextContent('1200,00')
  expect(api.sentTo('PUT /homes/7/contract')[0].body).toEqual({ offer_code: 'ACME_01' })
})

it('saves the prices typed from the bill of a two-period home', async () => {
  const api = account({
    saved: { ...home, tariff_type: 'two_period', yearly_kwh_peak: '3000.0', yearly_kwh_off_peak: '2000.0' } as SavedHome,
  })
  const user = renderApp()

  await user.click(await screen.findByLabelText('Da fatura'))
  await user.type(screen.getByLabelText('Potência'), '0.35')
  await user.type(screen.getByLabelText('Energia fora de vazio'), '0.21')
  await user.type(screen.getByLabelText('Energia em vazio'), '0.11')
  await user.click(screen.getByRole('button', { name: 'Guardar contrato' }))

  await screen.findByText('Preços indicados a partir da fatura')
  expect(api.sentTo('PUT /homes/7/contract')[0].body).toEqual({
    power_per_day: '0.35',
    peak_per_kwh: '0.21',
    off_peak_per_kwh: '0.11',
    mandatory_services_per_year: '0',
  })
})

it('explains rejected prices', async () => {
  account({ saved: home }).routes['PUT /homes/7/contract'] = () => rejected('flat_per_kwh')
  const user = renderApp()

  await user.selectOptions(await screen.findByLabelText('Oferta contratada'), await screen.findByRole('option', { name: 'Luz Simples' }))
  await user.click(screen.getByRole('button', { name: 'Guardar contrato' }))

  expect(await screen.findByRole('alert')).toHaveTextContent('em euros, e não em cêntimos')
})

it('points out the current offer and the ones that save nothing', async () => {
  const api = account({ saved: { ...home, contract: { ...contract, offer } } })
  api.routes['GET /homes/7/ranking'] = () =>
    Response.json({
      data_date: '2026-12-27',
      current_cost: offer.yearly_cost,
      offers: [
        { ...offer, yearly_saving: '0.0' },
        { ...offer, code: 'BRISA_01', supplier: 'Brisa', yearly_saving: '-12.5' },
      ],
    })
  renderApp()

  const [current, other] = within(await screen.findByRole('list', { name: 'As ofertas mais baratas' }))
    .getAllByRole('heading', { level: 3 })
    .map((heading) => heading.closest('li')!)
  expect(current).toHaveTextContent('É a oferta do seu contrato atual')
  expect(other).toHaveTextContent('Não poupa em relação ao seu contrato')
})

it('changes the home, after warning about the contract', async () => {
  const api = account({ saved: { ...home, contract } })
  const user = renderApp()

  await user.click(await screen.findByRole('button', { name: 'Alterar casa' }))
  expect(screen.getByText(/terá de indicar outra vez o contrato/)).toBeInTheDocument()
  const consumption = screen.getByLabelText('Consumo por ano')
  expect(consumption).toHaveValue(5000)
  await user.clear(consumption)
  await user.type(consumption, '3000')
  await user.click(screen.getByRole('button', { name: 'Guardar casa' }))

  expect(await screen.findByText('6,9 kVA e 3000 kWh por ano')).toBeInTheDocument()
  await waitFor(() => expect(api.sentTo('GET /homes/7/ranking')).toHaveLength(2))
})

it('removes the contract', async () => {
  account({ saved: { ...home, contract } })
  const user = renderApp()

  await user.click(await screen.findByRole('button', { name: 'Remover contrato' }))

  expect(await screen.findByRole('button', { name: 'Guardar contrato' })).toBeInTheDocument()
})

it('goes back to an empty public page after logging out', async () => {
  account({ saved: home })
  const user = renderApp()

  await user.click(await screen.findByRole('button', { name: 'Sair' }))

  expect(await screen.findByLabelText('Consumo por ano')).toHaveValue(null)
  expect(screen.queryByText('ana@example.com')).not.toBeInTheDocument()
})

it('goes back to the public page when the session has expired', async () => {
  account().routes['GET /homes'] = () => new Response(null, { status: 401 })
  renderApp()

  expect(await screen.findByRole('button', { name: 'Ver as 5 mais baratas' })).toBeInTheDocument()
})

it('turns alerts on with a minimum saving, without ranking again', async () => {
  const api = account({ saved: { ...home, contract } })
  const user = renderApp()

  const amount = await screen.findByLabelText('Avisar quando puder poupar pelo menos')
  await screen.findByText(/^Poupa /)
  await user.clear(amount)
  await user.type(amount, '80')
  await user.click(screen.getByLabelText('Receber avisos por email'))
  await user.click(screen.getByRole('button', { name: 'Guardar avisos' }))

  expect(await screen.findByText('Guardado.')).toBeInTheDocument()
  expect(api.sentTo('PUT /homes/7/alert_rule')[0].body).toEqual({ min_yearly_saving: '80', active: true })
  await waitFor(() => expect(api.sentTo('GET /homes')).toHaveLength(2))
  expect(api.sentTo('GET /homes/7/ranking')).toHaveLength(1)
})

it('explains a rejected minimum saving', async () => {
  account({ saved: { ...home, contract } }).routes['PUT /homes/7/alert_rule'] = () => rejected('min_yearly_saving')
  const user = renderApp()

  await user.click(await screen.findByRole('button', { name: 'Guardar avisos' }))

  expect(await screen.findByRole('alert')).toHaveTextContent('Indique um valor acima de 0 €')
})

it('lists the alerts sent, and asks for a contract before offering more', async () => {
  account({ saved: home }).routes['GET /homes/7/alerts'] = () =>
    Response.json([
      {
        id: 1,
        sent_at: '2026-12-20T09:00:00.000+00:00',
        yearly_saving: '120.5',
        offer: { code: 'ACME_01', name: 'Luz Simples', supplier: 'Acme' },
      },
    ])
  renderApp()

  const item = (await screen.findByText(/20 de dezembro de 2026/)).closest('li')!
  expect(text(item)).toContain('Acme, Luz Simples. Poupança de 120,50 € por ano.')
  expect(screen.getByText(/Indique primeiro o contrato atual/)).toBeInTheDocument()
  expect(screen.queryByRole('button', { name: 'Guardar avisos' })).not.toBeInTheDocument()
})

it('keeps keyboard focus when a part of the page is replaced', async () => {
  account({ saved: { ...home, contract } })
  const user = renderApp()

  await user.click(await screen.findByRole('button', { name: 'Alterar casa' }))
  expect(screen.getByRole('heading', { name: 'Alterar casa' })).toHaveFocus()
  await user.click(screen.getByRole('button', { name: 'Cancelar' }))
  expect(screen.getByRole('heading', { name: 'Casa' })).toHaveFocus()

  await user.click(screen.getByRole('button', { name: 'Remover contrato' }))
  await screen.findByRole('button', { name: 'Guardar contrato' })
  expect(screen.getByRole('heading', { name: 'Contrato atual' })).toHaveFocus()

  await user.click(screen.getByRole('button', { name: 'Sair' }))
  expect(await screen.findByRole('heading', { level: 1, name: /^Quanto pagaria/ })).toHaveFocus()
  await user.click(screen.getByRole('button', { name: 'Entrar' }))
  expect(screen.getByLabelText('Email')).toHaveFocus()
})

it('does not take focus when the page loads', async () => {
  account({ saved: { ...home, contract } })
  renderApp()

  await screen.findByText(/^Poupa /)
  expect(document.body).toHaveFocus()
})
