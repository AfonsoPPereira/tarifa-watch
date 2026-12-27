import { QueryClientProvider } from '@tanstack/react-query'
import { render } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import App from './App'
import { createQueryClient } from './queryClient'

export function renderApp() {
  render(
    <QueryClientProvider client={createQueryClient()}>
      <App />
    </QueryClientProvider>,
  )
  return userEvent.setup()
}

// Intl separates the amount and the euro sign with a non-breaking space.
export const text = (element: HTMLElement) => element.textContent.replace(/\u00a0/g, ' ')
