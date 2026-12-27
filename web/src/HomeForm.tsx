import { useState, type SubmitEvent } from 'react'
import type { Home } from './api'
import { formatNumber } from './format'

const POWERS = ['1.15', '2.3', '3.45', '4.6', '5.75', '6.9', '10.35', '13.8', '17.25', '20.7']

type Props = {
  onSubmit: (home: Home) => void
  isPending: boolean
  submitLabel: string
  initialHome?: Home
}

export function HomeForm({ onSubmit, isPending, submitLabel, initialHome }: Props) {
  const [tariffType, setTariffType] = useState<Home['tariff_type']>(initialHome?.tariff_type ?? 'flat')
  const flat = initialHome?.tariff_type === 'flat' ? initialHome : undefined
  const twoPeriod = initialHome?.tariff_type === 'two_period' ? initialHome : undefined

  function handleSubmit(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault()
    // The field names are the API's parameter names.
    onSubmit(Object.fromEntries(new FormData(event.currentTarget)) as Home)
  }

  return (
    <form className="panel form" onSubmit={handleSubmit}>
      <div className="field">
        <label htmlFor="power">Potência contratada</label>
        <select
          id="power"
          name="contracted_power_kva"
          defaultValue={initialHome?.contracted_power_kva ?? '6.9'}
          aria-describedby="power-help"
        >
          {POWERS.map((power) => (
            <option key={power} value={power}>
              {formatNumber(power)} kVA
            </option>
          ))}
        </select>
        <p id="power-help" className="help">
          Está na fatura, junto aos dados do contrato.
        </p>
      </div>

      <fieldset className="field">
        <legend>Tarifa atual</legend>
        <div className="choices">
          <label>
            <input
              type="radio"
              name="tariff_type"
              value="flat"
              checked={tariffType === 'flat'}
              onChange={() => setTariffType('flat')}
            />
            Simples
          </label>
          <label>
            <input
              type="radio"
              name="tariff_type"
              value="two_period"
              checked={tariffType === 'two_period'}
              onChange={() => setTariffType('two_period')}
            />
            Bi-horária
          </label>
        </div>
      </fieldset>

      {tariffType === 'flat' ? (
        <ConsumptionField key="flat" name="yearly_kwh" label="Consumo por ano" initialValue={flat?.yearly_kwh} />
      ) : (
        <div className="field-pair" key="two_period">
          <ConsumptionField
            name="yearly_kwh_peak"
            label="Fora de vazio, por ano"
            initialValue={twoPeriod?.yearly_kwh_peak}
          />
          <ConsumptionField
            name="yearly_kwh_off_peak"
            label="Vazio, por ano"
            initialValue={twoPeriod?.yearly_kwh_off_peak}
          />
        </div>
      )}
      <p id="consumption-help" className="help">
        Some os kWh das faturas dos últimos 12 meses. Se só souber um mês, multiplique por 12.
      </p>

      <button type="submit" disabled={isPending}>
        {isPending ? 'Um momento…' : submitLabel}
      </button>
    </form>
  )
}

type ConsumptionFieldProps = { name: string; label: string; initialValue?: string }

function ConsumptionField({ name, label, initialValue }: ConsumptionFieldProps) {
  return (
    <div className="field">
      <label htmlFor={name}>{label}</label>
      <div className="with-unit">
        <input
          id={name}
          name={name}
          type="number"
          inputMode="numeric"
          min="0"
          max="100000"
          required
          // Number() turns the API's "5000.0" into 5000.
          defaultValue={initialValue && Number(initialValue)}
          aria-describedby="consumption-help"
        />
        <span>kWh</span>
      </div>
    </div>
  )
}
