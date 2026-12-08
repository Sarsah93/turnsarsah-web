// 게임 진행 상태 (zustand)
// 화면 흐름: title → map(섹터 원정) → game(준비/전투/증강/드래프트) → result
import { create } from 'zustand';
import type { HandType, Placed, Sector, Star, Suit, UnitInst } from '../types';
import { UNITS, UNIT_MAP, WILD_BOT } from '../data/units';
import { HAND_BONUS } from '../data/hands';
import {
  AUGMENTS, BENCH_SIZE, BOARD_COLS, BOARD_ROWS, BOSSES, BOT_PROFILES, ITEMS, MAX_LEVEL, POOL_SIZE, REROLL_COST,
  SHOP_ODDS, STAGE_DAMAGE, XP_COST, XP_TO_NEXT, nextRound, roundInfo, type BossDef, type RoundInfo,
} from '../data/meta';
import { createCombat, runToEnd, survivorsDamage, type CombatState, type TeamSetup } from '../sim/combat';
import { computeHand } from '../sim/synergy';
import { makeRng, newUid, shuffle, type Rng } from '../sim/rng';

export interface PlayerState {
  idx: number;
  name: string;
  avatar: string;
  color: string;
  human: boolean;
  hp: number;
  gold: number;
  level: number;
  xp: number;
  bench: (UnitInst | null)[];
  board: Placed[];
  items: string[];
  augments: string[];
  streak: number;
  alive: boolean;
  place: number;
  shop: (string | null)[];
  locked: boolean;
  favor: { suit: Suit; sector: Sector };
  lastHand: HandType | null;
  overload: number;
  lastResult: 'win' | 'loss' | 'draw' | null;
}

export type Screen = 'title' | 'map' | 'game' | 'result';
export type Phase = 'planning' | 'combat' | 'augment' | 'draft' | 'intro';

export interface DraftOption {
  defId: string;
  item: string;
  takenBy: number | null;
}

export interface Banner {
  title: string;
  sub?: string;
  color?: string;
  kind: 'hand' | 'round' | 'boss' | 'result' | 'info';
  until: number;
}

export interface Matchup {
  a: number;
  b: number | 'creep' | 'boss';
}

interface GameStore {
  screen: Screen;
  phase: Phase;
  stage: number;
  round: number;
  info: RoundInfo;
  timer: number;
  players: PlayerState[];
  pool: Record<string, number>;
  combat: CombatState | null;
  combatRev: number;
  opponent: number | 'creep' | 'boss' | null;
  boss: BossDef | null;
  enemyBoard: Placed[];
  augmentChoices: string[];
  draft: DraftOption[];
  selected: string | null;
  hoverTrait: string | null;
  banner: Banner | null;
  speed: number;
  seed: number;
  rng: Rng;
  freeze: boolean; // 목업 촬영용: 타이머 정지
  combatEndAt: number | null;
  log: string[];

  setScreen: (s: Screen) => void;
  newGame: (seed?: number) => void;
  buy: (slot: number) => void;
  reroll: () => void;
  buyXp: () => void;
  toggleLock: () => void;
  sell: (uid: string) => void;
  move: (uid: string, dest: { kind: 'board'; c: number; r: number } | { kind: 'bench'; i: number }) => void;
  equip: (itemIdx: number, uid: string) => void;
  select: (uid: string | null) => void;
  setHoverTrait: (id: string | null) => void;
  startCombat: () => void;
  tick: (dt: number) => void;
  endCombat: () => void;
  chooseAugment: (id: string) => void;
  pickDraft: (i: number) => void;
  setSpeed: (n: number) => void;
  showBanner: (b: Omit<Banner, 'until'>, secs?: number) => void;
  bump: () => void;
}

// ───────────────────────── 헬퍼 ─────────────────────────
export const human = (s: { players: PlayerState[] }) => s.players[0];

export function findUnit(p: PlayerState, uid: string) {
  const bi = p.bench.findIndex((u) => u?.uid === uid);
  if (bi >= 0) return { unit: p.bench[bi]!, where: 'bench' as const, index: bi };
  const pi = p.board.findIndex((b) => b.unit.uid === uid);
  if (pi >= 0) return { unit: p.board[pi].unit, where: 'board' as const, index: pi };
  return null;
}

