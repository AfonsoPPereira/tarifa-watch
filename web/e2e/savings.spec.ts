import { AxeBuilder } from '@axe-core/playwright'
import { expect, test, type Page } from '@playwright/test'
import { execFileSync } from 'node:child_process'

const MAIL_API = 'http://localhost:8125/api/v1'

async function expectAccessible(page: Page) {
  const { violations } = await new AxeBuilder({ page }).analyze()
  expect(violations.map(({ id, nodes }) => [id, nodes.map(({ html }) => html)])).toEqual([])
}

test('from an anonymous ranking to a savings alert by email', async ({ page, request }, { project, repeatEachIndex }) => {
  const email = `${project.name}-${repeatEachIndex}@example.com`

  await page.goto('/')
  await page.getByLabel('Consumo por ano').fill('5000')
  await expectAccessible(page)
  await page.getByRole('button', { name: 'Ver as 5 mais baratas' }).click()
  await expect(page.getByRole('heading', { name: 'As ofertas mais baratas' })).toBeFocused()
  await expect(page.getByText('Luz Simples')).toBeVisible()
  await expectAccessible(page)

  await page.getByRole('button', { name: 'Entrar' }).click()
  await page.getByRole('button', { name: 'Ainda não tenho conta' }).click()
  await page.getByLabel('Email').fill(email)
  await page.getByLabel('Palavra-passe').fill('correct horse battery')
  await expectAccessible(page)
  await page.getByRole('button', { name: 'Criar conta' }).click()

  // The home tried before the account is already filled in.
  await expect(page.getByLabel('Consumo por ano')).toHaveValue('5000')
  await page.getByRole('button', { name: 'Guardar casa' }).click()

  await page.getByLabel('Da fatura').check()
  await page.getByLabel('Potência', { exact: true }).fill('0.4')
  await page.getByLabel('Energia', { exact: true }).fill('0.25')
  await page.getByRole('button', { name: 'Guardar contrato' }).click()
  await expect(page.getByText(/^Poupa /)).toBeVisible()

  await page.getByLabel('Receber avisos por email').check()
  await page.getByRole('button', { name: 'Guardar avisos' }).click()
  await expect(page.getByText('Guardado.')).toBeVisible()
  await expectAccessible(page)

  // What the daily import does after it finishes.
  execFileSync('docker', ['compose', '-f', '../docker-compose.e2e.yml', 'exec', '-T', 'app', 'bin/rails', 'alerts:send'])

  await page.reload()
  await expect(page.getByRole('heading', { name: 'Avisos enviados' })).toBeVisible()
  const inbox = await (await request.get(`${MAIL_API}/search`, { params: { query: `to:${email}` } })).json()
  expect(inbox.messages.map(({ Subject }: { Subject: string }) => Subject)).toEqual([
    expect.stringMatching(/^Pode poupar .+ € por ano em eletricidade$/),
  ])

  const overflow = await page.locator('html').evaluate((html) => html.scrollWidth - html.clientWidth)
  expect(overflow).toBe(0)
})

test('can be installed', async ({ playwright, baseURL }, testInfo) => {
  // Test pages are incognito, where Chrome never installs apps. A profile is not.
  const { channel, viewport, isMobile, userAgent } = testInfo.project.use
  const context = await playwright.chromium.launchPersistentContext(testInfo.outputPath('profile'), {
    channel,
    viewport,
    isMobile,
    userAgent,
  })
  const page = await context.newPage()
  await page.goto(baseURL!)
  const devtools = await context.newCDPSession(page)

  const { errors } = await devtools.send('Page.getAppManifest')
  expect(errors).toEqual([])
  const { installabilityErrors } = await devtools.send('Page.getInstallabilityErrors')
  expect(installabilityErrors).toEqual([])

  // Safari takes its icon from here, not from the manifest.
  const icon = await page.locator('link[rel="apple-touch-icon"]').getAttribute('href')
  const response = await context.request.get(new URL(icon!, baseURL).href)
  expect(response.headers()['content-type']).toBe('image/png')
  await context.close()
})
