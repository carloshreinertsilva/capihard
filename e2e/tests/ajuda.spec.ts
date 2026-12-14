import { expect, test } from '@playwright/test';
import { abrirNoMenu, comando, entrarNaFase, esperar, estado, morrer, seguirFantasma, vencidas, tocar } from './helpers';

const TODAS = { melhor: vencidas(199) };

async function usar(page: import('@playwright/test').Page, nome: string) {
  await tocar(page, new RegExp(`^${nome}: Assistir anúncio`));
  await tocar(page, 'Pegar a recompensa');
}

test('ajuda: o botão aparece com 8 mortes e a escada libera 15, 25 e 40', async ({ page }) => {
  await abrirNoMenu(page, TODAS);
  await entrarNaFase(page, 2, 5);
  await morrer(page, 7);
  expect((await estado(page)).botaoAjuda).toBe(false);
  await expect(page.getByRole('button', { name: 'Ajuda' })).toHaveCount(0);
  await morrer(page, 1);
  await expect(page.getByText('Ajuda liberada').first()).toBeVisible();
  await tocar(page, 'Ajuda');
  await expect(page.getByRole('button', { name: 'Caminho da Capi: Assistir anúncio' })).toBeEnabled();
  await expect(page.getByRole('button', { name: 'Boia: Depois de 15 mortes' })).toBeDisabled();
  await expect(page.getByRole('button', { name: 'Lentidão: Depois de 25 mortes' })).toBeDisabled();
  await expect(page.getByRole('button', { name: 'Pular fase: Depois de 40 mortes' })).toBeDisabled();
  await tocar(page, 'Voltar ao jogo');

  await morrer(page, 7); // 15
  await tocar(page, 'Ajuda');
  await usar(page, 'Boia');
  const e = await esperar(page, (x) => x.boia === true && x.camada === 'nenhuma', 'boia ligada');
  expect(e.ajudada).toBe(true);
  expect((await estado(page)).recompensados).toBe(1);

  // Encostar na boia salva o ponto; morrer volta para ela.
  await page.evaluate((b) => (window as any).__ch.comando('teleportar', JSON.stringify(b)), e.boiaPos);
  await esperar(page, (x) => x.salvo === -2, 'salvou na boia');
  await morrer(page, 10); // 25
  const depois = await estado(page);
  expect([depois.x, depois.y]).toEqual(e.boiaPos);

  await tocar(page, 'Ajuda');
  await expect(page.getByRole('button', { name: 'Boia: Ativa' })).toBeDisabled();
  await usar(page, 'Lentidão');
  await esperar(page, (x) => x.lentidao === 3, 'lentidão');
  const t0 = (await estado(page)).t!;
  await page.waitForTimeout(1000);
  const dt = (await estado(page)).t! - t0;
  expect(dt).toBeLessThan(0.95); // os espinhos andam a 75%

  await morrer(page, 15); // 40
  await tocar(page, 'Ajuda');
  await usar(page, 'Pular fase');
  await esperar(page, (x) => x.fase === 25, 'pulou para a próxima');
  expect((await estado(page)).progresso.puladas).toContain(24);
});

test('ajuda: a Capi-fantasma leva ao fim e a fase fica "com ajuda", sem laranja dourada', async ({ page }) => {
  await abrirNoMenu(page, TODAS);
  await entrarNaFase(page, 8, 8); // jacaré: ele cochila com a fantasma
  await morrer(page, 8);
  await tocar(page, 'Ajuda');
  await usar(page, 'Caminho da Capi');
  const e = await esperar(page, (x) => x.fantasma === 3, 'fantasma');
  expect(e.mortes).toBe(8);
  await seguirFantasma(page);
  await esperar(page, (x) => x.camada === 'vitoria', 'vitória');
  await expect(page.getByText('com ajuda')).toBeVisible();
  const p = (await estado(page)).progresso;
  // Já vencida antes sem ajuda: continua limpa, com a mesma marca.
  expect(p.ajudadas).not.toContain(147);
  expect(p.melhor['147']).toBe(1);
});

test('o chefe não pode ser pulado', async ({ page }) => {
  await abrirNoMenu(page, TODAS);
  await entrarNaFase(page, 1, 20);
  expect((await estado(page)).chefe).toBe(true);
  await morrer(page, 40);
  await tocar(page, 'Ajuda');
  await expect(page.getByRole('button', { name: 'Pular fase: O chefe não pode ser pulado' })).toBeDisabled();
});

test('desistir do anúncio não dá a ajuda', async ({ page }) => {
  await abrirNoMenu(page, TODAS);
  await entrarNaFase(page, 1, 3);
  await morrer(page, 8);
  await tocar(page, 'Ajuda');
  await tocar(page, /^Caminho da Capi: Assistir anúncio/);
  await tocar(page, 'Desistir da recompensa');
  const e = await estado(page);
  expect(e.fantasma).toBe(0);
  expect(e.ajudada).toBe(false);
  expect(e.recompensados).toBe(0);
});

test('sem vídeo para mostrar, a ajuda sai de graça 3 vezes por dia', async ({ page }) => {
  await abrirNoMenu(page, TODAS);
  await entrarNaFase(page, 1, 3);
  await comando(page, 'semVideo', true);
  for (let i = 0; i < 4; i++) {
    await morrer(page, 8);
    await tocar(page, 'Ajuda');
    await tocar(page, /^Caminho da Capi: Assistir anúncio/);
    if (i === 3) break;
    await expect(page.getByText('Sem vídeo agora: esta ajuda é por nossa conta.')).toBeVisible();
    await tocar(page, 'OK');
    await esperar(page, (e) => e.fantasma === 3, 'ajuda de cortesia');
    await tocar(page, 'Pausar');
    await tocar(page, 'Recomeçar a fase');
  }
  await expect(page.getByText('Nenhum vídeo disponível agora. Tente de novo daqui a pouco.')).toBeVisible();
  await tocar(page, 'OK');
  const e = await estado(page);
  expect(e.fantasma).toBe(0);
  expect(e.recompensados).toBe(0);
});