function initPool(): Record<string, number> {
  const pool: Record<string, number> = {};
  for (const d of UNITS) pool[d.id] = POOL_SIZE[d.cost];
  pool[WILD_BOT.id] = 6;
  return pool;
}

function rollShop(rng: Rng, pool: Record<string, number>, p: PlayerState): (string | null)[] {
  const odds = SHOP_ODDS[p.level];
  const jokerChance = p.augments.includes('bottom_deal') ? 0.08 : p.level >= 4 ? 0.02 : 0;
  const out: (string | null)[] = [];
  for (let i = 0; i < 5; i++) {
    if (rng() < jokerChance && pool[WILD_BOT.id] > 0) {
      out.push(WILD_BOT.id);
      pool[WILD_BOT.id]--;
      continue;
    }
    let r = rng();
    let cost = 1;
    for (let c = 0; c < 5; c++) {
      if (r < odds[c]) {
        cost = c + 1;
        break;
      }
      r -= odds[c];
    }
    let cands = UNITS.filter((d) => d.cost === cost && pool[d.id] > 0);
    if (!cands.length) cands = UNITS.filter((d) => pool[d.id] > 0 && d.cost <= cost);
    if (!cands.length) {
      out.push(null);
      continue;
    }
    const weights = cands.map((d) => pool[d.id]);
    let w = rng() * weights.reduce((a, b) => a + b, 0);
    let pick = cands[0];
    for (let k = 0; k < cands.length; k++) {
      w -= weights[k];
      if (w <= 0) {
        pick = cands[k];
        break;
      }
    }
    pool[pick.id]--;
    out.push(pick.id);
  }
  return out;
}

function returnShop(pool: Record<string, number>, shop: (string | null)[]) {
  for (const id of shop) if (id) pool[id] = (pool[id] ?? 0) + 1;
}

function returnUnit(pool: Record<string, number>, u: UnitInst) {
  const n = u.star === 1 ? 1 : u.star === 2 ? 3 : 9;
  pool[u.defId] = (pool[u.defId] ?? 0) + n;
}

export function sellValue(u: UnitInst) {
  const c = UNIT_MAP[u.defId].cost;
  return u.star === 1 ? c : u.star === 2 ? c * 3 - 1 : c * 9 - 2;
}

/** 같은 유닛 3개 → 별 업그레이드 (연쇄) */
function tryMerge(p: PlayerState): string | null {
  let merged: string | null = null;
  for (let guard = 0; guard < 4; guard++) {
    const all: { u: UnitInst; where: 'bench' | 'board'; i: number }[] = [];
    p.bench.forEach((u, i) => u && all.push({ u, where: 'bench', i }));
    p.board.forEach((b, i) => all.push({ u: b.unit, where: 'board', i }));
    const groups = new Map<string, typeof all>();
    for (const e of all) {
      if (e.u.star >= 3) continue;
      const k = `${e.u.defId}#${e.u.star}`;
      groups.set(k, [...(groups.get(k) ?? []), e]);
    }
    const g = [...groups.values()].find((x) => x.length >= 3);
    if (!g) break;
    const three = g.slice(0, 3).sort((a, b) => (a.where === 'board' ? -1 : 1) - (b.where === 'board' ? -1 : 1));
    const keep = three[0];
    const items = three.flatMap((e) => e.u.items).slice(0, 3);
    const up: UnitInst = { uid: newUid(), defId: keep.u.defId, star: (keep.u.star + 1) as Star, items };
    // 제거
    const removeUids = new Set(three.map((e) => e.u.uid));
    p.bench = p.bench.map((u) => (u && removeUids.has(u.uid) ? null : u));
    const keepHex = keep.where === 'board' ? p.board[keep.i].hex : null;
    p.board = p.board.filter((b) => !removeUids.has(b.unit.uid));
    if (keepHex) p.board.push({ unit: up, hex: keepHex });
    else {
      const slot = p.bench.findIndex((u) => u === null);
      p.bench[slot] = up;
    }
    merged = up.uid;
  }
  return merged;
}

