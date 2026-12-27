import { useEffect, useRef } from 'react'
import type { Home, RankedOffer, Ranking, YearlyCost } from './api'
import { describeHome, formatDate, formatEuros } from './format'

const TARIFF_NAMES = { flat: 'Tarifa simples', two_period: 'Tarifa bi-horária' }

type Props = {
  ranking: Ranking
  home: Home
  currentOfferCode?: string
  // Set when the results answer a form the user has just sent.
  takesFocus?: boolean
}

export function RankingResults({ ranking, home, currentOfferCode, takesFocus = false }: Props) {
  const heading = useRef<HTMLHeadingElement>(null)

  // On a phone the results start below the screen. Focus scrolls to them and
  // makes screen readers announce them.
  useEffect(() => {
    if (takesFocus) heading.current?.focus()
  }, [ranking, takesFocus])

  return (
    <section className="results" aria-labelledby="results-title">
      <h2 id="results-title" ref={heading} tabIndex={-1}>
        {ranking.offers.length > 0 ? 'As ofertas mais baratas' : 'Não encontrámos ofertas para esta casa'}
      </h2>
      <p className="summary">Para {describeHome(home)}.</p>
      <p className="summary">Dados da ERSE verificados a {formatDate(ranking.data_date)}.</p>

      <ol className="offers" aria-labelledby="results-title">
        {ranking.offers.map((offer) => (
          <OfferCard key={offer.code} offer={offer} isCurrent={offer.code === currentOfferCode} />
        ))}
      </ol>
    </section>
  )
}

function OfferCard({ offer, isCurrent }: { offer: RankedOffer; isCurrent: boolean }) {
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

      {isCurrent && <p className="saving">É a oferta do seu contrato atual.</p>}
      {!isCurrent && offer.yearly_saving && <Saving amount={Number(offer.yearly_saving)} />}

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

function Saving({ amount }: { amount: number }) {
  if (amount <= 0) return <p>Não poupa em relação ao seu contrato.</p>

  return <p className="saving">Poupa {formatEuros(amount)} por ano</p>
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
