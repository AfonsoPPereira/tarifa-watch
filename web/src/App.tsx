import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { fetchRanking, fetchSession, logOut } from './api'
import { AuthForm } from './AuthForm'
import { ErrorMessage } from './ErrorMessage'
import { HomeForm } from './HomeForm'
import { MyHome } from './MyHome'
import { RankingResults } from './RankingResults'
import { useFocusOnChange } from './useFocusOnChange'

export default function App() {
  const [isLoggingIn, setIsLoggingIn] = useState(false)
  const queryClient = useQueryClient()
  // If this fails, the public page still works.
  const session = useQuery({ queryKey: ['session'], queryFn: fetchSession, staleTime: Infinity })
  const email = session.data?.email
  const title = useFocusOnChange<HTMLHeadingElement>(
    session.isPending ? undefined : email ? 'home' : isLoggingIn ? 'login' : 'public',
  )
  // A mutation, because it runs on submit and the same home can be sent again.
  const ranking = useMutation({ mutationFn: fetchRanking })
  const leave = useMutation({
    mutationFn: logOut,
    onSuccess: () => {
      setIsLoggingIn(false)
      ranking.reset()
      // Nothing of this account may stay for the next person on this browser.
      queryClient.removeQueries({ predicate: ({ queryKey }) => queryKey[0] !== 'session' })
      queryClient.setQueryData(['session'], { email: null })
    },
  })

  return (
    <>
      <header>
        <div className="top">
          <p className="brand">Tarifa Watch</p>
          {/* Keys, or React would turn one button into the other and keep its focus. */}
          {email ? (
            <button key="leave" type="button" className="link" disabled={leave.isPending} onClick={() => leave.mutate()}>
              Sair
            </button>
          ) : (
            !isLoggingIn && (
              <button key="enter" type="button" className="link" onClick={() => setIsLoggingIn(true)}>
                Entrar
              </button>
            )
          )}
        </div>
        <ErrorMessage error={leave.error} />
        {email ? (
          <>
            <h1 ref={title} tabIndex={-1}>A minha casa</h1>
            <p className="summary">{email}</p>
          </>
        ) : (
          <>
            <h1 ref={title} tabIndex={-1}>Quanto pagaria pela eletricidade noutro comercializador?</h1>
            <p>
              Descreva a sua casa e veja as 5 ofertas com o custo anual mais baixo. Só precisa de conta para guardar a
              casa e comparar com o seu contrato.
            </p>
          </>
        )}
      </header>

      <main>
        {email ? (
          <MyHome triedHome={ranking.variables} />
        ) : isLoggingIn ? (
          <AuthForm onCancel={() => setIsLoggingIn(false)} />
        ) : (
          <>
            <HomeForm
              onSubmit={ranking.mutate}
              isPending={ranking.isPending}
              submitLabel="Ver as 5 mais baratas"
              initialHome={ranking.variables}
            />
            <ErrorMessage error={ranking.error} />
            {ranking.isSuccess && <RankingResults ranking={ranking.data} home={ranking.variables} takesFocus />}
          </>
        )}
      </main>

      <footer>
        <h2>O que este cálculo considera</h2>
        <ul>
          <li>Só casas em Portugal continental e só eletricidade.</li>
          <li>Não considera a tarifa social nem o IVA reduzido das famílias numerosas.</li>
          <li>Mostra no máximo uma oferta por comercializador e deixa de fora as de preço indexado.</li>
          <li>É uma estimativa. Confirme sempre as condições com o comercializador.</li>
        </ul>
        {!email && <p>Sem conta, os dados da casa servem só para este cálculo. A aplicação não os guarda.</p>}
        <p>
          Dados publicados no{' '}
          <a href="https://simuladorprecos.erse.pt/">simulador de preços da ERSE</a>. Projeto independente, sem
          ligação à ERSE.
        </p>
      </footer>
    </>
  )
}
