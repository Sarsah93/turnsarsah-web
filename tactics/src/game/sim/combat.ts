// 결정론적 자동 전투 시뮬레이터 (고정 틱 20Hz)
// 렌더러와 완전히 분리되어 있어 헤드리스(봇끼리 전투, 테스트)로도 동작한다.
import type { HandResult, HandType, Placed, StatusKind, Suit } from '../types';
import { STAR_MULT, UNIT_MAP } from '../data/units';
import { HAND_BONUS, HAND_ORDER } from '../data/hands';
import { TRAIT_VALUES } from '../data/traits';
import { ITEM_MAP, type BossDef } from '../data/meta';
import { computeHand, computeTraits } from './synergy';
import { cellToWorld, enemyCell, hexDist, neighbors, playerCell, type Cell } from './hex';
import { makeRng, type Rng } from './rng';

export const TICK = 0.05;
export const MAX_TIME = 32;
const MOVE_TIME = 0.45;

export interface Status {
  kind: StatusKind;
  t: number;
  power: number;
  age: number;
}

export interface Fighter extends Cell {
  id: number;
  uid: string;
  defId: string;
  team: 0 | 1;
  star: number;
  hp: number;
  maxHp: number;
  ad: number;
  ap: number;
  baseAs: number;
  range: number;
  armor: number;
  mr: number;
  mana: number;
  maxMana: number;
  manaRegen: number;
  crit: number;
  cd: number;
  target: number | null;
  from: Cell | null;
  moveT: number;
  statuses: Status[];
  shield: number;
  shieldT: number;
  alive: boolean;
  lifesteal: number;
  bleedChance: number;
  poisonChance: number;
  echoChance: number;
  slowOnHit: number;
  regenPct: number;
  dodge: number;
  dmgTaken: number;
  dmgDealt: number;
  doubleCast: boolean;
  invulnT: number;
  isBoss: boolean;
  berserk: boolean;
  scoring: boolean;
  castFlash: number;
  hitFlash: number;
  attackAnim: number;
  totalDamage: number;
  executeBonus: number;
}

export type CombatEvent =
  | { t: number; type: 'attack'; src: number; dst: number; ranged: boolean }
  | { t: number; type: 'dmg'; dst: number; amount: number; crit: boolean; magic: boolean; dot?: boolean }
  | { t: number; type: 'heal'; dst: number; amount: number }
  | { t: number; type: 'cast'; src: number; dst: number | null; name: string; kind: string; radius: number }
  | { t: number; type: 'death'; dst: number }
  | { t: number; type: 'revive'; dst: number }
  | { t: number; type: 'miss'; dst: number }
  | { t: number; type: 'gold'; src: number };

export interface TeamSetup {
  placed: Placed[];
  augments: string[];
  /** 보스 라운드 등에서 상대 쪽 보스 정의 */
  boss?: BossDef | null;
  /** 상대 보스 규칙 영향 받는지 */
  opposingBoss?: BossDef | null;
  overloadStacks?: number;
  /** PvE 야생 노드: 능력치 약화 */
  creep?: boolean;
}

export interface CombatState {
  time: number;
  fighters: Fighter[];
  events: CombatEvent[];
  over: boolean;
  winner: 0 | 1 | -1;
  rng: Rng;
  revived: [boolean, boolean];
  hands: [HandResult, HandResult];
  augments: [string[], string[]];
  goldEarned: number;
}

export function handOptions(setup: TeamSetup) {
  const b = setup.opposingBoss;
  return {
    mergeSuits: setup.augments.includes('dyschromatopsia'),
    banSuit: b?.rule === 'BAN_SUIT' ? ('H' as Suit) : null,
  };
}

