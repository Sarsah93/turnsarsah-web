// 사용: node scripts/snap.mjs <url> <out.png> [w] [h] [waitMs] [scale]
const { chromium } = require('playwright');
(async () => {
const [url, out, w = 1600, h = 900, wait = 2500, scale = 1] = process.argv.slice(2);
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await browser.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: +scale });
const errs = [];
page.on('console', (m) => m.type() === 'error' && errs.push(m.text()));
page.on('pageerror', (e) => errs.push(String(e)));
await page.goto(url, { waitUntil: 'networkidle' });
await page.waitForTimeout(+wait);
await page.screenshot({ path: out });
if (errs.length) console.log('ERRORS:\n' + errs.slice(0, 10).join('\n'));
await browser.close();
})();