function addUnit(p: PlayerState, defId: string): boolean {
  const slot = p.bench.findIndex((u) => u === null);
  const inst: UnitInst = { uid: newUid(), defId, star: 1, items: [] };
  if (slot < 0) {
    // 벤치가 가득 차도 합성 가능하면 허용
    const sameCount =
      p.bench.filter((u) => u?.defId === defId && u.star === 1).length + p.board.filter((b) => b.unit.defId === defId && b.unit.star === 1).length;
    if (sameCount < 2) return false;
    p.bench.push(inst);
    tryMerge(p);
    p.bench = p.bench.slice(0, BENCH_SIZE).concat(Array(Math.max(0, BENCH_SIZE - p.bench.length)).fill(null));
    return true;
  }
  p.bench[slot] = inst;
  tryMerge(p);
  return true;
}

function freeHex(p: PlayerState, prefer: 'front' | 'back'): { c: number; r: number } | null {
  const rows = prefer === 'front' ? [0, 1, 2, 3] : [3, 2, 1, 0];
  const cols = [3, 2, 4, 1, 5, 0, 6];
  for (const r of rows) for (const c of cols) if (!p.board.some((b) => b.hex.c === c && b.hex.r === r)) return { c, r };
  return null;
}

// ───────────────────────── 봇 AI ─────────────────────────
const TARGET_LEVEL = [0, 3, 5, 6, 7, 8, 9, 9, 9];

function botValue(p: PlayerState, defId: string) {
  const d = UNIT_MAP[defId];
  let v = d.cost;
  if (d.suit === p.favor.suit) v += 3;
  if (d.sector === p.favor.sector) v += 3;
  const owned = [...p.bench.filter(Boolean), ...p.board.map((b) => b.unit)].filter((u) => u!.defId === defId).length;
  v += owned * 2.5;
  if (defId === WILD_BOT.id) v += 4;
  return v;
}

function botArrange(p: PlayerState) {
  const all = [...p.board.map((b) => b.unit), ...(p.bench.filter(Boolean) as UnitInst[])];
  all.sort((a, b) => UNIT_MAP[b.defId].cost * b.star * b.star - UNIT_MAP[a.defId].cost * a.star * a.star + (botValue(p, b.defId) - botValue(p, a.defId)) * 0.1);
  const onBoard = all.slice(0, p.level);
  const rest = all.slice(p.level);
  p.board = [];
  for (const u of onBoard) {
    const role = UNIT_MAP[u.defId].role;
    const hex = freeHex(p, role === 'tank' || role === 'fighter' ? 'front' : 'back');
    if (hex) p.board.push({ unit: u, hex });
  }
  p.bench = Array(BENCH_SIZE).fill(null);
  rest.slice(0, BENCH_SIZE).forEach((u, i) => (p.bench[i] = u));
  // 아이템 장착
  while (p.items.length && p.board.length) {
    const carrier = p.board.slice().sort((a, b) => UNIT_MAP[b.unit.defId].cost * b.unit.star - UNIT_MAP[a.unit.defId].cost * a.unit.star).find((b) => b.unit.items.length < 3);
    if (!carrier) break;
    carrier.unit.items.push(p.items.shift()!);
  }
}

function botTurn(rng: Rng, pool: Record<string, number>, p: PlayerState, stage: number) {
  const target = TARGET_LEVEL[Math.min(stage, TARGET_LEVEL.length - 1)];
  while (p.level < target && p.level < MAX_LEVEL && p.gold >= XP_COST + 2) {
    p.gold -= XP_COST;
    gainXp(p, 4);
  }
  for (let rolls = 0; rolls < 6; rolls++) {
    const buyable = p.shop
      .map((id, i) => ({ id, i }))
      .filter((x) => x.id && UNIT_MAP[x.id].cost <= p.gold)
      .sort((a, b) => botValue(p, b.id!) - botValue(p, a.id!));
    for (const x of buyable) {
      const d = UNIT_MAP[x.id!];
      const units = p.board.length + p.bench.filter(Boolean).length;
      if (p.gold < d.cost) continue;
      if (units >= p.level + 4 && botValue(p, d.id) < 6) continue;
      if (addUnit(p, d.id)) {
        p.gold -= d.cost;
        p.shop[x.i] = null;
      }
    }
    const reserve = stage >= 4 ? 10 : 30;
    if (p.gold >= reserve + REROLL_COST && stage >= 3) {
      p.gold -= REROLL_COST;
      returnShop(pool, p.shop);
      p.shop = rollShop(rng, pool, p);
    } else break;
  }
  botArrange(p);
}

