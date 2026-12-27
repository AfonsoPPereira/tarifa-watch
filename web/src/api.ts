export type Home =
  | { contracted_power_kva: string; tariff_type: 'flat'; yearly_kwh: string }
  | {
      contracted_power_kva: string
      tariff_type: 'two_period'
      yearly_kwh_peak: string
      yearly_kwh_off_peak: string
    }

// Amounts are decimal strings in euros, VAT included.
export type YearlyCost = {
  total: string
  energy: string
  power: string
  taxes: string
  mandatory_services: string
  discounts: string
}

export type RankedOffer = {
  code: string
  name: string
  supplier: string
  tariff_type: 'flat' | 'two_period'
  ends_on: string | null
  new_customer_discount: boolean
  restricted: boolean
  restrictions: string | null
  yearly_cost: YearlyCost
  // Against the current contract. Negative when the offer costs more.
  yearly_saving: string | null
}

export type Ranking = { data_date: string; current_cost: YearlyCost | null; offers: RankedOffer[] }

export type Contract = {
  power_per_day: string
  flat_per_kwh: string | null
  peak_per_kwh: string | null
  off_peak_per_kwh: string | null
  mandatory_services_per_year: string
  offer: { code: string; name: string; supplier: string } | null
}

export type AlertRule = { min_yearly_saving: string; active: boolean }

export type SentAlert = {
  id: number
  sent_at: string
  yearly_saving: string
  offer: { code: string; name: string; supplier: string }
}

export type SavedHome = Home & { id: number; contract: Contract | null; alert_rule: AlertRule | null }

export type OfferOption = { code: string; name: string; supplier: string; indexed: boolean }

export type Credentials = { email: string; password: string }
export type Session = { email: string | null }

// An offer code, or the prices typed in, by API parameter name.
export type ContractInput = Record<string, string>

export class ApiError extends Error {
  readonly status: number
  // The names of the rejected fields, when the status is 422.
  readonly fields: string[]

  constructor(status: number, fields: string[] = []) {
    super(`The API answered ${status}`)
    this.status = status
    this.fields = fields
  }
}

async function request<T>(method: string, path: string, body?: object): Promise<T> {
  const response = await fetch(`/api${path}`, {
    method,
    headers: body && { 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body),
  })
  if (!response.ok) {
    const errors = response.status === 422 ? (await response.json()).errors : {}
    throw new ApiError(response.status, Object.keys(errors))
  }

  return response.status === 204 ? (undefined as T) : response.json()
}

export const fetchRanking = (home: Home) => request<Ranking>('GET', `/ranking?${new URLSearchParams(home)}`)

export const fetchSession = () => request<Session>('GET', '/session')
export const signUp = (credentials: Credentials) => request<Session>('POST', '/user', credentials)
export const logIn = (credentials: Credentials) => request<Session>('POST', '/session', credentials)
export const logOut = () => request<void>('DELETE', '/session')

export const fetchHomes = () => request<SavedHome[]>('GET', '/homes')
export const createHome = (home: Home) => request<SavedHome>('POST', '/homes', home)
export const updateHome = (id: number, home: Home) => request<SavedHome>('PATCH', `/homes/${id}`, home)
export const fetchHomeRanking = (id: number) => request<Ranking>('GET', `/homes/${id}/ranking`)
export const saveContract = (homeId: number, contract: ContractInput) =>
  request<void>('PUT', `/homes/${homeId}/contract`, contract)
export const removeContract = (homeId: number) => request<void>('DELETE', `/homes/${homeId}/contract`)

export const saveAlertRule = (homeId: number, rule: AlertRule) =>
  request<void>('PUT', `/homes/${homeId}/alert_rule`, rule)
export const fetchAlerts = (homeId: number) => request<SentAlert[]>('GET', `/homes/${homeId}/alerts`)

export const fetchOffers = ({ contracted_power_kva, tariff_type }: Home) =>
  request<OfferOption[]>('GET', `/offers?${new URLSearchParams({ contracted_power_kva, tariff_type })}`)