/** 팀 구성 → 전투 유닛 목록 (시너지·족보·증강·아이템 반영) */
function buildFighters(setup: TeamSetup, team: 0 | 1, startId: number): { fighters: Fighter[]; hand: HandResult } {
  const traits = computeTraits(setup.placed);
  const lvl = (id: string) => traits.find((t) => t.trait.id === id)?.level ?? 0;
  const hand = computeHand(setup.placed, handOptions(setup));
  let handType: HandType = hand.type;
  if (setup.augments.includes('pattern_jam') && setup.placed.length > 0) {
    const i = Math.min(HAND_ORDER.length - 1, HAND_ORDER.indexOf(handType) + 1);
    handType = HAND_ORDER[i];
  }
  const hb = HAND_BONUS[handType];
  const halfHand = setup.opposingBoss?.rule === 'BLIND_HAND' ? 0.5 : 1;
  const scoring = new Set(hand.scoring);
  const aug = new Set(setup.augments);
  const overload = 1 + 0.1 * Math.min(3, setup.overloadStacks ?? 0);

  const fighters = setup.placed.map((p, i): Fighter => {
    const d = UNIT_MAP[p.unit.defId];
    const sm = STAR_MULT[p.unit.star];
    const cell = team === 0 ? playerCell(p.hex.c, p.hex.r) : enemyCell(p.hex.c, p.hex.r);
    let hp = d.hp * sm;
    let ad = d.ad * sm;
    let ap = 1;
    let as = d.as;
    let armor = d.armor;
    let mr = d.mr;
    let crit = 0.2;
    let startMana = d.startMana;
    let regen = 0;
    let manaRegen = 0;

    // 문양 시너지
    if (d.suit === 'S') { ad *= 1 + TRAIT_VALUES.S.ad[lvl('S')]; crit += TRAIT_VALUES.S.crit[lvl('S')]; }
    if (d.suit === 'H') { hp += TRAIT_VALUES.H.hp[lvl('H')]; regen += TRAIT_VALUES.H.regen[lvl('H')]; }
    if (d.suit === 'D') { ap += TRAIT_VALUES.D.ap[lvl('D')]; manaRegen += TRAIT_VALUES.D.manaRegen[lvl('D')]; }
    if (d.suit === 'C') { armor += TRAIT_VALUES.C.def[lvl('C')]; mr += TRAIT_VALUES.C.def[lvl('C')]; }

    // 아이템
    for (const it of p.unit.items) {
      const s = ITEM_MAP[it]?.stats ?? {};
      ad *= 1 + (s.ad ?? 0);
      ap += s.ap ?? 0;
      hp += s.hp ?? 0;
      armor += s.armor ?? 0;
      mr += s.mr ?? 0;
      as *= 1 + (s.as ?? 0);
      startMana += s.mana ?? 0;
      crit += s.crit ?? 0;
    }

    // 족보 보너스 (참여 유닛만)
    const isScoring = scoring.has(p.unit.uid);
    if (isScoring) {
      hp *= 1 + hb.hp * halfHand;
      ad *= 1 + hb.ad * halfHand;
      as *= 1 + hb.as * halfHand;
      startMana += hb.startMana * halfHand;
    }

    // 증강
    if (aug.has('prepper')) hp += 150;
    if (aug.has('sharp_cards')) ad *= 1.15;
    if (aug.has('biorhythm')) regen += 0.015;

    if (setup.creep) {
      hp *= 0.55;
      ad *= 0.6;
    }
    const isBoss = !!setup.boss && setup.boss.unitId === d.id && i === 0;
    if (isBoss) {
      hp *= 3.2;
      ad *= 1.6;
      armor += 30;
      mr += 30;
    }

    const sector = d.sector as keyof typeof TRAIT_VALUES;
    return {
      id: startId + i,
      uid: p.unit.uid,
      defId: d.id,
      team,
      star: p.unit.star,
      ...cell,
      hp,
      maxHp: hp,
      ad,
      ap,
      baseAs: Math.min(as, 2.5),
      range: d.range,
      armor,
      mr,
      mana: Math.min(startMana, d.mana - 1),
      maxMana: d.mana,
      manaRegen,
      crit: Math.min(crit, 0.9),
      cd: 0.15 + ((startId + i) % 5) * 0.07,
      target: null,
      from: null,
      moveT: 1,
      statuses: [],
      shield: 0,
      shieldT: 0,
      alive: true,
      lifesteal: d.sector === 'forest' ? TRAIT_VALUES.forest.lifesteal[lvl('forest')] : 0,
      bleedChance: (sector === 'meadow' ? TRAIT_VALUES.meadow.chance[lvl('meadow')] : 0) + (aug.has('utilization') ? 0.1 : 0),
      poisonChance: (sector === 'desert' ? TRAIT_VALUES.desert.chance[lvl('desert')] : 0) + (aug.has('utilization') ? 0.1 : 0),
      echoChance: d.sector === 'cave' ? TRAIT_VALUES.cave.chance[lvl('cave')] : 0,
      slowOnHit: d.sector === 'swamp' ? TRAIT_VALUES.swamp.slow[lvl('swamp')] : 0,
      regenPct: regen,
      dodge: aug.has('oneness') ? 0.12 : 0,
      dmgTaken: aug.has('gear') ? 0.88 : 1,
      dmgDealt: aug.has('overload') ? overload : 1,
      doubleCast: isScoring && !!hb.doubleCast,
      invulnT: isScoring ? (hb.invuln ?? 0) : 0,
      isBoss,
      berserk: false,
      scoring: isScoring,
      castFlash: 0,
      hitFlash: 0,
      attackAnim: 0,
      totalDamage: 0,
      executeBonus: aug.has('unstable_sync') ? 0.2 : 0,
    };
  });
  return { fighters, hand };
}

