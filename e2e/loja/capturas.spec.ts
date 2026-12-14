import * as fs from 'fs';
import * as path from 'path';
import { expect, test, type Page } from '@playwright/test';
import { abrir, comando, esperar, morrer, tocar, vencidas } from '../tests/helpers';

// Traduções do jogo (pt -> en/es), para achar os botões em cada idioma.
const tsv = fs.readFileSync(path.join(__dirname, '../../tool/textos/geral.tsv'), 'utf8');
const TEXTOS = new Map(tsv.split(/\r?\n/).filter(Boolean).map((l) => {
  const [pt, en, es] = l.split('\t');
  return [pt, { pt, en, es }] as const;
}));
type Lingua = 'pt' | 'en' | 'es';
const t = (l: Lingua, pt: string) => TEXTOS.get(pt)?.[l] ?? pt;
const inicio = (l: Lingua, pt: string, n: number) =>
  new RegExp('^' + t(l, pt).split('{n}')[0] + n + ',');

async function fase(page: Page, l: Lingua, mundo: number, f: number) {
  await tocar(page, t(l, 'Mundos'));
  await tocar(page, inicio(l, 'Mundo {n}, {nome}, {v} de {t} fases', mundo));
  await tocar(page, inicio(l, 'Fase {n}, {nome}', f));
  await esperar(page, (e) => e.tela === 'partida' && e.fase === (mundo - 1) * 20 + f - 1, 'na partida');
}

async function abrirNoMenu(page: Page, salvo: ReturnType<typeof JOGADOR>) {
  await abrir(page, { introVista: true, ...salvo });
  await expect(page.getByRole('button', { name: new RegExp('^' + t(salvo.idioma, 'Jogar')) })).toBeVisible();
}

async function foto(page: Page, l: Lingua, nome: string, espera = 700) {
  await page.waitForTimeout(espera);
  const dir = path.join(__dirname, '../../build/loja', test.info().project.name, l);
  fs.mkdirSync(dir, { recursive: true });
  await page.screenshot({ path: path.join(dir, nome + '.png') });
}

// Um jogador no meio da jornada: 5 mundos vencidos, laranjas e visuais.
const JOGADOR = (l: Lingua, passadas = 100) => ({
  idioma: l, melhor: vencidas(passadas), laranjas: 640, mortes: 1873, tempoJogo: 7200,
  visuais: ['classica', 'chapeu', 'oculos'], visual: 'classica',
});

/** Entra na fase e leva a Capi pelo caminho certo até [ate] segundos. */
async function emAcao(page: Page, l: Lingua, mundo: number, f: number, ate: number, nome: string) {
  await abrirNoMenu(page, JOGADOR(l, 199));
  await fase(page, l, mundo, f);
  await page.waitForTimeout(2500); // o aviso do começo some
  await comando(page, 'seguirFantasma', ate);
  await foto(page, l, nome, 0);
}

for (const l of ['pt', 'en', 'es'] as Lingua[]) {
  test(`capturas ${l}`, async ({ page }) => {
    // 1 a 3. A Capi no meio da fase: o grande final, o jacaré e a correnteza.
    await emAcao(page, l, 10, 20, 2.4, '1_final');
    await emAcao(page, l, 8, 20, 3.6, '2_jacare');
    await emAcao(page, l, 7, 10, 1.3, '3_correnteza');

    // 4. A Capi-fantasma mostrando o caminho.
    await abrirNoMenu(page, JOGADOR(l));
    await fase(page, l, 3, 12);
    await morrer(page, 8);
    await tocar(page, t(l, 'Ajuda'));
    await tocar(page, new RegExp('^' + t(l, 'Caminho da Capi') + ': '));
    await tocar(page, t(l, 'Pegar a recompensa'));
    await esperar(page, (x) => (x.fantasma ?? 0) > 0 && x.camada === 'nenhuma', 'fantasma');
    await page.waitForTimeout(2200);
    await foto(page, l, '4_fantasma');

    // 5. Os mundos.
    await abrirNoMenu(page, JOGADOR(l));
    await tocar(page, t(l, 'Mundos'));
    await foto(page, l, '5_mundos');

    // 6. Vencer sem morrer: a laranja dourada.
    await abrirNoMenu(page, JOGADOR(l));
    await fase(page, l, 2, 3);
    await comando(page, 'vencer');
    await esperar(page, (x) => x.camada === 'vitoria', 'vitória');
    await page.waitForTimeout(1200);
    await foto(page, l, '6_vitoria');

    // 7. Os visuais.
    await abrirNoMenu(page, JOGADOR(l));
    await tocar(page, t(l, 'Visuais'));
    await foto(page, l, '7_visuais');
  });
}

// A Loja, para o revisor da Apple achar as compras (art/loja/compras.png).
test('compras', async ({ page }) => {
  test.skip(test.info().project.name !== 'iphone');
  await abrirNoMenu(page, JOGADOR('en'));
  await tocar(page, t('en', 'Loja'));
  await page.waitForTimeout(1200);
  await page.screenshot({ path: path.join(__dirname, '../../art/loja/compras.png') });
});
