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
  await tocar(page, 'Próxima fase');
  await esperar(page, (e) => e.fase === 19 && e.chefe === true && e.camada === 'nenhuma', 'chefe');
  await expect(page.getByText('Chefe').first()).toBeVisible();
  await vencer(page);
  await tocar(page, 'Ver o mundo vencido');
  await esperar(page, (e) => e.tela === 'fimDoMundo', 'fim do mundo');
  await expect(page.getByText('Margem: vencido!')).toBeVisible();
  await expect(page.getByText('Total')).toBeVisible();

  const antes = (await estado(page)).progresso.laranjas;
  const dobrar = page.getByRole('button', { name: /^Dobrar laranjas \(\+\d+\) com anúncio$/ });
  const n = Number((await dobrar.textContent())?.match(/\+(\d+)/)?.[1] ?? (await dobrar.getAttribute('aria-label'))?.match(/\+(\d+)/)?.[1]);
  await dobrar.click();
  await tocar(page, 'Pegar a recompensa');
  await expect(page.getByRole('button', { name: /^Laranjas dobradas/ })).toBeDisabled();
  expect((await estado(page)).progresso.laranjas).toBe(antes + n);

  await tocar(page, 'Próximo mundo');
  await esperar(page, (e) => e.tela === 'partida' && e.fase === 20, 'mundo 2');
});
