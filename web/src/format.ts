const euroFormat = new Intl.NumberFormat('pt-PT', { style: 'currency', currency: 'EUR' })
const numberFormat = new Intl.NumberFormat('pt-PT')
// The API sends dates without a time. UTC keeps them on the same day everywhere.
const dateFormat = new Intl.DateTimeFormat('pt-PT', { dateStyle: 'long', timeZone: 'UTC' })

export const formatEuros = (amount: string | number) => euroFormat.format(Number(amount))
export const formatNumber = (value: string | number) => numberFormat.format(Number(value))
export const formatDate = (isoDate: string) => dateFormat.format(new Date(isoDate))