export function createCombat(a: TeamSetup, b: TeamSetup, seed: number): CombatState {
  const A = buildFighters(a, 0, 0);
  const B = buildFighters(b, 1, 100);
  const rng = makeRng(seed);
  const fighters = [...A.fighters, ...B.fighters];
  // 보스 규칙
  const boss = b.boss;
  if (boss?.rule === 'ECHO') B.fighters.forEach((f) => (f.echoChance += 0.4));
  if (boss?.rule === 'MUD') {
    const pool = A.fighters.slice();
    for (let k = 0; k < 2 && pool.length; k++) {
      const f = pool.splice(Math.floor(rng() * pool.length), 1)[0];
      f.statuses.push({ kind: 'stun', t: 3, power: 0, age: 0 });
    }
  }
  return {
    time: 0,
    fighters,
    events: [],
    over: fighters.every((f) => f.team === 1) || fighters.every((f) => f.team === 0),
    winner: A.fighters.length === 0 ? (B.fighters.length ? 1 : -1) : B.fighters.length === 0 ? 0 : -1,
    rng,
    revived: [false, false],
    hands: [A.hand, B.hand],
    augments: [a.augments, b.augments],
    goldEarned: 0,
  };
}

// ───────────────────────── 유틸 ─────────────────────────
const alive = (s: CombatState) => s.fighters.filter((f) => f.alive);
const enemiesOf = (s: CombatState, f: Fighter) => s.fighters.filter((o) => o.alive && o.team !== f.team);
const alliesOf = (s: CombatState, f: Fighter) => s.fighters.filter((o) => o.alive && o.team === f.team);
const byId = (s: CombatState, id: number | null) => (id == null ? undefined : s.fighters.find((f) => f.id === id));
const has = (f: Fighter, k: StatusKind) => f.statuses.some((st) => st.kind === k);
const starPow = (f: Fighter) => [0, 1, 1.6, 2.6][f.star];

function occupied(s: CombatState, c: Cell) {
  return s.fighters.some((f) => f.alive && f.C === c.C && f.R === c.R);
}

function addStatus(f: Fighter, kind: StatusKind, t: number, power = 0) {
  const ex = f.statuses.find((s) => s.kind === kind);
  if (ex) {
    ex.t = Math.max(ex.t, t);
    ex.power = Math.max(ex.power, power);
  } else f.statuses.push({ kind, t, power, age: 0 });
}

function currentAs(f: Fighter) {
  let as = f.baseAs;
  const slow = f.statuses.find((s) => s.kind === 'slow');
  if (slow) as *= 1 - slow.power;
  const rally = f.statuses.find((s) => s.kind === 'rally');
  if (rally) as *= 1 + rally.power;
  if (f.berserk) as *= 2;
  return Math.max(0.2, as);
}

