import { expect, type Page } from '@playwright/test';

/** O progresso salvo (lib/core/progresso.dart, toJson). */
export type Progresso = {
  melhor?: Record<string, number>;
  ajudadas?: number[];
  puladas?: number[];
  mortes?: number;
  laranjas?: number;
  desdeAnuncio?: number;
  ultimoAnuncio?: number;
  tempoJogo?: number;
  compras?: string[];
  visuais?: string[];
  visual?: string;
  idioma?: string | null;
  introVista?: boolean;
  primeiroDia?: string;
  controle?: 'joystick' | 'arrasto';
};

/** O que o jogo conta pela ponte (window.__ch.estado()). */
export type Estado = {
  tela: string;
  progresso: Required<Progresso> & Record<string, unknown>;
  intervalos: number;
  recompensados: number;
  podeIntervalo: boolean;
  idioma: string;
  contaDaLoja: string[];
  links: string[];
  estatisticasLigadas: boolean;
  eventos: Record<string, string | number>[];
  convite?: string | null;
  fase?: number;
  nome?: string;
  chefe?: boolean;
  mortes?: number;
  laranjas?: number;
  laranjasTotal?: number;
  x?: number;
  y?: number;
  t?: number;
  fantasma?: number;
  boia?: boolean;
  lentidao?: number;
  ajudada?: boolean;
  salvo?: number;
  pontoSalvo?: [number, number];
  boiaPos?: [number, number] | null;
  vencida?: boolean;
  camada?: 'nenhuma' | 'pausa' | 'ajuda' | 'vitoria';
  botaoAjuda?: boolean;
  joystick?: [number, number];
};

export const SEM_ID = { introVista: true };

/** Abre o jogo com [salvo] gravado no aparelho (vazio: instalação nova). */
export async function abrir(page: Page, salvo?: Progresso) {
  await page.goto('/favicon.png');
  await page.evaluate((s) => {
    localStorage.clear();
    if (s) localStorage.setItem('flutter.capihard.progresso', JSON.stringify(JSON.stringify(s)));
  }, salvo ?? null);
  await page.goto('/');
  await page.waitForFunction(() => (window as any).__ch !== undefined, null, { timeout: 30_000 });
}

/** Abre já no menu, como quem já viu a introdução. */
export async function abrirNoMenu(page: Page, salvo: Progresso = {}) {
  await abrir(page, { introVista: true, ...salvo });
  await expect(page.getByRole('button', { name: /^Jogar/ })).toBeVisible();
}

export async function estado(page: Page): Promise<Estado> {
  return JSON.parse(await page.evaluate(() => (window as any).__ch.estado()));
}

export async function comando(page: Page, nome: string, arg?: unknown): Promise<any> {
  const r = await page.evaluate(
    ([n, a]) => (window as any).__ch.comando(n, a),
    [nome, arg === undefined ? '' : JSON.stringify(arg)] as const,
  );
  const v = JSON.parse(r);
  if (v && typeof v === 'object' && 'erro' in v) throw new Error(v.erro);
  return v;
}

export async function esperar(page: Page, ok: (e: Estado) => boolean, msg: string, timeout = 15_000) {
  await expect
    .poll(async () => ok(await estado(page)), { message: msg, timeout, intervals: [50, 100, 200, 400] })
    .toBe(true);
  return estado(page);
}

/** Fases 0..n-1 vencidas sem ajuda (com n mortes cada uma = 1). */
export function vencidas(n: number): Record<string, number> {
  return Object.fromEntries(Array.from({ length: n }, (_, i) => [String(i), 1]));
}

/** Entra numa fase pelo menu: Mundos → mundo → fase. */
export async function entrarNaFase(page: Page, mundo: number, fase: number) {
  await tocar(page, 'Mundos');
  await tocar(page, new RegExp(`^Mundo ${mundo},`));
  await tocar(page, new RegExp(`^Fase ${fase},`));
  await esperar(page, (e) => e.tela === 'partida' && e.fase === (mundo - 1) * 20 + fase - 1, 'na partida');
}

/** Morre [n] vezes (pela ponte, para não depender de mirar nos espinhos). */
export async function morrer(page: Page, n: number) {
  await comando(page, 'morrer', n);
}

/** A Capi segue a fantasma até o fim (a ajuda precisa estar ligada ou é ligada). */
export async function seguirFantasma(page: Page) {
  expect(await comando(page, 'seguirFantasma')).toBe(true);
}

/** Vence a fase na hora: pega as laranjas e vai à água do topo. */
export async function vencer(page: Page) {
  await comando(page, 'vencer');
  await esperar(page, (e) => e.camada === 'vitoria', 'cartão de vitória');
}

/** Arrasta o dedo na área do jogo, de (x,y) a (x+dx, y+dy), e segura. */
export async function arrastar(page: Page, dx: number, dy: number, segurarMs = 600) {
  const v = page.viewportSize()!;
  const x = v.width / 2, y = v.height * 0.8;
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.mouse.move(x + dx, y + dy, { steps: 5 });
  await page.waitForTimeout(segurarMs);
  await page.mouse.up();
}

/** Toca num botão pelo rótulo, rolando a tela até ele aparecer inteiro
 * (num iPhone pequeno parte das listas fica abaixo da dobra). */
export async function tocar(page: Page, nome: string | RegExp, opcoes: { exact?: boolean; soAlcancar?: boolean } = {}) {
  const b = page.getByRole('button', { name: nome, exact: opcoes.exact }).first();
  const v = page.viewportSize()!;
  for (let i = 0; i < 30; i++) {
    const caixa = (await b.count()) ? await b.boundingBox() : null;
    await page.waitForTimeout(150);
    const depois = (await b.count()) ? await b.boundingBox() : null;
    const parada = caixa && depois && Math.abs(caixa.y - depois.y) < 0.5;
    if (parada && caixa.y >= 0 && caixa.y + caixa.height <= v.height) {
      // Toca na coordenada medida: o click() do Playwright rolaria o nó de
      // acessibilidade por conta própria e o toque cairia em outro botão.
      if (!opcoes.soAlcancar) await expect(b).toBeEnabled();
      if (!opcoes.soAlcancar) await page.mouse.click(depois!.x + depois!.width / 2, depois!.y + depois!.height / 2);
      return;
    }
    await page.mouse.move(v.width / 2, v.height / 2);
    await page.mouse.wheel(0, caixa && caixa.y < 0 ? -250 : 250);
    await page.waitForTimeout(120);
  }
  throw new Error(`botão fora de alcance: ${nome}`);
}
