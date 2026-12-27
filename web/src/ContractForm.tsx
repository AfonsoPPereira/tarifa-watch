import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState, type SubmitEvent } from 'react'
import { fetchOffers, saveContract, type ContractInput, type OfferOption, type SavedHome } from './api'
import { ErrorMessage } from './ErrorMessage'

const ENERGY_FIELDS = {
  flat: [['flat_per_kwh', 'Energia']],
  two_period: [
    ['peak_per_kwh', 'Energia fora de vazio'],
    ['off_peak_per_kwh', 'Energia em vazio'],
  ],
}

type Props = { home: SavedHome; onDone?: () => void }

export function ContractForm({ home, onDone }: Props) {
  const [isTyped, setIsTyped] = useState(false)
  const queryClient = useQueryClient()
  const offers = useQuery({
    queryKey: ['offers', home.contracted_power_kva, home.tariff_type],
    queryFn: () => fetchOffers(home),
  })
  const save = useMutation({
    mutationFn: (contract: ContractInput) => saveContract(home.id, contract),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['homes'] })
      onDone?.()
    },
  })

  function handleSubmit(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault()
    save.mutate(Object.fromEntries(new FormData(event.currentTarget)) as ContractInput)
  }

  return (
    <form className="form" onSubmit={handleSubmit}>
      <fieldset className="field">
        <legend>Como quer indicar o contrato?</legend>
        <div className="choices">
          <label>
            <input type="radio" checked={!isTyped} onChange={() => setIsTyped(false)} />
            Da lista
          </label>
          <label>
            <input type="radio" checked={isTyped} onChange={() => setIsTyped(true)} />
            Da fatura
          </label>
        </div>
      </fieldset>

      {isTyped ? (
        <>
          <p className="help">Use os preços sem IVA que estão na fatura, já com descontos.</p>
          <PriceField name="power_per_day" label="Potência" unit="€/dia" max={10} />
          {ENERGY_FIELDS[home.tariff_type].map(([name, label]) => (
            <PriceField key={name} name={name} label={label} unit="€/kWh" max={1} />
          ))}
          <PriceField
            name="mandatory_services_per_year"
            label="Serviços obrigatórios, com IVA"
            unit="€/ano"
            max={5000}
            initialValue={0}
          />
        </>
      ) : (
        <div className="field">
          <label htmlFor="offer_code">Oferta contratada</label>
          <select id="offer_code" name="offer_code" defaultValue="" required aria-describedby="offer-help">
            <option value="" disabled>
              {offers.isPending ? 'A carregar…' : 'Escolha uma oferta'}
            </option>
            {bySupplier(offers.data ?? []).map(([supplier, options]) => (
              <optgroup key={supplier} label={supplier}>
                {options.map((offer) => (
                  <option key={offer.code} value={offer.code}>
                    {offer.name}
                    {offer.indexed && ' (indexada)'}
                  </option>
                ))}
              </optgroup>
            ))}
          </select>
          <p id="offer-help" className="help">
            Guardamos os preços de hoje desta oferta. Se os da sua fatura forem outros, escolha “Da fatura”.
          </p>
          <ErrorMessage error={offers.error} />
        </div>
      )}

      <ErrorMessage
        error={save.error}
        messages={{ 422: 'Há preços que não conseguimos usar. Confirme que estão em euros, e não em cêntimos.' }}
      />
      <button type="submit" disabled={save.isPending}>
        Guardar contrato
      </button>
      {onDone && (
        <button type="button" className="link" onClick={onDone}>
          Cancelar
        </button>
      )}
    </form>
  )
}

type PriceFieldProps = { name: string; label: string; unit: string; max: number; initialValue?: number }

function PriceField({ name, label, unit, max, initialValue }: PriceFieldProps) {
  return (
    <div className="field">
      <label htmlFor={name}>{label}</label>
      <div className="with-unit">
        <input
          id={name}
          name={name}
          type="number"
          inputMode="decimal"
          step="any"
          min="0"
          max={max}
          defaultValue={initialValue}
          required
        />
        <span>{unit}</span>
      </div>
    </div>
  )
}

// The API sorts the offers by supplier.
function bySupplier(offers: OfferOption[]) {
  const groups = new Map<string, OfferOption[]>()
  for (const offer of offers) groups.set(offer.supplier, [...(groups.get(offer.supplier) ?? []), offer])
  return [...groups]
}
