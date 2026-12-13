import { expect, test } from '@playwright/test';
import { abrirNoMenu, esperar, morrer, vencidas, tocar } from './helpers';

// Nada fica fora da tela em nenhum tamanho (iPhone pequeno até iPad).
async function dentro(page: import('@playwright/test').Page, nome: RegExp | string) {
  await tocar(page, nome, { soAlcancar: true }); // alcançável, rolando se preciso
  const b = await page.getByRole('button', { name: nome }).first().boundingBox();
  const v = page.viewportSize()!;
  expect(b, String(nome)).not.toBeNull();
  expect(b!.x).toBeGreaterThanOrEqual(0);
  expect(b!.y).toBeGreaterThanOrEqual(0);
  expect(b!.x + b!.width).toBeLessThanOrEqual(v.width + 1);
  expect(b!.y + b!.height).toBeLessThanOrEqual(v.height + 1);
}

test('layout: menu, partida e ajuda cabem na tela', async ({ page }) => {
  await abrirNoMenu(page, { melhor: vencidas(30) });
  for (const b of [/^Jogar/, 'Mundos', 'Visuais', 'Loja', 'Ajustes', 'Mais jogos']) await dentro(page, b);
  await tocar(page, /^Jogar/);
  await esperar(page, (e) => e.tela === 'partida', 'partida');
  await morrer(page, 8);
  for (const b of ['Pausar', 'Ajuda']) await dentro(page, b);
  await tocar(page, 'Ajuda');
  await dentro(page, /^Caminho da Capi:/);
  await dentro(page, 'Voltar ao jogo');
  await tocar(page, 'Voltar ao jogo');
  await tocar(page, 'Pausar');
  for (const b of ['Continuar', 'Início']) await dentro(page, b);
});
