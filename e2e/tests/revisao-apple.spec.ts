import { expect, test } from '@playwright/test';
import { abrir, comando, esperar, estado, morrer, tocar } from './helpers';

// Simula o revisor da App Store: aparelho em inglês, instalação nova, sem
// jogar fase nenhuma. Ele precisa achar as compras, comprar, restaurar e
// ler a política de privacidade (rejeições 2.1(b) e 3.1.1 do CapiBlocks).
test.use({ locale: 'en-US' });

test('revisão da Apple: compras e restauração achadas sem jogar', async ({ page }) => {
  await abrir(page);
  await expect(page.getByText('Touch and tilt')).toBeVisible();
  await tocar(page, 'Skip intro');
  await esperar(page, (e) => e.tela === 'inicio' && e.idioma === 'en', 'menu em inglês');

  // A Loja está na primeira tela.
  await tocar(page, 'Store');
  await esperar(page, (e) => e.tela === 'loja', 'loja');
  await expect(page.getByRole('button', { name: 'Restore purchases' })).toBeVisible();
  await tocar(page, 'Restore purchases');
  await expect(page.getByText('No purchases to restore on this account.')).toBeVisible();
  await tocar(page, 'OK');

  await tocar(page, /^Buy No Ads for /);
  await expect(page.getByText('Purchase done. Thanks for supporting Capi!')).toBeVisible();
  await tocar(page, 'OK');
  await tocar(page, /^Buy Capi Pro for /);
  await tocar(page, 'OK');
  await expect(page.getByRole('button', { name: 'Capi Pro: purchased' })).toBeVisible();

  // Aparelho novo: Restaurar pelos Ajustes devolve as duas.
  await comando(page, 'apagarCompras');
  await tocar(page, 'Back');
  await tocar(page, 'Settings');
  await tocar(page, /^Restore purchases: /);
  await expect(page.getByText(/^Done! 2 purchases restored\.$/)).toBeVisible();
  await tocar(page, 'OK');
  expect((await estado(page)).progresso.compras.sort()).toEqual(['capihard_pro', 'capihard_sem_anuncios']);

  await tocar(page, 'Privacy policy');
  await expect(page.getByText(/CHS CONSULTORIA LTDA/)).toBeVisible();
});

test('revisão da Apple: a Ajuda aparece e funciona numa fase', async ({ page }) => {
  await abrir(page, { introVista: true });
  await tocar(page, /^Play/);
  await esperar(page, (e) => e.tela === 'partida', 'partida');
  await morrer(page, 8);
  await tocar(page, 'Help');
  await tocar(page, "Capi's path: Watch ad");
  await tocar(page, 'Get the reward');
  await esperar(page, (e) => e.fantasma === 3, 'Capi-fantasma');
});

test('revisão da Apple: iPad deitado, da abertura às compras e à partida', async ({ page }) => {
  await page.setViewportSize({ width: 1376, height: 1032 });
  await abrir(page);
  await tocar(page, 'Skip intro');
  await tocar(page, 'Store');
  for (const nome of ['Restore purchases', /^Buy No Ads for /, /^Buy Capi Pro for /]) {
    await expect(page.getByRole('button', { name: nome })).toBeInViewport({ ratio: 1 });
  }
  await tocar(page, 'Back');
  await tocar(page, /^Play/);
  await esperar(page, (e) => e.tela === 'partida', 'partida');
});
