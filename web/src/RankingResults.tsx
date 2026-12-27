import { useEffect, useRef } from 'react'
import type { Home, RankedOffer, Ranking, YearlyCost } from './api'
import { formatDate, formatEuros, formatNumber } from './format'

const TARIFF_NAMES = { flat: 'Tarifa simples', two_period: 'Tarifa bi-horária' }

export function RankingResults({ ranking, home }: { ranking: Ranking; home: Home }) {
  const heading = useRef<HTMLHeadingElement>(null)

  // On a phone the results start below the screen. Focus scrolls to them and
  // makes screen readers announce them.
  useEffect(() => heading.current?.focus(), [ranking])

  return (
    <section className="results" aria-labelledby="results-title">
      <h2 id="results-title" ref={heading} tabIndex={-1}>
        {ranking.offers.length > 0 ? 'As ofertas mais baratas' : 'Não encontrámos ofertas para esta casa'}
      </h2>
      <p className="summary">{describeHome(home)}</p>
      <p className="summary">Dados da ERSE verificados a {formatDate(ranking.data_date)}.</p>

      <ol className="offers">
        {ranking.offers.map((offer) => (
          <OfferCard key={offer.code} offer={offer} />
        ))}
      </ol>
    </section>
  )
}

function OfferCard({ offer }: { offer: RankedOffer }) {
  const { total } = offer.yearly_cost

  return (
    <li className="offer">
      <div className="offer-head">
        <div>
          <h3>{offer.supplier}</h3>
          <p>{offer.name}</p>
        </div>
        <p className="price">
          <strong>{formatEuros(total)}</strong> por ano
          <small>cerca de {formatEuros(Number(total) / 12)} por mês</small>
        </p>
      </div>

      <ul className="conditions">
        <li>{TARIFF_NAMES[offer.tariff_type]}</li>
        {offer.ends_on && <li>Adesão até {formatDate(offer.ends_on)}</li>}
        {offer.new_customer_discount && (
          <li className="warning">Inclui desconto só para novos clientes. O preço pode subir quando acabar.</li>
        )}
        {offer.restricted && (
          <li className="warning">Tem condições de adesão{offer.restrictions && `: ${offer.restrictions}`}</li>
        )}
      </ul>

      <details>
        <summary>Ver as parcelas do custo</summary>
        <CostBreakdown cost={offer.yearly_cost} />
      </details>
    </li>
  )
}

function CostBreakdown({ cost }: { cost: YearlyCost }) {
  const parts: [string, number][] = [
    ['Energia', Number(cost.energy)],
    ['Potência contratada', Number(cost.power)],
    ['Imposto especial e audiovisual', Number(cost.taxes)],
    ['Serviços obrigatórios', Number(cost.mandatory_services)],
    ['Descontos', -Number(cost.discounts)],
  ]

  return (
    <dl className="breakdown">
      {parts
        .filter(([, amount]) => amount !== 0)
        .map(([label, amount]) => (
          <div key={label}>
            <dt>{label}</dt>
            <dd>{formatEuros(amount)}</dd>
          </div>
        ))}
      <div className="total">
        <dt>Total por ano, com IVA</dt>
        <dd>{formatEuros(cost.total)}</dd>
      </div>
    </dl>
  )
}

function describeHome(home: Home) {
  const consumption =
    home.tariff_type === 'flat'
      ? `${formatNumber(home.yearly_kwh)} kWh por ano`
      : `${formatNumber(home.yearly_kwh_peak)} kWh fora de vazio e ${formatNumber(home.yearly_kwh_off_peak)} kWh em vazio por ano`

  return `Para ${formatNumber(home.contracted_power_kva)} kVA e ${consumption}.`
}
