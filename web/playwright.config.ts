import { defineConfig, devices } from '@playwright/test'

// Start with `npm run e2e`, which also starts the app.
export default defineConfig({
  testDir: './e2e',
  forbidOnly: !!process.env.CI,
  use: { baseURL: 'http://localhost:3100', locale: 'pt-PT', trace: 'retain-on-failure' },
  projects: [
    // The full browser: the default headless one cannot tell if an app installs.
    { name: 'phone', use: { ...devices['Pixel 7'], channel: 'chromium', colorScheme: 'dark' } },
    { name: 'desktop', use: { ...devices['Desktop Chrome'], channel: 'chromium', colorScheme: 'light' } },
  ],
})
