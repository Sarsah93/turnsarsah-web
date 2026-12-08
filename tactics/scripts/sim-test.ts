// 헤드리스 시뮬레이션 검증: 족보 판정 + 전투 + 봇 8인 풀게임
import { evaluateBoard } from '../src/game/sim/poker';
import { createCombat, runToEnd } from '../src/game/sim/combat';
import { UNITS } from '../src/game/data/units';
import type { Placed, Star } from '../src/game/types';

let fail = 0;
const eq = (name: string, a: unknown, b: unknown) => {
  const ok = JSON.stringify(a) === JSON.stringify(b);
  if (!ok) fail++;
  console.log(`${ok ? 'PASS' : 'FAIL'} ${name}: ${JSON.stringify(a)}${ok ? '' : ' != ' + JSON.stringify(b)}`);
};
const c = (uid: string, rank: number, suit: string) => ({ uid, rank: rank as never, suit: suit as never });

eq('pair', evaluateBoard([c('a', 5, 'S'), c('b', 5, 'H'), c('c', 9, 'D')]).type, 'ONE_PAIR');
eq('two pair', evaluateBoard([c('a', 5, 'S'), c('b', 5, 'H'), c('c', 9, 'D'), c('d', 9, 'C'), c('e', 2, 'C')]).type, 'TWO_PAIR');
eq('straight wheel', evaluateBoard([c('a', 14, 'S'), c('b', 2, 'H'), c('c', 3, 'D'), c('d', 4, 'C'), c('e', 5, 'C')]).type, 'STRAIGHT');
eq('flush', evaluateBoard([c('a', 2, 'S'), c('b', 7, 'S'), c('c', 9, 'S'), c('d', 11, 'S'), c('e', 13, 'S')]).type, 'FLUSH');
eq('joker royal', evaluateBoard([c('a', 10, 'H'), c('b', 11, 'H'), c('c', 12, 'H'), c('d', 13, 'H'), c('w', 0, 'W')]).type, 'ROYAL_FLUSH');
eq('joker trips', evaluateBoard([c('a', 8, 'S'), c('b', 8, 'H'), c('w', 0, 'W')]).type, 'THREE_KIND');
eq('merge suits flush', evaluateBoard([c('a', 2, 'D'), c('b', 7, 'H'), c('c', 9, 'H'), c('d', 11, 'D'), c('e', 13, 'H')], { mergeSuits: true }).type, 'FLUSH');
eq('ban suit', evaluateBoard([c('a', 5, 'H'), c('b', 5, 'S')], { banSuit: 'H' }).type, 'HIGH_CARD');
eq('pair scoring uids', evaluateBoard([c('a', 5, 'S'), c('b', 5, 'H'), c('c', 9, 'D')]).scoring.sort(), ['a', 'b']);
eq('full house in 7', evaluateBoard([c('a', 5, 'S'), c('b', 5, 'H'), c('c', 5, 'D'), c('d', 9, 'C'), c('e', 9, 'S'), c('f', 2, 'S'), c('g', 13, 'H')]).type, 'FULL_HOUSE');

// 전투: 같은 구성이면 결정론적이어야 함
const team = (ids: string[], star: Star = 1): Placed[] => ids.map((id, i) => ({ unit: { uid: id + i, defId: id, star, items: [] }, hex: { c: i % 7, r: i < 7 ? (UNITS.find((u) => u.id === id)!.range > 1 ? 3 : 0) : 1 } }));
const A = team(['goblin', 'hobgoblin', 'goblin_archer', 'slime', 'skink']);
const B = team(['orc_kid', 'half_orc', 'mummy', 'bat', 'sand_snake']);
const r1 = runToEnd(createCombat({ placed: A, augments: [] }, { placed: B, augments: [] }, 42));
const r2 = runToEnd(createCombat({ placed: A, augments: [] }, { placed: B, augments: [] }, 42));
eq('deterministic', [r1.winner, Math.round(r1.time * 100)], [r2.winner, Math.round(r2.time * 100)]);
console.log(`combat: winner=${r1.winner} time=${r1.time.toFixed(2)}s events=${r1.events.length} casts=${r1.events.filter((e) => e.type === 'cast').length}`);
const strong = runToEnd(createCombat({ placed: team(['goblin_lord', 'troll', 'sphinx', 'hydra', 'orc_lord'], 2), augments: [] }, { placed: B, augments: [] }, 7));
eq('stronger team wins', strong.winner, 0);

// 승률 매트릭스(밸런스 스모크): 각 유닛 ★1 1:1
const wins: Record<string, number> = {};
for (const a of UNITS) {
  wins[a.id] = 0;
  for (const b of UNITS) {
    if (a.cost !== b.cost || a.id === b.id) continue;
    const r = runToEnd(createCombat({ placed: [{ unit: { uid: 'x', defId: a.id, star: 1, items: [] }, hex: { c: 3, r: 1 } }], augments: [] }, { placed: [{ unit: { uid: 'y', defId: b.id, star: 1, items: [] }, hex: { c: 3, r: 1 } }], augments: [] }, 1));
    if (r.winner === 0) wins[a.id]++;
  }
}
for (const cost of [1, 2, 3, 4, 5]) {
  const row = UNITS.filter((u) => u.cost === cost).map((u) => `${u.id}:${wins[u.id]}`).join(' ');
  console.log(`cost${cost} 1v1 wins → ${row}`);
}
console.log(fail ? `\n${fail} FAILED` : '\nALL PASS');
if (fail) process.exit(1);

// ── 풀게임 헤드리스 플레이: 8인 게임이 끝까지 진행되는지 ──
{
  const { useGame } = await import('../src/game/state/store');
  (globalThis as unknown as { performance: { now: () => number } }).performance ??= { now: () => Date.now() };
  const g = () => useGame.getState();
  g().newGame(12345);
  let rounds = 0;
  const seen: string[] = [];
  while (g().screen === 'game' && rounds < 120) {
    rounds++;
    const s = g();
    seen.push(`${s.stage}-${s.round}:${s.phase}`);
    if (s.phase === 'draft') {
      s.pickDraft(s.draft.findIndex((d) => d.takenBy === null));
      // pickDraft 는 1.4초 뒤 다음 라운드로 넘어감 → 즉시 진행
      await new Promise((r) => setTimeout(r, 1500));
      continue;
    }
    if (s.phase === 'augment') {
      s.chooseAugment(s.augmentChoices[0]);
      continue;
    }
    if (s.phase === 'planning') {
      const me = s.players[0];
      me.shop.forEach((id, i) => id && g().players[0].gold >= 4 && g().buy(i));
      if (g().players[0].gold >= 10) g().buyXp();
      g().startCombat();
      const c = g().combat!;
      runToEnd(c);
      g().endCombat();
    }
  }
  const s = g();
  const me = s.players[0];
  console.log(`full game: screen=${s.screen} rounds=${rounds} last=${seen[seen.length - 1]} myPlace=${me.place} hp=${me.hp}`);
  console.log('round flow sample:', seen.slice(0, 14).join(' → '));
  eq('game reaches result', s.screen, 'result');
  eq('every player placed', s.players.every((p) => p.place >= 1 && p.place <= 8), true);
  eq('places unique', new Set(s.players.map((p) => p.place)).size, 8);
  console.log(fail ? `\n${fail} FAILED` : '\nFULL GAME PASS');
  if (fail) process.exit(1);
}