function dealDamage(s: CombatState, src: Fighter | null, dst: Fighter, raw: number, magic: boolean, crit = false, dot = false) {
  if (!dst.alive) return 0;
  if (dst.invulnT > 0) return 0;
  if (!dot && src && dst.dodge > 0 && s.rng() < dst.dodge) {
    s.events.push({ t: s.time, type: 'miss', dst: dst.id });
    return 0;
  }
  let amt = raw;
  if (!dot) amt *= 100 / (100 + Math.max(0, magic ? dst.mr : dst.armor));
  amt *= dst.dmgTaken;
  if (src) {
    amt *= src.dmgDealt;
    if (src.executeBonus && dst.hp < dst.maxHp * 0.5) amt *= 1 + src.executeBonus;
  }
  amt = Math.max(1, amt);
  if (dst.shield > 0) {
    const absorbed = Math.min(dst.shield, amt);
    dst.shield -= absorbed;
    amt -= absorbed;
  }
  dst.hp -= amt;
  dst.hitFlash = 0.15;
  if (!dot) dst.mana = Math.min(dst.maxMana, dst.mana + Math.min(12, amt * 0.035));
  if (src) {
    src.totalDamage += amt;
    if (src.lifesteal > 0 && !dot) heal(s, src, amt * src.lifesteal, true);
  }
  s.events.push({ t: s.time, type: 'dmg', dst: dst.id, amount: Math.round(amt), crit, magic, dot });
  if (dst.hp <= 0) kill(s, dst);
  return amt;
}

function heal(s: CombatState, f: Fighter, amount: number, silent = false) {
  if (!f.alive) return;
  const before = f.hp;
  f.hp = Math.min(f.maxHp, f.hp + amount);
  if (!silent && f.hp - before > 1) s.events.push({ t: s.time, type: 'heal', dst: f.id, amount: Math.round(f.hp - before) });
}

function kill(s: CombatState, f: Fighter) {
  const team = f.team;
  if (!s.revived[team] && s.augments[team].includes('phase_shift')) {
    s.revived[team] = true;
    f.hp = f.maxHp * 0.5;
    f.statuses = [];
    s.events.push({ t: s.time, type: 'revive', dst: f.id });
    return;
  }
  f.alive = false;
  f.hp = 0;
  s.events.push({ t: s.time, type: 'death', dst: f.id });
}

function findTarget(s: CombatState, f: Fighter): Fighter | undefined {
  const es = enemiesOf(s, f);
  let best: Fighter | undefined;
  let bd = 1e9;
  for (const e of es) {
    const d = hexDist(f, e) + e.hp / (e.maxHp * 50);
    if (d < bd) {
      bd = d;
      best = e;
    }
  }
  return best;
}

function onHitEffects(s: CombatState, f: Fighter, t: Fighter) {
  if (f.bleedChance && s.rng() < f.bleedChance) addStatus(t, 'bleed', 3, 0.025);
  if (f.poisonChance && s.rng() < f.poisonChance) addStatus(t, 'poison', 4, 0.01);
  if (f.slowOnHit) addStatus(t, 'slow', 3, f.slowOnHit);
}

function basicAttack(s: CombatState, f: Fighter, t: Fighter) {
  f.attackAnim = 0.3;
  s.events.push({ t: s.time, type: 'attack', src: f.id, dst: t.id, ranged: f.range > 1 });
  const crit = s.rng() < f.crit;
  dealDamage(s, f, t, f.ad * (crit ? 1.5 : 1), false, crit);
  onHitEffects(s, f, t);
  if (f.echoChance && t.alive && s.rng() < f.echoChance) dealDamage(s, f, t, f.ad * 0.7, false);
  f.mana = Math.min(f.maxMana, f.mana + 10);
}

