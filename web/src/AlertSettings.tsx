import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import type { SubmitEvent } from 'react'
import { fetchAlerts, saveAlertRule, type SavedHome } from './api'
import { ErrorMessage } from './ErrorMessage'
import { formatDay, formatEuros } from './format'
import { PriceField } from './PriceField'

const DEFAULT_MIN_SAVING = 50

export function AlertSettings({ home }: { home: SavedHome }) {
  return (
    <section className="panel">
      <h2>Avisos por email</h2>
      {home.contract ? (
        <AlertRuleForm home={home} />
      ) : (
        <p>Indique primeiro o contrato atual. Sem ele, não sabemos quanto pode poupar.</p>
      )}
      <SentAlerts homeId={home.id} />
    </section>
  )
}

function AlertRuleForm({ home }: { home: SavedHome }) {
  const queryClient = useQueryClient()
  const save = useMutation({
    mutationFn: (form: FormData) =>
      saveAlertRule(home.id, {
        min_yearly_saving: String(form.get('min_yearly_saving')),
        active: form.has('active'),
      }),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['homes'] }),
  })

  function handleSubmit(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault()
    save.mutate(new FormData(event.currentTarget))
  }

  return (
    <>
      <p>Comparamos as ofertas todos os dias. Não repetimos um aviso, a não ser que a poupança aumente 10 €.</p>
      {/* "Guardado" would be wrong once a value changes again. */}
      <form className="form" onSubmit={handleSubmit} onChange={() => save.reset()}>
        <label className="checkbox">
          <input type="checkbox" name="active" defaultChecked={home.alert_rule?.active ?? false} />
          Receber avisos por email
        </label>
        <PriceField
          name="min_yearly_saving"
          label="Avisar quando puder poupar pelo menos"
          unit="€/ano"
          max={5000}
          initialValue={home.alert_rule ? Number(home.alert_rule.min_yearly_saving) : DEFAULT_MIN_SAVING}
        />
        <button type="submit" disabled={save.isPending}>
          Guardar avisos
        </button>
        <p role="status">{save.isSuccess && 'Guardado.'}</p>
        <ErrorMessage error={save.error} messages={{ 422: 'Indique um valor acima de 0 € e até 5000 €.' }} />
      </form>
    </>
  )
}

function SentAlerts({ homeId }: { homeId: number }) {
  const alerts = useQuery({ queryKey: ['alerts', homeId], queryFn: () => fetchAlerts(homeId) })

  if (alerts.isError) return <ErrorMessage error={alerts.error} />
  if (!alerts.data?.length) return null

  return (
    <>
      <h3>Avisos enviados</h3>
      <ul className="sent-alerts">
        {alerts.data.map(({ id, sent_at, yearly_saving, offer }) => (
          <li key={id}>
            {formatDay(sent_at)}: {offer.supplier}, {offer.name}. Poupança de {formatEuros(yearly_saving)} por ano.
          </li>
        ))}
      </ul>
    </>
  )
}
