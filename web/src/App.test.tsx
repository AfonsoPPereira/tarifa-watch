import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, beforeEach, expect, it, vi } from 'vitest'
import type { RankedOffer } from './api'
import App from './App'

const fetchMock = vi.fn<typeof fetch>()

beforeEach(() => {
  vi.stubGlobal('fetch', fetchMock)
})

afterEach(() => {
  vi.unstubAllGlobals()
  fetchMock.mockReset()
})

const offer: RankedOffer = {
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
}

function answerWith(...offers: RankedOffer[]) {
  fetchMock.mockImplementation(async () => Response.json({ data_date: '2026-12-27', offers }))
}

function renderApp() {
  render(
    <QueryClientProvider client={new QueryClient()}>
      <App />
    </QueryClientProvider>,
  )
  return userEvent.setup()
}

async function submitFlatHome(user: ReturnType<typeof userEvent.setup>) {
  await user.type(screen.getByLabelText('Consumo por ano'), '5000')
  await user.click(screen.getByRole('button'))
}

function requestedParams() {
  const url = new URL(String(fetchMock.mock.lastCall?.[0]), 'http://localhost')
  expect(url.pathname).toBe('/api/ranking')
  return Object.fromEntries(url.searchParams)
}

// Intl separates the amount and the euro sign with a non-breaking space.
const text = (element: HTMLElement) => element.textContent.replace(/\u00a0/g, ' ')

it('asks for the ranking of a flat-tariff home', async () => {
  answerWith(offer)
  const user = renderApp()

  await user.selectOptions(screen.getByLabelText('Potência contratada'), '3,45 kVA')
  await submitFlatHome(user)

  await screen.findByText('Acme')
  expect(requestedParams()).toEqual({ contracted_power_kva: '3.45', tariff_type: 'flat', yearly_kwh: '5000' })
})

it('asks for both consumptions of a two-period home', async () => {
  answerWith(offer)
  const user = renderApp()

  await user.click(screen.getByLabelText('Bi-horária'))
  await user.type(screen.getByLabelText('Fora de vazio, por ano'), '3000')
  await user.type(screen.getByLabelText('Vazio, por ano'), '2000')
  await user.click(screen.getByRole('button'))

  await screen.findByText('Acme')
  expect(requestedParams()).toEqual({
    contracted_power_kva: '6.9',
    tariff_type: 'two_period',
    yearly_kwh_peak: '3000',
    yearly_kwh_off_peak: '2000',
  })
})

it('does not send the form without consumption', async () => {
  const user = renderApp()

  await user.click(screen.getByRole('button'))

  expect(fetchMock).not.toHaveBeenCalled()
})

it('shows the offers in order, with costs and data date, and moves focus to them', async () => {
  answerWith(offer, { ...offer, code: 'BRISA_01', supplier: 'Brisa' })
  await submitFlatHome(renderApp())

  const heading = await screen.findByRole('heading', { name: 'As ofertas mais baratas' })
  expect(heading).toHaveFocus()
  expect(screen.getByText('Dados da ERSE verificados a 27 de dezembro de 2026.')).toBeInTheDocument()
  expect(screen.getAllByRole('heading', { level: 3 }).map((h) => h.textContent)).toEqual(['Acme', 'Brisa'])

  const card = screen.getByText('Acme').closest('li')!
  expect(text(card)).toContain('1016,94 € por ano')
  expect(text(card)).toContain('cerca de 84,75 € por mês')
  expect(within(card).queryByText('Descontos')).not.toBeInTheDocument()
})

it('points out discounts for new customers, restrictions and deadlines', async () => {
  answerWith({
    ...offer,
    ends_on: '2026-12-31',
    new_customer_discount: true,
    restricted: true,
    restrictions: 'Para sócios',
    yearly_cost: { ...offer.yearly_cost, discounts: '30.0' },
  })
  await submitFlatHome(renderApp())

  const card = (await screen.findByText('Acme')).closest('li')!
  expect(card).toHaveTextContent('desconto só para novos clientes')
  expect(card).toHaveTextContent('Tem condições de adesão: Para sócios')
  expect(card).toHaveTextContent('Adesão até 31 de dezembro de 2026')
  expect(text(within(card).getByText('Descontos').parentElement!)).toBe('Descontos-30,00 €')
})

it('says so when there are no offers', async () => {
  answerWith()
  await submitFlatHome(renderApp())

  expect(await screen.findByText('Não encontrámos ofertas para esta casa')).toBeInTheDocument()
})

it.each([
  [422, 'Confirme a potência e o consumo'],
  [503, 'Ainda não temos ofertas carregadas'],
  [500, 'Não foi possível calcular agora'],
])('explains a %i answer', async (status, message) => {
  fetchMock.mockResolvedValue(new Response(null, { status }))
  await submitFlatHome(renderApp())

  expect(await screen.findByRole('alert')).toHaveTextContent(message)
})

it('recovers from a lost connection when the form is sent again', async () => {
  fetchMock.mockRejectedValueOnce(new TypeError('Failed to fetch'))
  const user = renderApp()
  await submitFlatHome(user)
  expect(await screen.findByRole('alert')).toBeInTheDocument()

  answerWith(offer)
  await user.click(screen.getByRole('button'))

  expect(await screen.findByText('Acme')).toBeInTheDocument()
  expect(screen.queryByRole('alert')).not.toBeInTheDocument()
})
