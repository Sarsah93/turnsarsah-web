// 목업(시안) 촬영용 장면 프리셋: ?shot=1..10
import { useGame, type PlayerState } from '../game/state/store';
import { roundInfo, BOSSES } from '../game/data/meta';
import { UNITS } from '../game/data/units';
import type { Placed, Star, UnitInst } from '../game/types';
import { makeRng } from '../game/sim/rng';
import { step } from '../game/sim/combat';

let n = 0;
const U = (defId: string, star: Star = 1, items: string[] = []): UnitInst => ({ uid: `s${++n}`, defId, star, items });
const P = (u: UnitInst, c: number, r: number): Placed => ({ unit: u, hex: { c, r } });

function botBoard(p: PlayerState, seed: number, size: number) {
  const rng = makeRng(seed);
  const fav = UNITS.filter((u) => u.suit === p.favor.suit || u.sector === p.favor.sector);
  const out: Placed[] = [];
  for (let i = 0; i < size; i++) {
    const d = fav[Math.floor(rng() * fav.length)];
    const front = d.role === 'tank' || d.role === 'fighter';
    out.push(P(U(d.id, (rng() < 0.45 ? 2 : 1) as Star), [3, 2, 4, 1, 5, 0, 6][i % 7], front ? 0 : 3 - (i % 2)));
  }
  // 겹침 제거
  const seen = new Set<string>();
  return out.filter((b) => {
    const k = `${b.hex.c},${b.hex.r}`;
    if (seen.has(k)) return false;
    seen.add(k);
    return true;
  });
}

function baseState(stage: number, round: number) {
  const g = useGame.getState();
  g.newGame(2026);
  const s = useGame.getState();
  const players = s.players.map((p) => ({ ...p }));
  const hps = [72, 88, 64, 51, 80, 33, 0, 45];
  players.forEach((p, i) => {
    p.hp = hps[i];
    p.level = 7;
    if (i > 0) p.board = botBoard(p, 100 + i, 7);
    if (i === 6) {
      p.alive = false;
      p.place = 8;
    }
  });
  const me = players[0];
  me.level = 7;
  me.gold = 38;
  me.xp = 12;
  me.streak = 3;
  me.augments = ['dyschromatopsia'];
  me.items = ['dagger', 'tear'];
  // 풀하우스(10×3 + 5×2) + α
  me.board = [
    P(U('saurus', 2, ['belt']), 3, 0),
    P(U('orc_warrior', 2, ['dagger', 'feather']), 2, 0),
    P(U('crystal_golem', 1, ['vest']), 4, 0),
    P(U('hobgoblin', 2), 1, 1),
    P(U('spider', 2), 5, 1),
    P(U('goblin_shaman', 1, ['staff']), 2, 3),
    P(U('vulture', 2), 4, 3),
  ];
  me.bench = [U('goblin'), U('slime'), U('skink', 2), U('lizardman'), null, U('mummy'), null, null, null];
  me.shop = ['hobgoblin', 'sphinx', 'wolf_rider', 'lizardman', 'needle_lizard'];
  useGame.setState({ players, stage, round, info: roundInfo(stage, round), phase: 'planning', timer: 22, freeze: true, banner: null });
}

export async function applyShot(id: string) {
  const st = useGame.getState;
  switch (id) {
    case '1':
      useGame.setState({ screen: 'title' });
      break;
    case '2':
      useGame.setState({ screen: 'map' });
      break;
    case '3':
      baseState(3, 2);
      break;
    case '4': {
      baseState(3, 2);
      const me = st().players[0];
      useGame.setState({ selected: me.board[0].unit.uid, hoverTrait: 'C' });
      break;
    }
    case '5':
    case '6': {
      baseState(3, 3);
      useGame.setState({ freeze: id === '5' });
      st().startCombat();
      // 상대 지정: 보기 좋은 봇
      const c = st().combat!;
      const hb = (await import('../game/data/hands')).HAND_BONUS[c.hands[0].type];
      if (id === '5') st().showBanner({ title: hb.name, sub: hb.desc, kind: 'hand', color: hb.color }, 600);
      else {
        for (let i = 0; i < 70; i++) step(c); // 3.5초 진행된 상태에서 시작
        useGame.setState({ banner: null });
      }
      break;
    }
    case '7': {
      baseState(2, 1);
      useGame.setState({ phase: 'augment', augmentChoices: ['oneness', 'dyschromatopsia', 'bottom_deal'] });
      const players = st().players.map((p) => ({ ...p }));
      players[0].augments = [];
      useGame.setState({ players });
      break;
    }
    case '8': {
      baseState(2, 7);
      const players = st().players.map((p) => ({ ...p }));
      players[0].level = 6;
      players[0].board = players[0].board.slice(0, 6);
      useGame.setState({ players, freeze: true });
      st().startCombat();
      const c = st().combat!;
      for (let i = 0; i < 46; i++) step(c);
      useGame.setState({ banner: null });
      void BOSSES;
      break;
    }
    case '9': {
      baseState(3, 4);
      const ids = ['goblin_lord', 'sphinx', 'hydra', 'troll', 'basilisk', 'orc_chieftain', 'kroxigor', 'sand_dragon', 'lizard_king'];
      const items = ['dagger', 'staff', 'vest', 'cloak', 'belt', 'feather', 'tear', 'coin', 'dagger'];
      useGame.setState({ phase: 'draft', draft: ids.map((d, i) => ({ defId: d, item: items[i], takenBy: i === 2 ? 3 : i === 6 ? 5 : null })) });
      break;
    }
    case '10': {
      baseState(6, 3);
      const players = st().players.map((p, i) => ({ ...p, place: [1, 2, 4, 3, 5, 7, 8, 6][i], alive: i === 0 }));
      players[0].board = [
        P(U('goblin_lord', 3), 3, 0), P(U('lizard_king', 2), 2, 0), P(U('sand_dragon', 2), 4, 0), P(U('needle_lizard', 3), 1, 1),
        P(U('orc_assassin', 2), 5, 1), P(U('bat', 3), 0, 2), P(U('wild_bot', 2), 3, 3), P(U('basilisk', 2), 6, 2),
      ];
      useGame.setState({ players, screen: 'result' });
      break;
    }
  }
}
