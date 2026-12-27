import { ApiError } from './api'

type Props = { error: Error | null; messages?: Record<number, string> }

const MESSAGES: Record<number, string> = {
  422: 'Há valores que não conseguimos usar. Confirme a potência e o consumo.',
  429: 'Demasiadas tentativas. Espere alguns minutos.',
  503: 'Ainda não temos ofertas carregadas. Tente mais tarde.',
}

// messages replaces the default text of some API statuses.
export function ErrorMessage({ error, messages }: Props) {
  if (!error) return null

  const status = error instanceof ApiError ? error.status : 0
  return (
    <p role="alert" className="error">
      {messages?.[status] ??
        MESSAGES[status] ??
        'Não foi possível concluir o pedido. Verifique a ligação e tente outra vez.'}
    </p>
  )
}
