// Captures iPhone-size (390x844 @3x) screenshots of the production build in demo mode.
// Usage: npm run build && node scripts/screenshots.mjs [prefix]   (requires a local Chrome/Chromium)
import { chromium } from 'playwright-core';
import { spawn } from 'node:child_process';
import { mkdirSync, existsSync } from 'node:fs';

const prefix = process.argv[2] ?? '';
const outDir = process.env.SHOTS_DIR ?? '/workspace/project-ybab-shots';
const port = 4789;
const base = '/project-ybab/';
mkdirSync(outDir, { recursive: true });
const chrome = process.env.CHROME_PATH ?? ['/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser'].find(existsSync);

// Run vite directly (not through npx) in its own process group so the whole tree can be killed afterwards.
const server = spawn(process.execPath, ['node_modules/vite/bin/vite.js', 'preview', '--port', String(port), '--strictPort', '--base', base], { stdio: 'pipe', detached: true });
const stopServer = () => { try { process.kill(-server.pid, 'SIGTERM'); } catch { /* already gone */ } };
process.on('exit', stopServer);
await new Promise((res) => { server.stdout.on('data', (d) => { if (String(d).includes(String(port))) res(); }); setTimeout(res, 6000); });

const shots = (process.env.SHOTS ?? 'today:#/,stages:#/stages,week:#/stages/4,tracking:#/tracking,journal:#/journal,play:#/play,health:#/health,symptoms:#/health/check,family:#/family,library:#/library,install:#/install,welcome:#/welcome').split(',').map((s) => { const [name, hash, scroll] = s.split(':'); return { name, hash, scroll: Number(scroll || 0) }; });
const browser = await chromium.launch({ executablePath: chrome, args: ['--no-sandbox'] });
try {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, colorScheme: 'dark', reducedMotion: 'reduce',
    userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1' });
  await ctx.addInitScript(() => { if (!localStorage.getItem('ybab.mode') && !location.hash.includes('welcome')) localStorage.setItem('ybab.mode', 'demo'); });
  let first = true;
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  for (const s of shots) {
    if (s.hash.includes('welcome')) await page.evaluate(() => localStorage.removeItem('ybab.mode'));
    await page.goto(`http://localhost:${port}${base}${s.hash}`, { waitUntil: 'networkidle' });
    // Hash changes are same-document navigations; reload so each screen starts fresh (and welcome leaves demo mode).
    if (!first || s.hash.includes('welcome')) await page.reload({ waitUntil: 'networkidle' });
    first = false;
    await page.waitForTimeout(900);
    if (s.scroll) { await page.evaluate((y) => window.scrollTo(0, y), s.scroll); await page.waitForTimeout(400); }
    const file = `${outDir}/${prefix}${s.name}.png`;
    await page.screenshot({ path: file });
    console.log('saved', file);
  }
  if (errors.length) console.log('PAGE ERRORS:', errors);
} finally {
  await browser.close();
  stopServer();
}
process.exit(0);