function gainXp(p: PlayerState, n: number) {
  if (p.level >= MAX_LEVEL) return;
  p.xp += n;
  while (p.level < MAX_LEVEL && p.xp >= XP_TO_NEXT[p.level]) {
    p.xp -= XP_TO_NEXT[p.level];
    p.level++;
  }
  if (p.level >= MAX_LEVEL) p.xp = 0;
}

// ───────────────────────── PvE 구성 ─────────────────────────
function creepBoard(round: number): Placed[] {
  const lineups: Record<number, string[]> = {
    2: ['slime', 'goblin'],
    3: ['slime', 'goblin', 'skink'],
    4: ['mummy', 'goblin', 'skink', 'orc_kid'],
  };
  return (lineups[round] ?? lineups[4]).map((id, i) => ({
    unit: { uid: newUid('c'), defId: id, star: 1 as Star, items: [] },
    hex: { c: [3, 2, 4, 3][i], r: i < 2 ? 0 : 2 },
  }));
}

function bossBoard(boss: BossDef): Placed[] {
  const out: Placed[] = [{ unit: { uid: newUid('b'), defId: boss.unitId, star: 2, items: [] }, hex: { c: 3, r: 1 } }];
  const spots = [[1, 0], [5, 0], [2, 0], [4, 0], [0, 2], [6, 2]];
  boss.minions.forEach((id, i) => {
    const [c, r] = spots[i % spots.length];
    out.push({ unit: { uid: newUid('m'), defId: id, star: boss.stage >= 4 ? 2 : 1, items: [] }, hex: { c, r } });
  });
  return out;
}

function makePlayer(idx: number, rng: Rng): PlayerState {
  const prof = idx === 0 ? { name: '나 (사르사)', avatar: '🤖', color: '#ff5fa2' } : BOT_PROFILES[idx - 1];
  const suits: Suit[] = ['S', 'H', 'D', 'C'];
  const sectors: Sector[] = ['meadow', 'desert', 'forest', 'cave', 'swamp'];
  return {
    idx,
    ...prof,
    human: idx === 0,
    hp: 100,
    gold: 0,
    level: 1,
    xp: 0,
    bench: Array(BENCH_SIZE).fill(null),
    board: [],
    items: [],
    augments: [],
    streak: 0,
    alive: true,
    place: 0,
    shop: [],
    locked: false,
    favor: { suit: suits[Math.floor(rng() * 4)], sector: sectors[Math.floor(rng() * 5)] },
    lastHand: null,
    overload: 0,
    lastResult: null,
  };
}

function teamOf(p: PlayerState, opposingBoss: BossDef | null = null): TeamSetup {
  return { placed: p.board, augments: p.augments, opposingBoss, overloadStacks: p.overload };
}

function income(p: PlayerState, stage: number) {
  const base = stage === 1 ? 3 : 5;
  const interest = Math.min(5, Math.floor(p.gold / 10));
  const s = Math.abs(p.streak);
  const streak = s >= 5 ? 3 : s >= 4 ? 2 : s >= 2 ? 1 : 0;
  return base + interest + streak + (p.lastResult === 'win' && stage > 1 ? 1 : 0);
}

const clonePlayers = (ps: PlayerState[]) => ps.map((p) => ({ ...p, bench: p.bench.slice(), board: p.board.slice(), items: p.items.slice(), shop: p.shop.slice() }));