// ───────────────────────── 스킬 ─────────────────────────
function cast(s: CombatState, f: Fighter) {
  const d = UNIT_MAP[f.defId];
  const ab = d.ability;
  const target = byId(s, f.target);
  const sp = starPow(f);
  const mag = (v: number) => v * sp * f.ap; // 고정 수치 스킬 위력
  const phys = (mult: number) => f.ad * mult * (0.85 + 0.15 * f.ap);
  const val = (p: number) => (p < 10 ? phys(p) : mag(p));
  const isMagic = ab.power >= 10;
  const statusApply = (e: Fighter) => {
    if (!ab.status) return;
    const pw = ab.status === 'slow' ? 0.3 : ab.status === 'bleed' ? 0.03 : ab.status === 'poison' ? 0.012 : ab.status === 'burn' ? 0.03 : 0;
    addStatus(e, ab.status === 'petrify' ? 'stun' : ab.status, ab.duration ?? 3, pw);
  };
  s.events.push({ t: s.time, type: 'cast', src: f.id, dst: target?.id ?? null, name: ab.name, kind: ab.kind, radius: ab.radius ?? 0 });
  f.castFlash = 0.6;

  switch (ab.kind) {
    case 'strike': {
      if (!target) break;
      const dealt = dealDamage(s, f, target, val(ab.power), isMagic);
      statusApply(target);
      if (d.id === 'bat') heal(s, f, dealt * 0.5);
      if (d.id === 'lizard_king' && !target.alive) f.mana = f.maxMana * 0.5;
      break;
    }
    case 'cleave': {
      if (!target) break;
      const r = ab.radius ?? 1;
      for (const e of enemiesOf(s, f)) {
        if (hexDist(e, target) <= r) {
          dealDamage(s, f, e, val(ab.power), isMagic);
          statusApply(e);
        }
      }
      break;
    }
    case 'bolt': {
      const n = ab.radius && ab.radius >= 3 ? ab.radius : 1;
      const es = enemiesOf(s, f).sort((x, y) => hexDist(f, x) - hexDist(f, y)).slice(0, n);
      const splash = ab.radius && ab.radius < 3 ? ab.radius : 0;
      for (const e of es) {
        dealDamage(s, f, e, val(ab.power), true);
        statusApply(e);
        if (splash) for (const o of enemiesOf(s, f)) if (o !== e && hexDist(o, e) <= splash) dealDamage(s, f, o, val(ab.power) * 0.5, true);
      }
      break;
    }
    case 'heal': {
      if (d.id === 'crocodile' && target) dealDamage(s, f, target, mag(180), true);
      const allies = alliesOf(s, f);
      const tgt = d.id === 'wild_bot' ? allies.sort((x, y) => x.hp / x.maxHp - y.hp / y.maxHp)[0] : f;
      if (tgt) {
        heal(s, tgt, tgt.maxHp * ab.power * (0.8 + 0.2 * sp) * f.ap);
        if (ab.status === 'regen') addStatus(tgt, 'regen', ab.duration ?? 4, 0.04);
      }
      break;
    }
    case 'shield': {
      f.shield += mag(ab.power);
      f.shieldT = ab.duration ?? 4;
      break;
    }
    case 'stun': {
      if (!target) break;
      const r = ab.radius ?? 0;
      const hits = r ? enemiesOf(s, f).filter((e) => hexDist(e, target) <= r) : [target];
      for (const e of hits) {
        dealDamage(s, f, e, mag(ab.power), true);
        addStatus(e, 'stun', ab.duration ?? 1.5);
        if (ab.status && ab.status !== 'petrify') statusApply(e);
      }
      break;
    }
    case 'dot': {
      if (!target) break;
      const r = ab.radius ?? 0;
      for (const e of enemiesOf(s, f)) {
        if (hexDist(e, target) <= r) {
          dealDamage(s, f, e, mag(ab.power), true);
          statusApply(e);
        }
      }
      break;
    }
    case 'rally': {
      for (const a of alliesOf(s, f)) if (hexDist(a, f) <= (ab.radius ?? 2)) addStatus(a, 'rally', ab.duration ?? 4, ab.power * (0.8 + 0.2 * sp));
      break;
    }
    case 'gold': {
      if (target) dealDamage(s, f, target, mag(ab.power), true);
      if (f.team === 0 && s.rng() < 0.5) {
        s.goldEarned += 1;
        s.events.push({ t: s.time, type: 'gold', src: f.id });
      }
      break;
    }
    case 'leap': {
      const es = enemiesOf(s, f);
      const far = es.sort((x, y) => hexDist(f, y) - hexDist(f, x))[0];
      if (!far) break;
      const spot = neighbors(far).filter((c) => !occupied(s, c)).sort((x, y) => hexDist(f, x) - hexDist(f, y))[0];
      if (spot) {
        f.from = { C: f.C, R: f.R };
        f.C = spot.C;
        f.R = spot.R;
        f.moveT = 0.4;
      }
      f.target = far.id;
      dealDamage(s, f, far, val(ab.power), isMagic);
      if (ab.status === 'stun') addStatus(far, 'stun', ab.duration ?? 1);
      break;
    }
  }
}

