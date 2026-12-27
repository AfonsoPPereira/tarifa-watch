import { screen, within } from '@testing-library/react'
import type { UserEvent } from '@testing-library/user-event'
import { afterEach, expect, it, vi } from 'vitest'
import type { RankedOffer } from './api'
import { fakeApi, offer, rejected } from './test-api'
import { renderApp, text } from './test-render'

afterEach(() => vi.unstubAllGlobals())

const answerWith = (...offers: RankedOffer[]) =>
  fakeApi({ 'GET /ranking': () => Response.json({ data_date: '2026-12-27', current_cost: null, offers }) })

const submit = (user: UserEvent) => user.click(screen.getByRole('button', { name: 'Ver as 5 mais baratas' }))

async function submitFlatHome(user: UserEvent) {
  await user.type(screen.getByLabelText('Consumo por ano'), '5000')
  await submit(user)
}

const requestedParams = (api: ReturnType<typeof fakeApi>) =>
  Object.fromEntries(api.sentTo('GET /ranking').at(-1)!.url.searchParams)

it('asks for the ranking of a flat-tariff home', async () => {
  const api = answerWith(offer)
  const user = renderApp()

  await user.selectOptions(screen.getByLabelText('Potência contratada'), '3,45 kVA')
  await submitFlatHome(user)

  await screen.findByText('Acme')
  expect(requestedParams(api)).toEqual({ contracted_power_kva: '3.45', tariff_type: 'flat', yearly_kwh: '5000' })
})

it('asks for both consumptions of a two-period home', async () => {
  const api = answerWith(offer)
  const user = renderApp()

  await user.click(screen.getByLabelText('Bi-horária'))
  await user.type(screen.getByLabelText('Fora de vazio, por ano'), '3000')
  await user.type(screen.getByLabelText('Vazio, por ano'), '2000')
  await submit(user)

  await screen.findByText('Acme')
  expect(requestedParams(api)).toEqual({
    contracted_power_kva: '6.9',
    tariff_type: 'two_period',
    yearly_kwh_peak: '3000',
    yearly_kwh_off_peak: '2000',
  })
})

it('does not send the form without consumption', async () => {
  const api = answerWith(offer)
  const user = renderApp()

  await submit(user)

  expect(api.sentTo('GET /ranking')).toEqual([])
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
  [500, 'Não foi possível concluir o pedido'],
])('explains a %i answer', async (status, message) => {
  fakeApi({ 'GET /ranking': () => (status === 422 ? rejected('yearly_kwh') : new Response(null, { status })) })
  await submitFlatHome(renderApp())

  expect(await screen.findByRole('alert')).toHaveTextContent(message)
})

it('recovers from a lost connection when the form is sent again', async () => {
  fakeApi({ 'GET /ranking': () => Promise.reject(new TypeError('Failed to fetch')) })
  const user = renderApp()
  await submitFlatHome(user)
  expect(await screen.findByRole('alert')).toBeInTheDocument()

  answerWith(offer)
  await submit(user)

  expect(await screen.findByText('Acme')).toBeInTheDocument()
  expect(screen.queryByRole('alert')).not.toBeInTheDocument()
})
