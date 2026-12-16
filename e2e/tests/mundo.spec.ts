import { expect, test } from '@playwright/test';
import { abrirNoMenu, entrarNaFase, esperar, estado, vencer, vencidas, tocar } from './helpers';

test('chefe vencido: resumo do mundo, dobrar laranjas com anúncio e próximo mundo', async ({ page }) => {
  await abrirNoMenu(page, { melhor: vencidas(19) });
  await expect(page.getByRole('button', { name: /^Mundo 2,.*bloqueado/ })).toHaveCount(0); // ainda no menu
  await tocar(page, 'Mundos');
  await expect(page.getByRole('button', { name: /^Mundo 2, .*bloqueado$/ })).toBeVisible();
  await tocar(page, 'Voltar');

  // Joga as duas últimas fases do mundo 1 (a rodada conta as duas).
  await entrarNaFase(page, 1, 19);
  await vencer(page);
  // Dobrar já no cartão de vitória: uma vez só, e o fim do mundo não repete.
  const l0 = (await estado(page)).progresso.laranjas, pegas = (await estado(page)).laranjas!;
  expect(pegas).toBeGreaterThan(0);
  await tocar(page, `Dobrar laranjas (+${pegas}) com anúncio`);
  await tocar(page, 'Pegar a recompensa');
  await expect(page.getByRole('button', { name: `Laranjas dobradas: +${pegas}` })).toBeDisabled();
  expect((await estado(page)).progresso.laranjas).toBe(l0 + pegas);
  await tocar(page, 'Próxima fase');
  await esperar(page, (e) => e.fase === 19 && e.chefe === true && e.camada === 'nenhuma', 'chefe');
  await expect(page.getByText('Chefe').first()).toBeVisible();
  await vencer(page);
  const doChefe = (await estado(page)).laranjas!;
  await tocar(page, 'Ver o mundo vencido');
  await esperar(page, (e) => e.tela === 'fimDoMundo', 'fim do mundo');
  await expect(page.getByText('Margem: vencido!')).toBeVisible();
  await expect(page.getByText('Total')).toBeVisible();

  const antes = (await estado(page)).progresso.laranjas;
  const dobrar = page.getByRole('button', { name: /^Dobrar laranjas \(\+\d+\) com anúncio$/ });
  const n = Number((await dobrar.textContent())?.match(/\+(\d+)/)?.[1] ?? (await dobrar.getAttribute('aria-label'))?.match(/\+(\d+)/)?.[1]);
  expect(n).toBe(doChefe);
  await dobrar.click();
  await tocar(page, 'Pegar a recompensa');
  await expect(page.getByRole('button', { name: /^Laranjas dobradas/ })).toBeDisabled();
  expect((await estado(page)).progresso.laranjas).toBe(antes + n);

  await tocar(page, 'Próximo mundo');
  await esperar(page, (e) => e.tela === 'partida' && e.fase === 20, 'mundo 2');
});

test('dobrar laranjas na fase: desistir do anúncio não dobra', async ({ page }) => {
  await abrirNoMenu(page, { melhor: vencidas(10) });
  await entrarNaFase(page, 1, 5);
  await vencer(page);
  const { laranjas: n, progresso } = await estado(page);
  await tocar(page, `Dobrar laranjas (+${n}) com anúncio`);
  await tocar(page, 'Desistir da recompensa');
  expect((await estado(page)).progresso.laranjas).toBe(progresso.laranjas);
  await tocar(page, `Dobrar laranjas (+${n}) com anúncio`, { soAlcancar: true });
  await tocar(page, 'Próxima fase');
  await esperar(page, (e) => e.fase === 5 && e.camada === 'nenhuma', 'segue sem dobrar');
});
