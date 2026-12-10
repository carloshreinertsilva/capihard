import { expect, test, type Page } from '@playwright/test';
import { abrirNoMenu, comando, entrarNaFase, esperar, estado, morrer, vencer, vencidas, tocar } from './helpers';

// Regras do intervalo: a cada 3 fases vencidas, só depois de 5 fases e 10
// minutos de jogo, no mínimo 150 s entre anúncios, nunca depois de morrer,
// e adiado depois de uma fase com 30 mortes ou mais.
const VETERANO = { melhor: vencidas(10), tempoJogo: 900, desdeAnuncio: 2 };

async function vencerESeguir(page: Page) {
  await vencer(page);
  await tocar(page, 'Próxima fase');
}

test('intervalo: aparece na 3ª fase vencida, ao tocar em Próxima', async ({ page }) => {
  await abrirNoMenu(page, VETERANO);
  await entrarNaFase(page, 1, 11);
  await vencerESeguir(page);
  await expect(page.getByText('Anúncio de teste: intervalo')).toBeVisible();
  await tocar(page, 'Fechar anúncio');
  await esperar(page, (e) => e.fase === 11 && e.intervalos === 1, 'segue depois do anúncio');
  expect((await estado(page)).progresso.desdeAnuncio).toBe(0);

  // Logo depois não aparece de novo (contagem zerada e 150 s de intervalo).
  await vencerESeguir(page);
  await esperar(page, (e) => e.fase === 12, 'fase seguinte');
  expect((await estado(page)).intervalos).toBe(1);
});

test('intervalo: carência de 5 fases e 10 minutos', async ({ page }) => {
  await abrirNoMenu(page, { melhor: vencidas(3), tempoJogo: 900, desdeAnuncio: 5 });
  await entrarNaFase(page, 1, 4);
  await vencerESeguir(page); // 4 vencidas: ainda na carência
  await esperar(page, (e) => e.fase === 4, 'sem anúncio');
  expect((await estado(page)).intervalos).toBe(0);

  await tocar(page, 'Pausar');
  await tocar(page, 'Início');
  await comando(page, 'progresso', JSON.stringify({ melhor: vencidas(20), tempoJogo: 300, desdeAnuncio: 9, introVista: true }));
  await entrarNaFase(page, 2, 1);
  await vencerESeguir(page); // 5 min de jogo: ainda na carência
  await esperar(page, (e) => e.fase === 21, 'sem anúncio');
  expect((await estado(page)).intervalos).toBe(0);
});

test('intervalo: nunca depois de morrer nem ao sair; adiado após 30 mortes', async ({ page }) => {
  await abrirNoMenu(page, VETERANO);
  await entrarNaFase(page, 1, 11);
  await morrer(page, 30);
  await tocar(page, 'Pausar');
  await tocar(page, 'Escolher fase');
  expect((await estado(page)).intervalos).toBe(0);
  await tocar(page, /^Fase 11,/);
  await esperar(page, (e) => e.tela === 'partida', 'de volta');
  await morrer(page, 30);
  await vencerESeguir(page);
  await esperar(page, (e) => e.fase === 11, 'fase sofrida: sem anúncio');
  expect((await estado(page)).intervalos).toBe(0);
});

test('intervalo: 150 s entre anúncios, e o recompensado conta', async ({ page }) => {
  await abrirNoMenu(page, { ...VETERANO, desdeAnuncio: 0 });
  await entrarNaFase(page, 1, 11);
  await morrer(page, 8);
  await tocar(page, 'Ajuda');
  await tocar(page, /^Caminho da Capi: Assistir anúncio/);
  await tocar(page, 'Pegar a recompensa');
  await esperar(page, (e) => e.fantasma === 3, 'ajuda');
  await comando(page, 'progresso', JSON.stringify({ ...VETERANO, introVista: true, desdeAnuncio: 3, ultimoAnuncio: Date.now() }));
  await vencerESeguir(page);
  await esperar(page, (e) => e.fase === 11, 'sem anúncio: menos de 150 s');
  expect((await estado(page)).intervalos).toBe(0);
  await comando(page, 'adiantarRelogio', 151);
  expect((await estado(page)).podeIntervalo).toBe(true); // 4 vencidas desde o último e 151 s depois
});

test('"Sem anúncios": nada de intervalo; 3 ajudas grátis por dia, depois anúncio', async ({ page }) => {
  await abrirNoMenu(page, { ...VETERANO, desdeAnuncio: 9, compras: ['capihard_sem_anuncios'] });
  await entrarNaFase(page, 1, 11);
  for (let i = 3; i >= 1; i--) {
    await morrer(page, 8);
    await tocar(page, 'Ajuda');
    await tocar(page, `Caminho da Capi: Usar (grátis, ${i} hoje)`);
    await esperar(page, (e) => e.fantasma === 3, 'ajuda grátis');
    await tocar(page, 'Pausar');
    await tocar(page, 'Recomeçar a fase');
  }
  await morrer(page, 8);
  await tocar(page, 'Ajuda');
  await expect(page.getByRole('button', { name: 'Caminho da Capi: Assistir anúncio' })).toBeVisible();
  await tocar(page, 'Voltar ao jogo');
  await vencerESeguir(page);
  await esperar(page, (e) => e.fase === 11, 'sem intervalo');
  expect((await estado(page)).intervalos).toBe(0);
});

test('Capi Pro: ajudas à vontade, sem anúncio', async ({ page }) => {
  await abrirNoMenu(page, { ...VETERANO, compras: ['capihard_pro'] });
  await entrarNaFase(page, 1, 11);
  await morrer(page, 8);
  await tocar(page, 'Ajuda');
  await tocar(page, 'Caminho da Capi: Usar');
  await esperar(page, (e) => e.fantasma === 3, 'ajuda');
  expect((await estado(page)).recompensados).toBe(0);
});
