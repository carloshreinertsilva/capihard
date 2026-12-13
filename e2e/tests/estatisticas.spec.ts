import { expect, test } from '@playwright/test';
import { abrir, abrirNoMenu, entrarNaFase, esperar, estado, morrer, tocar, vencer, vencidas } from './helpers';

const eventos = async (page: any, nome: string) => (await estado(page)).eventos.filter((e) => e.evento === nome);

test('estatísticas: introdução, fases e ajudas ficam registradas', async ({ page }) => {
  await abrir(page);
  await tocar(page, 'Pular introdução');
  await esperar(page, (e) => e.tela === 'inicio', 'menu');
  expect(await eventos(page, 'introducao_fim')).toEqual([{ evento: 'introducao_fim', passo: '1', success: '0' }]);

  await tocar(page, /^Jogar/);
  await esperar(page, (e) => e.tela === 'partida', 'partida');
  await morrer(page, 8);
  expect(await eventos(page, 'ajuda_oferta')).toEqual([{ evento: 'ajuda_oferta', ajuda: 'fantasma', level: '1' }]);
  await tocar(page, 'Ajuda');
  await tocar(page, 'Caminho da Capi: Assistir anúncio');
  await tocar(page, 'Pegar a recompensa');
  await esperar(page, (e) => e.fantasma === 3, 'Capi-fantasma');
  expect(await eventos(page, 'reward_ad')).toEqual([{ evento: 'reward_ad', onde: 'ajuda', success: '1' }]);
  expect(await eventos(page, 'ajuda_uso')).toHaveLength(1);
  await vencer(page);
  await tocar(page, 'Próxima fase');
  await esperar(page, (e) => e.fase === 1, 'fase 2');
  await tocar(page, 'Pausar');
  await tocar(page, 'Início');
  await esperar(page, (e) => e.eventos.filter((x) => x.evento === 'level_end').length === 2, 'saiu da fase 2');
  const fins = await eventos(page, 'level_end');
  expect(fins[0]).toMatchObject({ level: '1', success: '1', fim: 'venceu', ajuda: '1', mortes: 8 });
  expect(fins[1]).toMatchObject({ level: '2', success: '0', fim: 'saiu', mortes: 0 });
  expect((await eventos(page, 'level_start')).map((e) => e.level)).toEqual(['1', '2']);
});

test('estatísticas: desligadas nos Ajustes, nada mais é registrado', async ({ page }) => {
  await abrirNoMenu(page, { melhor: vencidas(3) });
  expect((await estado(page)).estatisticasLigadas).toBe(true);
  await tocar(page, 'Ajustes');
  await tocar(page, 'Estatísticas de uso: Não');
  const antes = (await esperar(page, (e) => !e.estatisticasLigadas, 'desligadas')).eventos.length;
  await tocar(page, 'Voltar');
  await entrarNaFase(page, 1, 2);
  expect((await estado(page)).eventos).toHaveLength(antes);
  await page.reload();
  await page.waitForFunction(() => (window as any).__ch !== undefined);
  await expect(page.getByRole('button', { name: /^Jogar/ })).toBeVisible();
  const e = await estado(page);
  expect(e.estatisticasLigadas).toBe(false);
  expect(e.eventos).toHaveLength(0);
});
