import base from './playwright.config';
// Só nesta máquina: o Chromium completo não abre, usa o headless shell.
process.env.NODE_OPTIONS = `${process.env.NODE_OPTIONS ?? ''} --no-deprecation`.trim();
const { channel, ...use } = base.use!;
export default { ...base, use, projects: base.projects?.map(({ use: { channel: _, ...u } = {}, ...p }) => ({ ...p, use: u })) };
