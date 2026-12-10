import { expect, test } from '@playwright/test';
import { abrir, esperar, estado, tocar } from './helpers';

// Instalação nova: introdução com "Pular" e, ao terminar, o menu com tudo
// à vista, inclusive a Loja (lição das revisões da Apple: o revisor precisa
// chegar às compras sem jogar).
test('instalação nova: introdução, Pular e o menu com a Loja', async ({ page }) => {
  await abrir(page);
  await esperar(page, (e) => e.tela === 'introducao', 'introdução');
  await expect(page.getByRole('button', { name: 'Pular introdução' })).toBeVisible();
  for (const t of ['Encoste e incline', 'Espinho mata', 'A água salva', 'Laranjas e ajuda']) {
    await expect(page.getByText(t)).toBeVisible();
    await tocar(page, /^(Próximo|Começar)$/);
  }
  await esperar(page, (e) => e.tela === 'inicio', 'menu depois da introdução');
  for (const b of [/^Jogar · Mundo 1 · Fase 1/, /^Mundos$/, /^Visuais$/, /^Loja$/, /^Ajustes$/]) {
    await expect(page.getByRole('button', { name: b })).toBeVisible();
  }
  expect((await estado(page)).progresso.introVista).toBe(true);

  // Na segunda abertura vai direto ao menu.
  await page.reload();
  await page.waitForFunction(() => (window as any).__ch !== undefined);
  await esperar(page, (e) => e.tela === 'inicio', 'menu direto');
});

test('pular a introdução leva ao menu', async ({ page }) => {
  await abrir(page);
  await tocar(page, 'Pular introdução');
  await esperar(page, (e) => e.tela === 'inicio', 'menu');
  await expect(page.getByRole('button', { name: /^Loja$/ })).toBeVisible();
});
