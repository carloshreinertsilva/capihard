import { expect, test } from '@playwright/test';
import { abrirNoMenu, esperar, estado, vencidas, tocar } from './helpers';

test('ajustes: cada opção muda e fica salva', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, 'Ajustes');
  await esperar(page, (e) => e.tela === 'ajustes', 'ajustes');
  await tocar(page, 'Tamanho do joystick: Grande');
  await tocar(page, 'Sons: Não');
  await tocar(page, 'Vibrar ao morrer: Não');
  await tocar(page, 'Marcas onde a Capi morreu: Não');
  await tocar(page, 'Controle: Arrastar');
  await tocar(page, 'Sensibilidade do arrasto: Muito alta');
  const p = (await estado(page)).progresso as any;
  expect([p.joystick, p.som, p.vibrar, p.marcas, p.controle, p.sensibilidade]).toEqual([2, false, false, false, 'arrasto', 1.5]);
  await page.reload();
  await page.waitForFunction(() => (window as any).__ch !== undefined);
  await tocar(page, 'Ajustes');
  await expect(page.getByRole('button', { name: 'Sons: Não' })).toHaveAttribute('aria-selected', 'true').catch(async () => {
    expect(((await estado(page)).progresso as any).som).toBe(false);
  });
  expect(((await estado(page)).progresso as any).controle).toBe('arrasto');
});

test('ajustes: privacidade, introdução de novo e apagar progresso', async ({ page }) => {
  await abrirNoMenu(page, { melhor: vencidas(5), laranjas: 30, compras: ['capihard_sem_anuncios'] });
  await tocar(page, 'Ajustes');
  await tocar(page, 'Política de privacidade');
  await expect(page.getByText(/CHS CONSULTORIA LTDA/)).toBeVisible();
  await tocar(page, 'Voltar');
  await tocar(page, 'Ver a introdução de novo');
  await esperar(page, (e) => e.tela === 'introducao', 'introdução');
  await tocar(page, 'Pular introdução');
  await esperar(page, (e) => e.tela === 'ajustes', 'de volta aos ajustes');
  await tocar(page, 'Apagar progresso');
  await tocar(page, 'Cancelar');
  expect(Object.keys((await estado(page)).progresso.melhor)).toHaveLength(5);
  await tocar(page, 'Apagar progresso');
  await tocar(page, 'Apagar', { exact: true });
  const p = (await estado(page)).progresso;
  expect(Object.keys(p.melhor)).toHaveLength(0);
  expect(p.laranjas).toBe(0);
  expect(p.compras).toEqual(['capihard_sem_anuncios']);
});

test('idioma: inglês e espanhol pelos Ajustes, e a escolha fica', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, 'Ajustes');
  // Trocar o idioma refaz o app, mas o jogador continua nos Ajustes.
  await tocar(page, 'Idioma: English');
  await esperar(page, (e) => e.tela === 'ajustes' && e.idioma === 'en', 'Ajustes em inglês');
  await tocar(page, 'Back');
  await expect(page.getByRole('button', { name: /^Play · World 1 · Level 1 · / })).toBeVisible();
  await tocar(page, 'Settings');
  await tocar(page, 'Language: Español');
  await esperar(page, (e) => e.tela === 'ajustes' && e.idioma === 'es', 'Ajustes en español');
  await tocar(page, 'Volver');
  await expect(page.getByRole('button', { name: /^Jugar · Mundo 1 · Nivel 1 · / })).toBeVisible();
  await page.reload();
  await page.waitForFunction(() => (window as any).__ch !== undefined);
  await expect(page.getByRole('button', { name: /^Jugar · Mundo 1/ })).toBeVisible();
  await tocar(page, 'Tienda');
  await expect(page.getByRole('button', { name: 'Restaurar compras' })).toBeVisible();
  await tocar(page, 'Volver');
  await tocar(page, 'Ajustes');
  await tocar(page, 'Idioma: Del teléfono');
  expect((await estado(page)).progresso.idioma).toBeNull();
});

test('ajustes: denunciar um anúncio mostra o contato e abre o e-mail', async ({ page }) => {
  await abrirNoMenu(page);
  await tocar(page, 'Ajustes');
  await tocar(page, 'Denunciar um anúncio');
  await expect(page.getByText(/contato@chstech\.dev\.br/)).toBeVisible();
  await tocar(page, 'Escrever e-mail');
  expect((await estado(page)).links[0]).toMatch(/^mailto:contato@chstech\.dev\.br\?subject=/);
  await tocar(page, 'Fechar');
});
