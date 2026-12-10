import { expect, test } from '@playwright/test';
import { abrirNoMenu, arrastar, comando, esperar, estado, morrer, seguirFantasma, vencer, tocar } from './helpers';

test('joystick: encostar e inclinar move a Capi; o arrasto também', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, /^Jogar/);
  const antes = await esperar(page, (e) => e.tela === 'partida', 'na partida');
  await arrastar(page, 0, -40, 700);
  const depois = await estado(page);
  expect(depois.y!).toBeLessThan(antes.y! - 30);

  // Arrastar (Ajustes): a Capi anda junto com o dedo.
  await tocar(page, 'Pausar');
  await tocar(page, 'Início');
  await tocar(page, 'Ajustes');
  await tocar(page, 'Controle: Arrastar');
  await tocar(page, 'Voltar');
  await tocar(page, /^Jogar/);
  const a = await esperar(page, (e) => e.tela === 'partida', 'na partida');
  const escala = ((await estado(page)) as any).escala as number;
  await arrastar(page, 30 * escala, 0, 400); // 30 px do jogo, em qualquer tela
  expect((await estado(page)).x!).toBeGreaterThan(a.x! + 20);
});

test('morrer volta ao ponto salvo; vencer mostra o cartão e segue', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, /^Jogar/);
  await esperar(page, (e) => e.tela === 'partida', 'na partida');
  await morrer(page, 2);
  const e = await estado(page);
  expect(e.mortes).toBe(2);
  expect([e.x, e.y]).toEqual(e.pontoSalvo);
  await expect(page.getByText('Mortes 2')).toBeVisible();

  await seguirFantasma(page);
  await esperar(page, (x) => x.camada === 'vitoria', 'vitória');
  await expect(page.getByText('com ajuda')).toBeVisible();
  await tocar(page, 'Próxima fase');
  await esperar(page, (x) => x.fase === 1 && x.camada === 'nenhuma', 'fase 2');
  const p = (await estado(page)).progresso;
  expect(p.ajudadas).toContain(0);
});

test('sem morrer: laranja dourada e a marca na grade', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, /^Jogar/);
  await esperar(page, (e) => e.tela === 'partida', 'na partida');
  await vencer(page);
  await expect(page.getByText('Sem morrer!')).toBeVisible();
  await expect(page.getByText('laranja dourada')).toBeVisible();
  await tocar(page, 'Escolher fase');
  await expect(page.getByRole('button', { name: /^Fase 1, .*melhor: 0 mortes/ })).toBeVisible();
  await expect(page.getByRole('button', { name: /^Fase 2, (?!.*bloqueada)/ })).toBeVisible();
  await expect(page.getByRole('button', { name: /^Fase 3, .*bloqueada/ })).toBeVisible();
});

test('pausa: continuar, recomeçar e sair', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, /^Jogar/);
  await esperar(page, (e) => e.tela === 'partida', 'na partida');
  await morrer(page, 1);
  await tocar(page, 'Pausar');
  await esperar(page, (e) => e.camada === 'pausa', 'pausa');
  const t = (await estado(page)).t!;
  await page.waitForTimeout(400);
  expect((await estado(page)).t).toBe(t); // o tempo para na pausa
  await tocar(page, 'Continuar');
  await esperar(page, (e) => e.camada === 'nenhuma', 'de volta');
  await tocar(page, 'Pausar');
  await tocar(page, 'Recomeçar a fase');
  await esperar(page, (e) => e.mortes === 0 && e.camada === 'nenhuma', 'recomeçou');
  await tocar(page, 'Pausar');
  await tocar(page, 'Início');
  await esperar(page, (e) => e.tela === 'inicio', 'menu');
  // Fora da partida o comando de morrer some (depois da transição).
  await expect
    .poll(() => comando(page, 'morrer').then(() => 'ainda existe', () => 'sumiu'))
    .toBe('sumiu');
});
