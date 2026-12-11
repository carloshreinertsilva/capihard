import * as fs from 'fs';
import * as path from 'path';
import { expect, test, type Page } from '@playwright/test';
import { abrir, comando, esperar, estado, morrer, tocar, vencidas } from '../tests/helpers';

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

async function foto(page: Page, l: Lingua, nome: string) {
  await page.waitForTimeout(700);
  const dir = path.join(__dirname, '../../build/loja', test.info().project.name, l);
  fs.mkdirSync(dir, { recursive: true });
  await page.screenshot({ path: path.join(dir, nome + '.png') });
}

// Um jogador no meio da jornada: 5 mundos vencidos, laranjas e visuais.
const JOGADOR = (l: Lingua) => ({
  idioma: l, melhor: vencidas(100), laranjas: 640, mortes: 1873, tempoJogo: 7200,
  visuais: ['classica', 'chapeu', 'oculos'], visual: 'classica',
});

for (const l of ['pt', 'en', 'es'] as Lingua[]) {
  test(`capturas ${l}`, async ({ page }) => {
    // 1. No meio da fase, desviando dos espinhos.
    await abrirNoMenu(page, JOGADOR(l));
    await fase(page, l, 4, 7);
    const e = await estado(page);
    await page.waitForTimeout(1500);
    await comando(page, 'teleportar', [e.x!, e.y! - 70]);
    await foto(page, l, '1_fase');

    // 2. O chefe do mundo.
    await tocar(page, t(l, 'Pausar'));
    await tocar(page, t(l, 'Início'));
    await fase(page, l, 5, 20);
    await page.waitForTimeout(2500);
    await foto(page, l, '2_chefe');

    // 3. A Capi-fantasma mostrando o caminho.
    await tocar(page, t(l, 'Pausar'));
    await tocar(page, t(l, 'Início'));
    await fase(page, l, 3, 12);
    await morrer(page, 8);
    await tocar(page, t(l, 'Ajuda'));
    await tocar(page, new RegExp('^' + t(l, 'Caminho da Capi') + ': '));
    await tocar(page, t(l, 'Pegar a recompensa'));
    await esperar(page, (x) => (x.fantasma ?? 0) > 0 && x.camada === 'nenhuma', 'fantasma');
    await page.waitForTimeout(2200);
    await foto(page, l, '3_fantasma');

    // 4. Vencer sem morrer: a laranja dourada.
    await tocar(page, t(l, 'Pausar'));
    await tocar(page, t(l, 'Início'));
    await fase(page, l, 2, 3);
    await comando(page, 'vencer');
    await esperar(page, (x) => x.camada === 'vitoria', 'vitória');
    await page.waitForTimeout(1200);
    await foto(page, l, '4_vitoria');

    // 5. Os mundos.
    await abrirNoMenu(page, JOGADOR(l));
    await tocar(page, t(l, 'Mundos'));
    await foto(page, l, '5_mundos');

    // 6. Os visuais.
    await abrirNoMenu(page, JOGADOR(l));
    await tocar(page, t(l, 'Visuais'));
    await foto(page, l, '6_visuais');
    expect(true).toBe(true);
  });
}
