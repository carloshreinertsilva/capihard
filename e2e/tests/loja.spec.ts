import { expect, test } from '@playwright/test';
import { abrirNoMenu, comando, esperar, estado, tocar } from './helpers';

test('loja: comprar "Sem anúncios" e "Capi Pro"', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, 'Loja');
  await esperar(page, (e) => e.tela === 'loja', 'loja');
  // "Restaurar compras" é um botão de verdade logo abaixo do título.
  await expect(page.getByRole('button', { name: 'Restaurar compras' })).toBeVisible();
  await tocar(page, /^Comprar Sem anúncios por/);
  await expect(page.getByText('Compra feita. Obrigado por apoiar a Capi!')).toBeVisible();
  await tocar(page, 'OK');
  await expect(page.getByRole('button', { name: 'Sem anúncios: comprado' })).toBeVisible();
  await tocar(page, /^Comprar Capi Pro por/);
  await tocar(page, 'OK');
  await expect(page.getByRole('button', { name: 'Capi Pro: comprado' })).toBeVisible();
  expect((await estado(page)).progresso.compras.sort()).toEqual(['capihard_pro', 'capihard_sem_anuncios']);

  // Ajustes contam a situação dos anúncios.
  await tocar(page, 'Voltar');
  await tocar(page, 'Ajustes');
  // Nas telas pequenas a linha fica abaixo da dobra: rola até ela.
  const situacao = page.getByText('Capi Pro: sem anúncios e ajudas à vontade.');
  await expect(async () => {
    if (!(await situacao.isVisible())) await page.mouse.wheel(0, 250);
    await expect(situacao).toBeVisible({ timeout: 1000 });
  }).toPass({ timeout: 30000 });
});

test('restaurar compras: na Loja e nos Ajustes, com o resultado por cima', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, 'Loja');
  await tocar(page, 'Restaurar compras');
  await expect(page.getByText('Nenhuma compra para restaurar nesta conta.')).toBeVisible();
  await tocar(page, 'OK');

  await tocar(page, /^Comprar Capi Pro por/);
  await tocar(page, 'OK');
  await comando(page, 'apagarCompras'); // como num aparelho novo
  expect((await estado(page)).progresso.compras).toEqual([]);
  await tocar(page, 'Voltar');
  await tocar(page, 'Ajustes');
  await tocar(page, /^Restaurar compras: traz de volta/);
  await expect(page.getByText('Pronto! 1 compra restaurada.')).toBeVisible();
  await tocar(page, 'OK');
  expect((await estado(page)).progresso.compras).toEqual(['capihard_pro']);
});

test('visuais: com laranjas e os do Capi Pro', async ({ page }) => {
  await abrirNoMenu(page, { laranjas: 120 });
  await tocar(page, 'Visuais');
  await expect(page.getByRole('button', { name: 'Clássica: Usando' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Óculos escuros: 250 laranjas' })).toBeDisabled();
  await tocar(page, 'Chapéu de palha: 100 laranjas');
  await expect(page.getByRole('button', { name: 'Chapéu de palha: Usando' })).toBeVisible();
  let e = await estado(page);
  expect(e.progresso.laranjas).toBe(20);
  expect(e.progresso.visual).toBe('chapeu');
  await tocar(page, 'Clássica: Usar');
  await expect(page.getByRole('button', { name: 'Chapéu de palha: Usar' })).toBeVisible();

  // Os do Pro levam à Loja; comprado, ficam liberados.
  await tocar(page, 'Dourada: Capi Pro');
  await esperar(page, (x) => x.tela === 'loja', 'loja');
  await tocar(page, /^Comprar Capi Pro por/);
  await tocar(page, 'OK');
  await tocar(page, 'Voltar');
  await tocar(page, 'Dourada: Usar');
  e = await estado(page);
  expect(e.progresso.visual).toBe('dourada');
});