// ───────────────────────── 메인 틱 ─────────────────────────
export function step(s: CombatState, dt = TICK) {
  if (s.over) return;
  s.time += dt;
  const living = alive(s);

  for (const f of living) {
    if (!f.alive) continue;
    f.castFlash = Math.max(0, f.castFlash - dt);
    f.hitFlash = Math.max(0, f.hitFlash - dt);
    f.attackAnim = Math.max(0, f.attackAnim - dt);
    f.invulnT = Math.max(0, f.invulnT - dt);
    if (f.shieldT > 0) {
      f.shieldT -= dt;
      if (f.shieldT <= 0) f.shield = 0;
    }
    if (f.regenPct) heal(s, f, f.maxHp * f.regenPct * dt, true);
    if (f.manaRegen) f.mana = Math.min(f.maxMana, f.mana + f.manaRegen * dt);

    // 상태이상 틱
    for (const st of f.statuses) {
      st.t -= dt;
      st.age += dt;
      if (st.kind === 'bleed' || st.kind === 'burn') dealDamage(s, null, f, f.maxHp * st.power * dt, true, false, true);
      if (st.kind === 'poison') dealDamage(s, null, f, f.maxHp * (st.power + 0.006 * st.age) * dt, true, false, true);
      if (st.kind === 'regen') heal(s, f, f.maxHp * st.power * dt, true);
    }
    f.statuses = f.statuses.filter((st) => st.t > 0);
    if (!f.alive) continue;

    // 보스 버서커
    if (f.isBoss && !f.berserk && f.hp < f.maxHp * 0.5 && UNIT_MAP[f.defId].id === 'orc_lord') f.berserk = true;

    // 이동 중
    if (f.moveT < 1) {
      f.moveT = Math.min(1, f.moveT + dt / MOVE_TIME);
      if (f.moveT >= 1) f.from = null;
      continue;
    }
    if (has(f, 'stun')) continue;

    let t = byId(s, f.target);
    if (!t || !t.alive) {
      t = findTarget(s, f);
      f.target = t?.id ?? null;
    }
    if (!t) continue;

    const dist = hexDist(f, t);
    if (f.mana >= f.maxMana && dist <= Math.max(f.range, 4)) {
      f.mana = 0;
      cast(s, f);
      if (f.doubleCast) cast(s, f);
      continue;
    }
    if (dist <= f.range) {
      f.cd -= dt;
      if (f.cd <= 0) {
        basicAttack(s, f, t);
        f.cd = 1 / currentAs(f);
      }
    } else {
      // 한 칸 이동: 목표에 더 가까워지는 빈 칸
      const opts = neighbors(f).filter((c) => !occupied(s, c));
      let best: Cell | null = null;
      let bd = dist;
      for (const c of opts) {
        const d2 = hexDist(c, t);
        if (d2 < bd) {
          bd = d2;
          best = c;
        }
      }
      if (best) {
        f.from = { C: f.C, R: f.R };
        f.C = best.C;
        f.R = best.R;
        f.moveT = 0;
      } else {
        // 막혀 있으면 다른 목표 탐색
        f.target = null;
      }
    }
  }

  const a = s.fighters.some((f) => f.alive && f.team === 0);
  const b = s.fighters.some((f) => f.alive && f.team === 1);
  if (!a || !b || s.time >= MAX_TIME) {
    s.over = true;
    s.winner = a && !b ? 0 : b && !a ? 1 : -1;
  }
}

export function runToEnd(s: CombatState) {
  let guard = 0;
  while (!s.over && guard++ < 2000) step(s);
  return s;
}

/** 렌더용 보간 위치 */
export function fighterWorld(f: Fighter): [number, number] {
  const [x1, z1] = cellToWorld(f.C, f.R);
  if (!f.from || f.moveT >= 1) return [x1, z1];
  const [x0, z0] = cellToWorld(f.from.C, f.from.R);
  const t = f.moveT * f.moveT * (3 - 2 * f.moveT);
  return [x0 + (x1 - x0) * t, z0 + (z1 - z0) * t];
}

export function survivorsDamage(s: CombatState, team: 0 | 1) {
  return s.fighters.filter((f) => f.alive && f.team === team).reduce((sum, f) => sum + (f.star >= 2 ? 2 : 1), 0);
}