// ───────────────────────── 스토어 ─────────────────────────
export const useGame = create<GameStore>((set, get) => ({
  screen: 'title',
  phase: 'intro',
  stage: 1,
  round: 1,
  info: roundInfo(1, 1),
  timer: 0,
  players: [],
  pool: initPool(),
  combat: null,
  combatRev: 0,
  opponent: null,
  boss: null,
  enemyBoard: [],
  augmentChoices: [],
  draft: [],
  selected: null,
  hoverTrait: null,
  banner: null,
  speed: 1,
  seed: 1,
  rng: makeRng(1),
  freeze: false,
  combatEndAt: null,
  log: [],

  setScreen: (screen) => set({ screen }),
  bump: () => set((s) => ({ combatRev: s.combatRev + 1 })),
  setSpeed: (speed) => set({ speed }),
  select: (selected) => set({ selected }),
  setHoverTrait: (hoverTrait) => set({ hoverTrait }),
  showBanner: (b, secs = 2.2) => set({ banner: { ...b, until: performance.now() + secs * 1000 } }),

  newGame: (seed = Math.floor(Math.random() * 1e9)) => {
    const rng = makeRng(seed);
    const pool = initPool();
    const players = Array.from({ length: 8 }, (_, i) => makePlayer(i, rng));
    set({
      screen: 'game', stage: 1, round: 1, info: roundInfo(1, 1), players, pool, rng, seed, combat: null, opponent: null, boss: null,
      enemyBoard: [], augmentChoices: [], selected: null, banner: null, log: [], combatEndAt: null,
    });
    beginRound();
  },

  buy: (slot) => {
    const s = get();
    const players = clonePlayers(s.players);
    const p = players[0];
    const id = p.shop[slot];
    if (!id) return;
    const d = UNIT_MAP[id];
    if (p.gold < d.cost) return;
    if (!addUnit(p, id)) {
      s.showBanner({ title: '벤치가 가득 찼어요', kind: 'info' }, 1.2);
      return;
    }
    p.gold -= d.cost;
    p.shop[slot] = null;
    set({ players });
  },

  reroll: () => {
    const s = get();
    const players = clonePlayers(s.players);
    const p = players[0];
    const free = p.augments.includes('prob_warp') && s.rng() < 0.25;
    if (!free && p.gold < REROLL_COST) return;
    if (!free) p.gold -= REROLL_COST;
    returnShop(s.pool, p.shop);
    p.shop = rollShop(s.rng, s.pool, p);
    if (free) s.showBanner({ title: '확률왜곡!', sub: '무료 새로고침', kind: 'info', color: '#8a7aff' }, 1);
    set({ players });
  },

  buyXp: () => {
    const players = clonePlayers(get().players);
    const p = players[0];
    if (p.gold < XP_COST || p.level >= MAX_LEVEL) return;
    p.gold -= XP_COST;
    gainXp(p, 4);
    set({ players });
  },

  toggleLock: () => {
    const players = clonePlayers(get().players);
    players[0].locked = !players[0].locked;
    set({ players });
  },

  sell: (uid) => {
    const s = get();
    const players = clonePlayers(s.players);
    const p = players[0];
    const f = findUnit(p, uid);
    if (!f) return;
    if (f.where === 'board' && s.phase === 'combat') return;
    p.gold += sellValue(f.unit);
    p.items.push(...f.unit.items);
    returnUnit(s.pool, f.unit);
    if (f.where === 'bench') p.bench[f.index] = null;
    else p.board.splice(f.index, 1);
    set({ players, selected: s.selected === uid ? null : s.selected });
  },

  move: (uid, dest) => {
    const s = get();
    const players = clonePlayers(s.players);
    const p = players[0];
    const f = findUnit(p, uid);
    if (!f) return;
    const combat = s.phase === 'combat';
    if (combat && (f.where === 'board' || dest.kind === 'board')) return;
    if (dest.kind === 'board') {
      if (dest.r < 0 || dest.r >= BOARD_ROWS || dest.c < 0 || dest.c >= BOARD_COLS) return;
      const occ = p.board.findIndex((b) => b.hex.c === dest.c && b.hex.r === dest.r);
      if (f.where === 'board') {
        const me = p.board[f.index];
        if (occ >= 0) p.board[occ] = { ...p.board[occ], hex: me.hex };
        p.board[f.index] = { ...me, hex: { c: dest.c, r: dest.r } };
      } else {
        if (occ >= 0) {
          // 교체: 보드 유닛을 벤치로
          const other = p.board[occ];
          p.board[occ] = { unit: f.unit, hex: other.hex };
          p.bench[f.index] = other.unit;
        } else {
          if (p.board.length >= p.level) {
            s.showBanner({ title: `배치 한도 ${p.level}명`, sub: '레벨을 올려 더 배치하세요', kind: 'info' }, 1.4);
            return;
          }
          p.bench[f.index] = null;
          p.board.push({ unit: f.unit, hex: { c: dest.c, r: dest.r } });
        }
      }
    } else {
      const target = p.bench[dest.i];
      if (f.where === 'bench') {
        p.bench[dest.i] = f.unit;
        p.bench[f.index] = target;
      } else {
        const me = p.board[f.index];
        if (target) p.board[f.index] = { unit: target, hex: me.hex };
        else p.board.splice(f.index, 1);
        p.bench[dest.i] = me.unit;
      }
    }
    set({ players });
  },

  equip: (itemIdx, uid) => {
    const players = clonePlayers(get().players);
    const p = players[0];
    const f = findUnit(p, uid);
    if (!f || f.unit.items.length >= 3 || !p.items[itemIdx]) return;
    const it = p.items.splice(itemIdx, 1)[0];
    const nu = { ...f.unit, items: [...f.unit.items, it] };
    if (f.where === 'bench') p.bench[f.index] = nu;
    else p.board[f.index] = { ...p.board[f.index], unit: nu };
    set({ players });
  },

  startCombat: () => {
    const s = get();
    if (s.phase !== 'planning') return;
    const players = clonePlayers(s.players);
    const rng = s.rng;
    // 봇 준비
    players.filter((p) => !p.human && p.alive).forEach((p) => botTurn(rng, s.pool, p, s.stage));
    // 플레이어 보드가 비었으면 벤치에서 자동 배치
    const me = players[0];
    while (me.board.length < me.level && me.bench.some(Boolean)) {
      const i = me.bench.findIndex(Boolean);
      const u = me.bench[i]!;
      const hex = freeHex(me, ['tank', 'fighter'].includes(UNIT_MAP[u.defId].role) ? 'front' : 'back');
      if (!hex) break;
      me.board.push({ unit: u, hex });
      me.bench[i] = null;
    }
    const info = s.info;
    let opponent: GameStore['opponent'] = null;
    let enemyBoard: Placed[] = [];
    let boss: BossDef | null = null;
    let enemySetup: TeamSetup;
    if (info.kind === 'creep') {
      enemyBoard = creepBoard(info.round);
      opponent = 'creep';
      enemySetup = { placed: enemyBoard, augments: [], creep: true };
    } else if (info.kind === 'boss') {
      boss = BOSSES.find((b) => b.stage === s.stage) ?? BOSSES[BOSSES.length - 1];
      enemyBoard = bossBoard(boss);
      opponent = 'boss';
      enemySetup = { placed: enemyBoard, augments: [], boss };
    } else {
      const others = players.filter((p) => p.alive && !p.human);
      const opp = others[Math.floor(rng() * others.length)];
      opponent = opp.idx;
      enemyBoard = opp.board;
      enemySetup = teamOf(opp);
    }
    const combat = createCombat(teamOf(me, boss), enemySetup, Math.floor(rng() * 1e9));
    // 족보 기록
    me.lastHand = combat.hands[0].type;
    set({ players, combat, opponent, enemyBoard, boss, phase: 'combat', selected: null, combatEndAt: null });
    const hb = combat.hands[0];
    if (boss) get().showBanner({ title: `섹터 보스: ${UNIT_MAP[boss.unitId].name}`, sub: boss.ruleText, kind: 'boss', color: '#ff5f6d' }, 2.6);
    else if (me.board.length) get().showBanner({ title: HAND_BONUS[hb.type].name, sub: HAND_BONUS[hb.type].desc, kind: 'hand', color: HAND_BONUS[hb.type].color }, 2.2);
  },

  tick: (dt) => {
    const s = get();
    if (s.freeze || s.screen !== 'game') return;
    if (s.phase === 'planning') {
      const t = s.timer - dt;
      if (t <= 0) get().startCombat();
      else set({ timer: t });
    }
  },

  endCombat: () => {
    const s = get();
    const c = s.combat;
    if (!c) return;
    const players = clonePlayers(s.players);
    const me = players[0];
    const rng = s.rng;
    const info = s.info;

    // 플레이어 전투 결과
    const myWin = c.winner === 0;
    applyResult(me, myWin ? 'win' : c.winner === 1 ? 'loss' : 'draw', s.stage, myWin ? 0 : survivorsDamage(c, 1));
    me.gold += c.goldEarned;
    if (info.kind === 'pvp' && typeof s.opponent === 'number') {
      const opp = players[s.opponent];
      applyResult(opp, c.winner === 1 ? 'win' : c.winner === 0 ? 'loss' : 'draw', s.stage, c.winner === 1 ? 0 : survivorsDamage(c, 0));
    }
    // 전리품 (PvE 승리)
    if (info.kind !== 'pvp' && myWin) {
      const drops = info.kind === 'boss' ? 2 : 1;
      for (let i = 0; i < drops; i++) me.items.push(ITEMS[Math.floor(rng() * ITEMS.length)].id);
      if (info.kind === 'boss') me.gold += 5;
    }
    // 오버로드(과부하) 스택
    if (me.augments.includes('overload')) me.overload = me.lastHand && me.lastHand === c.hands[0].type ? me.overload + 1 : 0;

    // 다른 봇들 헤드리스 전투
    const fought = new Set<number>([0, typeof s.opponent === 'number' ? s.opponent : -1]);
    const rest = shuffle(rng, players.filter((p) => p.alive && !fought.has(p.idx)));
    if (info.kind === 'pvp') {
      for (let i = 0; i < rest.length; i += 2) {
        const a = rest[i];
        const b = rest[i + 1] ?? players.filter((p) => p.alive && p.idx !== a.idx)[0];
        const r = runToEnd(createCombat(teamOf(a), teamOf(b), Math.floor(rng() * 1e9)));
        applyResult(a, r.winner === 0 ? 'win' : r.winner === 1 ? 'loss' : 'draw', s.stage, r.winner === 0 ? 0 : survivorsDamage(r, 1));
        if (rest[i + 1]) applyResult(b, r.winner === 1 ? 'win' : r.winner === 0 ? 'loss' : 'draw', s.stage, r.winner === 1 ? 0 : survivorsDamage(r, 0));
      }
    } else {
      for (const a of rest) {
        const enemy = info.kind === 'boss' && s.boss ? { placed: bossBoard(s.boss), augments: [], boss: s.boss } : { placed: creepBoard(info.round), augments: [], creep: true };
        const r = runToEnd(createCombat(teamOf(a, info.kind === 'boss' ? s.boss : null), enemy, Math.floor(rng() * 1e9)));
        if (r.winner !== 0) a.hp -= STAGE_DAMAGE[s.stage] + survivorsDamage(r, 1);
        else a.items.push(ITEMS[Math.floor(rng() * ITEMS.length)].id);
      }
    }

    // 탈락 처리
    let alive = players.filter((p) => p.alive && p.hp > 0).length;
    const dying = players.filter((p) => p.alive && p.hp <= 0).sort((a, b) => a.hp - b.hp);
    for (const p of dying) {
      p.alive = false;
      p.place = alive + dying.length - dying.indexOf(p);
      p.hp = 0;
      p.board.forEach((b) => returnUnit(s.pool, b.unit));
      p.bench.forEach((u) => u && returnUnit(s.pool, u));
    }
    alive = players.filter((p) => p.alive).length;
    if (!me.alive || alive <= 1) {
      // 남은 생존자는 체력 순으로 순위 확정 (내가 먼저 탈락해도 순위가 겹치지 않도록)
      players
        .filter((p) => p.alive)
        .sort((a, b) => b.hp - a.hp || a.idx - b.idx)
        .forEach((p, i) => (p.place = i + 1));
      set({ players, combat: null, screen: 'result', phase: 'intro' });
      return;
    }

    // 수입 & 경험치
    for (const p of players.filter((p) => p.alive)) {
      p.gold += income(p, s.stage);
      gainXp(p, 2);
    }
    const nr = nextRound(s.stage, s.round);
    set({ players, combat: null, stage: nr.stage, round: nr.round, info: roundInfo(nr.stage, nr.round), boss: null, enemyBoard: [] });
    beginRound();
  },

  chooseAugment: (id) => {
    const s = get();
    const players = clonePlayers(s.players);
    const me = players[0];
    me.augments.push(id);
    if (id === 'chip_invest') me.gold += 12;
    if (id === 'bottom_deal') addUnit(me, WILD_BOT.id);
    // 봇 증강
    for (const p of players.filter((p) => !p.human && p.alive)) {
      const a = AUGMENTS[Math.floor(s.rng() * AUGMENTS.length)].id;
      p.augments.push(a);
      if (a === 'chip_invest') p.gold += 12;
    }
    set({ players, augmentChoices: [] });
    toPlanning();
  },

  pickDraft: (i) => {
    const s = get();
    const opt = s.draft[i];
    if (!opt || opt.takenBy !== null || s.phase !== 'draft') return;
    const players = clonePlayers(s.players);
    const draft = s.draft.map((d) => ({ ...d }));
    // 프로토타입: 플레이어가 먼저 고르고, 나머지는 체력이 낮은 봇부터 가져간다
    draft[i].takenBy = 0;
    const me = players[0];
    if (addUnit(me, opt.defId)) s.pool[opt.defId] = Math.max(0, (s.pool[opt.defId] ?? 0) - 1);
    me.items.push(opt.item);
    const bots = players.filter((p) => !p.human && p.alive).sort((a, b) => a.hp - b.hp);
    for (const b of bots) {
      const free = draft.map((d, k) => ({ d, k })).filter((x) => x.d.takenBy === null);
      if (!free.length) break;
      const best = free.sort((x, y) => botValue(b, y.d.defId) - botValue(b, x.d.defId))[0];
      best.d.takenBy = b.idx;
      addUnit(b, best.d.defId);
      b.items.push(best.d.item);
    }
    set({ players, draft });
    setTimeout(() => {
      if (useGame.getState().phase === 'draft') {
        const st = useGame.getState();
        const nr = nextRound(st.stage, st.round);
        useGame.setState({ stage: nr.stage, round: nr.round, info: roundInfo(nr.stage, nr.round) });
        beginRound();
      }
    }, 1400);
  },
}));

