// 필드 유닛의 카드(숫자+문양)로 최고 포커 족보를 판정한다.
// 와일드 봇(조커)은 어떤 카드로든 대체 가능.
import type { HandResult, HandType, Rank, Suit } from '../types';
import { HAND_ORDER } from '../data/hands';

export interface CardIn {
  uid: string;
  rank: Rank | 0; // 0 = 와일드
  suit: Suit | 'W';
}

interface Concrete {
  uid: string;
  rank: Rank;
  suit: Suit;
  wild: boolean;
}

const SUITS: Suit[] = ['S', 'H', 'D', 'C'];
const RANKS: Rank[] = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14];

function combos<T>(arr: T[], k: number): T[][] {
  const out: T[][] = [];
  const rec = (start: number, cur: T[]) => {
    if (cur.length === k) return void out.push(cur.slice());
    for (let i = start; i < arr.length; i++) {
      cur.push(arr[i]);
      rec(i + 1, cur);
      cur.pop();
    }
  };
  rec(0, []);
  return out;
}

/** 구체 카드 ≤5장 평가 → [카테고리 인덱스, 참여 인덱스, 타이브레이크] */
function evalConcrete(cards: Concrete[], mergeSuits: boolean): { cat: number; idx: number[]; tb: number } {
  const suitOf = (s: Suit) => (mergeSuits ? (s === 'D' ? 'H' : s === 'C' ? 'S' : s) : s);
  const n = cards.length;
  const byRank = new Map<number, number[]>();
  cards.forEach((c, i) => byRank.set(c.rank, [...(byRank.get(c.rank) ?? []), i]));
  const groups = [...byRank.entries()].sort((a, b) => b[1].length - a[1].length || b[0] - a[0]);

  let isFlush = false;
  let isStraight = false;
  let topStraight = 0;
  if (n === 5) {
    isFlush = cards.every((c) => suitOf(c.suit) === suitOf(cards[0].suit));
    const rs = [...new Set(cards.map((c) => c.rank))].sort((a, b) => a - b);
    if (rs.length === 5) {
      if (rs[4] - rs[0] === 4) {
        isStraight = true;
        topStraight = rs[4];
      } else if (rs.join(',') === '2,3,4,5,14') {
        isStraight = true;
        topStraight = 5;
      }
    }
  }
  const all = cards.map((_, i) => i);
  const sumR = (ix: number[]) => ix.reduce((s, i) => s + cards[i].rank, 0);

  if (isStraight && isFlush) {
    return topStraight === 14 ? { cat: 9, idx: all, tb: 14 } : { cat: 8, idx: all, tb: topStraight };
  }
  const g0 = groups[0]?.[1] ?? [];
  const g1 = groups[1]?.[1] ?? [];
  if (g0.length === 4) return { cat: 7, idx: g0, tb: groups[0][0] };
  if (g0.length === 3 && g1.length >= 2) return { cat: 6, idx: [...g0, ...g1.slice(0, 2)], tb: groups[0][0] * 20 + groups[1][0] };
  if (isFlush) return { cat: 5, idx: all, tb: sumR(all) };
  if (isStraight) return { cat: 4, idx: all, tb: topStraight };
  if (g0.length === 3) return { cat: 3, idx: g0, tb: groups[0][0] };
  if (g0.length === 2 && g1.length === 2) return { cat: 2, idx: [...g0, ...g1], tb: groups[0][0] * 20 + groups[1][0] };
  if (g0.length === 2) return { cat: 1, idx: g0, tb: groups[0][0] };
  let hi = 0;
  cards.forEach((c, i) => {
    if (c.rank > cards[hi].rank) hi = i;
  });
  return { cat: 0, idx: n ? [hi] : [], tb: n ? cards[hi].rank : 0 };
}

const cache = new Map<string, HandResult>();

export interface EvalOptions {
  mergeSuits?: boolean; // 색각이상 증강
  banSuit?: Suit | null; // 보스 규칙: 해당 문양 제외
}

export function evaluateBoard(cardsIn: CardIn[], opt: EvalOptions = {}): HandResult {
  const cards = cardsIn.filter((c) => !(opt.banSuit && c.suit === opt.banSuit));
  const key = cards.map((c) => `${c.uid}:${c.rank}${c.suit}`).sort().join('|') + `#${opt.mergeSuits ? 1 : 0}${opt.banSuit ?? ''}`;
  const hit = cache.get(key);
  if (hit) return hit;

  if (cards.length === 0) return { type: 'HIGH_CARD', scoring: [], cards: [] };

  // 와일드는 최대 2장까지만 대체 탐색 (나머지는 A♠로 고정)
  const k = Math.min(5, cards.length);
  let best: { cat: number; tb: number; chosen: Concrete[]; idx: number[] } | null = null;

  for (const combo of combos(cards, k)) {
    const wilds = combo.filter((c) => c.rank === 0);
    const fixed: Concrete[] = combo
      .filter((c) => c.rank !== 0)
      .map((c) => ({ uid: c.uid, rank: c.rank as Rank, suit: c.suit as Suit, wild: false }));
    const subs: Concrete[][] = [];
    if (wilds.length === 0) subs.push([]);
    else {
      const opts = RANKS.flatMap((r) => SUITS.map((s) => [r, s] as const));
      const w0 = wilds[0];
      const w1 = wilds[1];
      for (const [r, s] of opts) {
        const a: Concrete = { uid: w0.uid, rank: r, suit: s, wild: true };
        if (!w1) subs.push([a]);
        else for (const [r2, s2] of opts) subs.push([a, { uid: w1.uid, rank: r2, suit: s2, wild: true }]);
      }
      for (const extra of wilds.slice(2)) subs.forEach((sb) => sb.push({ uid: extra.uid, rank: 14, suit: 'S', wild: true }));
    }
    for (const sub of subs) {
      const hand = [...fixed, ...sub];
      const r = evalConcrete(hand, !!opt.mergeSuits);
      // 같은 카테고리면: 타이브레이크 높은 쪽, 그다음 와일드를 덜 쓴 쪽
      if (!best || r.cat > best.cat || (r.cat === best.cat && r.tb > best.tb)) {
        best = { cat: r.cat, tb: r.tb, chosen: hand, idx: r.idx };
      }
    }
  }
  const b = best!;
  const res: HandResult = {
    type: HAND_ORDER[b.cat] as HandType,
    scoring: b.idx.map((i) => b.chosen[i].uid),
    cards: b.idx.map((i) => ({ rank: b.chosen[i].rank, suit: b.chosen[i].suit, uid: b.chosen[i].uid, wild: b.chosen[i].wild })),
  };
  if (cache.size > 4000) cache.clear();
  cache.set(key, res);
  return res;
}
