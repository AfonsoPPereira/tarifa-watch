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
}

export type Ranking = { data_date: string; offers: RankedOffer[] }

export class ApiError extends Error {
  readonly status: number

  constructor(status: number) {
    super(`The API answered ${status}`)
    this.status = status
  }
}

export async function fetchRanking(home: Home): Promise<Ranking> {
  const response = await fetch(`/api/ranking?${new URLSearchParams(home)}`)
  if (!response.ok) throw new ApiError(response.status)

  return response.json()
}
