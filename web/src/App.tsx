import { useMutation } from '@tanstack/react-query'
import { ApiError, fetchRanking } from './api'
import { HomeForm } from './HomeForm'
import { RankingResults } from './RankingResults'

export default function App() {
  // A mutation, because it runs on submit and the same home can be sent again.
  const ranking = useMutation({ mutationFn: fetchRanking })

  return (
    <>
      <header>
        <p className="brand">Tarifa Watch</p>
        <h1>Quanto pagaria pela eletricidade noutro comercializador?</h1>
        <p>Descreva a sua casa e veja as 5 ofertas com o custo anual mais baixo. Não precisa de conta.</p>
      </header>

      <main>
        <HomeForm onSubmit={ranking.mutate} isPending={ranking.isPending} />
        {ranking.isError && (
          <p role="alert" className="error">
            {errorMessage(ranking.error)}
          </p>
        )}
        {ranking.isSuccess && <RankingResults ranking={ranking.data} home={ranking.variables} />}
      </main>

      <footer>
        <h2>O que este cálculo considera</h2>
        <ul>
          <li>Só casas em Portugal continental e só eletricidade.</li>
          <li>Não considera a tarifa social nem o IVA reduzido das famílias numerosas.</li>
          <li>Mostra no máximo uma oferta por comercializador e deixa de fora as de preço indexado.</li>
          <li>É uma estimativa. Confirme sempre as condições com o comercializador.</li>
        </ul>
        <p>Os dados da casa servem só para este cálculo. A aplicação não os guarda.</p>
        <p>
          Dados publicados no{' '}
          <a href="https://simuladorprecos.erse.pt/">simulador de preços da ERSE</a>. Projeto independente, sem
          ligação à ERSE.
        </p>
      </footer>
    </>
  )
}

function errorMessage(error: Error) {
  const status = error instanceof ApiError ? error.status : undefined
  if (status === 422) return 'Há valores que não conseguimos usar. Confirme a potência e o consumo.'
  if (status === 503) return 'Ainda não temos ofertas carregadas. Tente mais tarde.'
  return 'Não foi possível calcular agora. Verifique a ligação e tente outra vez.'
}
