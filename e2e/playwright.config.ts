import { defineConfig } from '@playwright/test';

const PORT = 8791;

/**
 * Testes de ponta a ponta do CapiHard no navegador.
 * Antes de rodar: `npm run build` (gera ../build/web_test com a ponte de
 * testes ligada). Cada teste roda nos 5 tamanhos de tela abaixo, inclusive
 * o iPad, onde a Apple costuma revisar.
 */
export default defineConfig({
  testDir: './tests',
  timeout: 120_000,
  expect: { timeout: 15_000 },
  fullyParallel: true,
  workers: process.env.CI ? 1 : 4,
  retries: process.env.CI ? 1 : 0,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL: `http://localhost:${PORT}`,
    locale: 'pt-BR',
    deviceScaleFactor: 2,
    channel: 'chromium',
    screenshot: 'only-on-failure',
    trace: 'retain-on-failure',
    launchOptions: { args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] },
  },
  webServer: {
    command: `${process.platform === 'win32' ? 'python' : 'python3'} serve.py ${PORT} ../build/web_test`,
    port: PORT,
    reuseExistingServer: true,
  },
  projects: [
    { name: 'iphone-se', use: { viewport: { width: 375, height: 667 } } },
    { name: 'iphone-pro-max', use: { viewport: { width: 430, height: 932 } } },
    { name: 'android-pequeno', use: { viewport: { width: 360, height: 640 } } },
    { name: 'tablet', use: { viewport: { width: 820, height: 1180 }, deviceScaleFactor: 1 } },
    { name: 'ipad', use: { viewport: { width: 1032, height: 1376 }, deviceScaleFactor: 1 } },
  ],
});
