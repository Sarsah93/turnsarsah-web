// 자동 플레이테스트: 실제 게임 루프를 여러 라운드 진행하며 콘솔 에러 수집
const { chromium } = require('playwright');
(async () => {
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  const errs = [];
  page.on('pageerror', (e) => errs.push(String(e.stack || e).slice(0, 1500)));
  page.on('console', (m) => m.type() === 'error' && !/unmount a root/.test(m.text()) && errs.push(m.text()));
  await page.goto('http://localhost:5180/', { waitUntil: 'networkidle' });
  await page.waitForTimeout(1500);
  await page.getByText('시작하기').click();
  await page.waitForTimeout(800);
  await page.getByText('노드 아레나').click();
  await page.waitForTimeout(1500);
  const log = [];
  for (let step = 0; step < 60; step++) {
    const st = await page.evaluate(() => {
      const g = window.__game.getState();
      const me = g.players[0];
      // 간단 AI: 단계별 행동
      if (g.phase === 'draft' && !g.draft.some((d) => d.takenBy === 0)) g.pickDraft(g.draft.findIndex((d) => d.takenBy === null));
      if (g.phase === 'augment') g.chooseAugment(g.augmentChoices[0]);
      if (g.phase === 'planning') {
        for (let i = 0; i < 5; i++) if (me.shop[i] && g.players[0].gold >= 3) g.buy(i);
        const p = window.__game.getState().players[0];
        if (p.gold >= 8 && p.level < 8) g.buyXp();
        // 벤치 → 보드 배치
        const p2 = window.__game.getState().players[0];
        p2.bench.forEach((u, i) => {
          const q = window.__game.getState().players[0];
          if (u && q.board.length < q.level) {
            for (let r = 0; r < 4; r++) for (let c = 0; c < 7; c++) {
              const qq = window.__game.getState().players[0];
              if (qq.board.length < qq.level && !qq.board.some((b) => b.hex.c === c && b.hex.r === r) && qq.bench.some((x) => x && x.uid === u.uid)) g.move(u.uid, { kind: 'board', c, r });
            }
          }
        });
        window.__game.getState().startCombat();
        window.__game.setState({ speed: 3 });
      }
      const s = window.__game.getState();
      return { screen: s.screen, phase: s.phase, sr: `${s.stage}-${s.round}`, hp: s.players[0].hp, gold: s.players[0].gold, lv: s.players[0].level, board: s.players[0].board.length, alive: s.players.filter((p) => p.alive).length, t: s.combat ? s.combat.time.toFixed(1) : '-' };
    });
    log.push(st);
    if (st.screen === 'result') break;
    await page.waitForTimeout(1500);
  }
  const uniq = log.filter((l, i) => i === 0 || l.sr !== log[i - 1].sr || l.screen !== log[i - 1].screen);
  uniq.forEach((l) => console.log(JSON.stringify(l)));
  await page.screenshot({ path: process.argv[2] || 'playtest.png' });
  console.log(errs.length ? 'ERRORS:\n' + [...new Set(errs)].slice(0, 10).join('\n') : 'NO ERRORS');
  await browser.close();
})();