function applyResult(p: PlayerState, r: 'win' | 'loss' | 'draw', stage: number, survivors: number) {
  p.lastResult = r;
  if (r === 'win') p.streak = p.streak > 0 ? p.streak + 1 : 1;
  else {
    p.streak = p.streak < 0 ? p.streak - 1 : -1;
    p.hp -= STAGE_DAMAGE[Math.min(stage, STAGE_DAMAGE.length - 1)] + survivors;
  }
}

function toPlanning() {
  const s = useGame.getState();
  const players = clonePlayers(s.players);
  for (const p of players.filter((p) => p.alive)) {
    if (p.human && p.locked) continue;
    returnShop(s.pool, p.shop);
    p.shop = rollShop(s.rng, s.pool, p);
  }
  players[0].locked = false;
  useGame.setState({ players, phase: 'planning', timer: s.stage === 1 ? 20 : 30 });
  const info = s.info;
  const label = info.kind === 'boss' ? '섹터 보스 라운드' : info.kind === 'creep' ? '야생 노드 정화' : '동기화 대결';
  s.showBanner({ title: `라운드 ${s.stage}-${s.round}`, sub: label, kind: 'round', color: info.kind === 'boss' ? '#ff5f6d' : '#5ac8e0' }, 1.6);
}

function beginRound() {
  const s = useGame.getState();
  const info = s.info;
  if (info.kind === 'draft') {
    const pool = shuffle(s.rng, UNITS.filter((d) => d.cost <= Math.min(5, s.stage + 1)));
    const draft: DraftOption[] = pool.slice(0, 9).map((d) => ({ defId: d.id, item: ITEMS[Math.floor(s.rng() * ITEMS.length)].id, takenBy: null }));
    useGame.setState({ phase: 'draft', draft });
    s.showBanner({ title: '노드 드래프트', sub: '체력이 낮은 순서로 유닛을 고릅니다', kind: 'round', color: '#ffb21e' }, 1.8);
    return;
  }
  if (info.augment) {
    const tier = s.stage === 2 ? 1 : s.stage === 3 ? 2 : 3;
    const mine = human(s).augments;
    const cands = shuffle(s.rng, AUGMENTS.filter((a) => a.tier === tier && !mine.includes(a.id)));
    const extra = shuffle(s.rng, AUGMENTS.filter((a) => a.tier !== tier && !mine.includes(a.id)));
    useGame.setState({ phase: 'augment', augmentChoices: [...cands, ...extra].slice(0, 3).map((a) => a.id) });
    return;
  }
  toPlanning();
}

export type { RoundInfo };
export const computeMyHand = (p: PlayerState) =>
  computeHand(p.board, { mergeSuits: p.augments.includes('dyschromatopsia') });
