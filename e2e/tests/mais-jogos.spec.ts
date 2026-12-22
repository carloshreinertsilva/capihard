import { expect, test } from '@playwright/test';
import { abrirNoMenu, comando, entrarNaFase, esperar, estado, tocar, vencer, vencidas } from './helpers';

const links = async (page: any) => (await estado(page)).links;
const VETERANO = { melhor: vencidas(10), primeiroDia: '2026-01-01' };

test('mais jogos: a folha do menu leva às lojas e às redes', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, 'Mais jogos');
  await expect(page.getByText('Já conhece nossos outros jogos?')).toBeVisible();
  for (const j of ['CapiBlocks', 'CapiFind!', 'CapiWisp!']) await tocar(page, `${j}: Baixar`);
  await tocar(page, 'Instagram');
  await tocar(page, 'TikTok');
  const l = await links(page);
  expect(l.slice(0, 3).map((u: string) => new URL(u).searchParams.get('id'))).toEqual([
    'com.capiblocks.app',
    'com.capifind.app',
    'br.dev.chstech.wisp',
  ]);
  expect(l.slice(3)).toEqual(['https://www.instagram.com/playcapigames/', 'https://www.tiktok.com/@playcapigames']);
  await tocar(page, 'Fechar');
  await expect(page.getByText('Já conhece nossos outros jogos?')).toHaveCount(0);
});

test('mais jogos: no iPhone só aparecem jogos da App Store, sem a Play', async ({ page }) => {
  await abrirNoMenu(page, VETERANO);
  await comando(page, 'iphone', true);
  await tocar(page, 'Mais jogos');
  await expect(page.getByRole('button', { name: 'Instagram' })).toBeVisible();
  await expect(page.getByRole('button', { name: /Baixar/ })).toHaveCount(2);
  for (const j of ['CapiFind!', 'CapiWisp!']) await tocar(page, `${j}: Baixar`);
  expect(await links(page)).toEqual([
    'https://apps.apple.com/app/id6845125037',
    'https://apps.apple.com/app/id6844103334',
  ]);
  await tocar(page, 'Fechar');
  await entrarNaFase(page, 1, 11);
  await vencer(page);
  expect((await estado(page)).convite).toBeNull();
});

test('convite: uma vez por dia, com "Agora não" e "Conhecer"', async ({ page }) => {
  await abrirNoMenu(page, VETERANO);
  await entrarNaFase(page, 1, 11);
  await vencer(page);
  expect((await estado(page)).convite).toBe('capiblocks');
  await tocar(page, 'Conhecer: CapiBlocks');
  await esperar(page, (e) => e.convite === null && e.links.length === 1, 'convite aceito');
  await tocar(page, 'Próxima fase');
  await esperar(page, (e) => e.fase === 11 && e.camada === 'nenhuma', 'segue o jogo');
  await vencer(page); // no mesmo dia, sem convite
  expect((await estado(page)).convite).toBeNull();

  await comando(page, 'adiantarRelogio', 24 * 3600);
  await tocar(page, 'Jogar de novo');
  await vencer(page);
  expect((await estado(page)).convite).toBe('capifind');
  await tocar(page, 'Agora não');
  await comando(page, 'adiantarRelogio', 3 * 24 * 3600);
  await tocar(page, 'Jogar de novo');
  await vencer(page);
  expect((await estado(page)).convite).toBeNull();
});

test('convite: nunca junto com o anúncio, nem para quem tirou os anúncios', async ({ page }) => {
  await abrirNoMenu(page, { ...VETERANO, tempoJogo: 900, desdeAnuncio: 1 });
  await entrarNaFase(page, 1, 11);
  await vencer(page);
  expect((await estado(page)).convite).toBeNull();
  await tocar(page, 'Próxima fase');
  await expect(page.getByText('Anúncio de teste: intervalo')).toBeVisible();

  await abrirNoMenu(page, { ...VETERANO, compras: ['capihard_sem_anuncios'] });
  await entrarNaFase(page, 1, 11);
  await vencer(page);
  expect((await estado(page)).convite).toBeNull();
});
