import { defineConfig } from '@playwright/test';
import base from './playwright.config';

/**
 * Capturas das lojas (não roda no CI). `npx playwright test -c
 * playwright.loja.config.ts` grava em ../build/loja/<projeto>/<idioma>/; depois
 * `python ../tool/loja/capturas.py` monta as imagens com as legendas.
 */
const { channel: _, ...use } = base.use!;
export default defineConfig({
  ...base,
  testDir: './loja',
  workers: 3,
  retries: 0,
  use: { ...use, locale: 'pt-BR' },
  projects: [
    { name: 'play', use: { viewport: { width: 360, height: 640 }, deviceScaleFactor: 3 } },
    { name: 'iphone', use: { viewport: { width: 440, height: 956 }, deviceScaleFactor: 3 } },
    { name: 'ipad', use: { viewport: { width: 1024, height: 1366 }, deviceScaleFactor: 2 } },
  ],
});
