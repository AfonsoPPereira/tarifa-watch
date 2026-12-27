import { MutationCache, QueryCache, QueryClient } from '@tanstack/react-query'
import { ApiError } from './api'

export function createQueryClient() {
  // A session that ended elsewhere, or after 30 days, brings back the public page.
  const onError = (error: Error) => {
    if (error instanceof ApiError && error.status === 401) client.setQueryData(['session'], { email: null })
  }

  const client: QueryClient = new QueryClient({
    queryCache: new QueryCache({ onError }),
    mutationCache: new MutationCache({ onError }),
    defaultOptions: {
      // Only lost connections and server faults are worth another try.
      queries: { retry: (count, error) => count < 2 && !(error instanceof ApiError && error.status < 500) },
    },
  })
  return client
}
