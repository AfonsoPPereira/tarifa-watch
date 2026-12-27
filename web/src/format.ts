import type { Home } from './api'

const euroFormat = new Intl.NumberFormat('pt-PT', { style: 'currency', currency: 'EUR' })
const numberFormat = new Intl.NumberFormat('pt-PT')
// The API sends dates without a time. UTC keeps them on the same day everywhere.
const dateFormat = new Intl.DateTimeFormat('pt-PT', { dateStyle: 'long', timeZone: 'UTC' })
const dayFormat = new Intl.DateTimeFormat('pt-PT', { dateStyle: 'long' })

export const formatEuros = (amount: string | number) => euroFormat.format(Number(amount))
export const formatNumber = (value: string | number) => numberFormat.format(Number(value))
export const formatDate = (isoDate: string) => dateFormat.format(new Date(isoDate))
// For moments, which fall on a day of the reader's own time zone.
export const formatDay = (isoTime: string) => dayFormat.format(new Date(isoTime))

// For example "6,9 kVA e 5000 kWh por ano".
export function describeHome(home: Home) {
  const consumption =
    home.tariff_type === 'flat'
      ? `${formatNumber(home.yearly_kwh)} kWh por ano`
      : `${formatNumber(home.yearly_kwh_peak)} kWh fora de vazio e ${formatNumber(home.yearly_kwh_off_peak)} kWh em vazio por ano`

  return `${formatNumber(home.contracted_power_kva)} kVA e ${consumption}`
}
