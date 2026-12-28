import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

// https://vite.dev/config/
export default defineConfig({
  devtools: {
    // Remove this `apply` property to enable devtools for build as well
    apply: 'serve',
  },
  plugins: [react()],
  server: {
    // The browser only talks to this server, so the API needs no CORS rules.
    proxy: {
      // An object, not a string: a string would send the target as Host, and Rails
      // rejects hosts other than localhost.
      '/api': { target: process.env.API_URL ?? 'http://localhost:3000' },
    },
  },
  test: {
    // The end-to-end tests in e2e/ run with Playwright.
    dir: './src',
    environment: 'jsdom',
    setupFiles: './src/test-setup.ts',
  },
})
