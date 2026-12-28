import { useMutation, useQueryClient } from '@tanstack/react-query'
import { useState, type SubmitEvent } from 'react'
import { ApiError, logIn, signUp, type Credentials } from './api'
import { ErrorMessage } from './ErrorMessage'

export function AuthForm({ onCancel }: { onCancel: () => void }) {
  const [isNew, setIsNew] = useState(false)
  const queryClient = useQueryClient()
  const auth = useMutation({
    mutationFn: isNew ? signUp : logIn,
    onSuccess: (session) => queryClient.setQueryData(['session'], session),
  })

  function handleSubmit(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault()
    auth.mutate(Object.fromEntries(new FormData(event.currentTarget)) as Credentials)
  }

  function switchMode() {
    setIsNew(!isNew)
    auth.reset()
  }

  const emailRejected = auth.error instanceof ApiError && auth.error.fields.includes('email')

  return (
    <form className="panel form" onSubmit={handleSubmit}>
      <h2>{isNew ? 'Criar conta' : 'Entrar'}</h2>
      <div className="field">
        <label htmlFor="email">Email</label>
        <input id="email" name="email" type="email" autoComplete="username" maxLength={255} autoFocus required />
      </div>
      <div className="field">
        <label htmlFor="password">Palavra-passe</label>
        <input
          id="password"
          name="password"
          type="password"
          autoComplete={isNew ? 'new-password' : 'current-password'}
          minLength={isNew ? 12 : undefined}
          maxLength={72}
          aria-describedby={isNew ? 'password-help' : undefined}
          required
        />
        {isNew && (
          <p id="password-help" className="help">
            Pelo menos 12 caracteres.
          </p>
        )}
      </div>

      <ErrorMessage
        error={auth.error}
        messages={{
          401: 'Email ou palavra-passe errados.',
          422: emailRejected
            ? 'Este email não é válido ou já tem conta.'
            : 'A palavra-passe tem de ter entre 12 e 72 caracteres.',
        }}
      />

      <button type="submit" disabled={auth.isPending}>
        {isNew ? 'Criar conta' : 'Entrar'}
      </button>
      <div className="actions">
        <button type="button" className="link" onClick={switchMode}>
          {isNew ? 'Já tenho conta' : 'Ainda não tenho conta'}
        </button>
        <button type="button" className="link" onClick={onCancel}>
          Voltar
        </button>
      </div>
    </form>
  )
}
