import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import {
  createHome,
  fetchHomeRanking,
  fetchHomes,
  removeContract,
  updateHome,
  type Contract,
  type Home,
  type SavedHome,
  type YearlyCost,
} from './api'
import { AlertSettings } from './AlertSettings'
import { ContractForm } from './ContractForm'
import { ErrorMessage } from './ErrorMessage'
import { describeHome, formatEuros } from './format'
import { HomeForm } from './HomeForm'
import { RankingResults } from './RankingResults'
import { useFocusOnChange } from './useFocusOnChange'

// The API allows several homes. This page shows the first one.
export function MyHome({ triedHome }: { triedHome?: Home }) {
  const [isEditing, setIsEditing] = useState(false)
  const queryClient = useQueryClient()
  const homes = useQuery({ queryKey: ['homes'], queryFn: fetchHomes })
  const home = homes.data?.[0]
  const save = useMutation({
    mutationFn: (details: Home) => (home ? updateHome(home.id, details) : createHome(details)),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['homes'] })
      setIsEditing(false)
    },
  })

  const isForm = !home || isEditing
  const title = useFocusOnChange<HTMLHeadingElement>(homes.isSuccess ? (isForm ? 'form' : 'summary') : undefined)

  if (homes.isPending) return <p>A carregar…</p>
  if (homes.isError) return <ErrorMessage error={homes.error} />

  if (isForm) {
    return (
      <>
        <h2 ref={title} tabIndex={-1}>
          {home ? 'Alterar casa' : 'Dados da casa'}
        </h2>
        {home?.contract && (
          <p className="notice">Se mudar a potência ou a tarifa, terá de indicar outra vez o contrato atual.</p>
        )}
        <HomeForm
          onSubmit={save.mutate}
          isPending={save.isPending}
          submitLabel="Guardar casa"
          initialHome={home ?? triedHome}
        />
        <ErrorMessage error={save.error} />
        {home && (
          <button type="button" className="link" onClick={() => setIsEditing(false)}>
            Cancelar
          </button>
        )}
      </>
    )
  }

  return (
    <>
      <section className="panel">
        <h2 ref={title} tabIndex={-1}>
          Casa
        </h2>
        <p>{describeHome(home)}</p>
        <button type="button" className="link" onClick={() => setIsEditing(true)}>
          Alterar casa
        </button>
      </section>
      <HomeOffers home={home} />
    </>
  )
}

function HomeOffers({ home }: { home: SavedHome }) {
  // The home is in the key, so a new contract or consumption asks again. The alert
  // rule does not change the ranking.
  const ranking = useQuery({ queryKey: ['ranking', { ...home, alert_rule: null }], queryFn: () => fetchHomeRanking(home.id) })

  return (
    <>
      <CurrentContract home={home} cost={ranking.data?.current_cost} />
      <AlertSettings home={home} />
      {ranking.isPending && <p>A calcular…</p>}
      <ErrorMessage error={ranking.error} />
      {ranking.isSuccess && (
        <RankingResults ranking={ranking.data} home={home} currentOfferCode={home.contract?.offer?.code} />
      )}
    </>
  )
}

function CurrentContract({ home, cost }: { home: SavedHome; cost?: YearlyCost | null }) {
  const [isEditing, setIsEditing] = useState(false)
  const queryClient = useQueryClient()
  const remove = useMutation({
    mutationFn: () => removeContract(home.id),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['homes'] }),
  })

  const title = useFocusOnChange<HTMLHeadingElement>(home.contract && !isEditing ? 'summary' : 'form')

  return (
    <section className="panel">
      <h2 ref={title} tabIndex={-1}>
        Contrato atual
      </h2>
      {home.contract && !isEditing ? (
        <>
          <p>{describeContract(home.contract)}</p>
          {cost && (
            <p className="price">
              <strong>{formatEuros(cost.total)}</strong> por ano, com IVA
            </p>
          )}
          <div className="actions">
            <button type="button" className="link" onClick={() => setIsEditing(true)}>
              Alterar contrato
            </button>
            <button type="button" className="link" disabled={remove.isPending} onClick={() => remove.mutate()}>
              Remover contrato
            </button>
          </div>
          <ErrorMessage error={remove.error} />
        </>
      ) : (
        <>
          <p>Indique o que paga agora para ver quanto pode poupar.</p>
          <ContractForm home={home} onDone={home.contract ? () => setIsEditing(false) : undefined} />
        </>
      )}
    </section>
  )
}

const describeContract = ({ offer }: Contract) =>
  offer ? `${offer.supplier}: ${offer.name}` : 'Preços indicados a partir da fatura'
