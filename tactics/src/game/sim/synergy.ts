// 필드 유닛 → 활성 시너지 / 족보 계산
import type { HandResult, Placed, Suit } from '../types';
import { UNIT_MAP } from '../data/units';
import { TRAITS, type TraitDef } from '../data/traits';
import { evaluateBoard, type EvalOptions } from './poker';

export interface TraitState {
  trait: TraitDef;
  count: number;
  level: number; // 0 = 미발동
  next: number | null;
}

export function computeTraits(placed: Placed[]): TraitState[] {
  const seen = new Set<string>();
  const counts: Record<string, number> = {};
  for (const p of placed) {
    const d = UNIT_MAP[p.unit.defId];
    if (!d || seen.has(d.id) || d.suit === 'W') continue;
    seen.add(d.id);
    counts[d.suit] = (counts[d.suit] ?? 0) + 1;
    counts[d.sector] = (counts[d.sector] ?? 0) + 1;
  }
  return TRAITS.map((t) => {
    const count = counts[t.id] ?? 0;
    const level = t.thresholds.filter((th) => count >= th).length;
    const next = t.thresholds.find((th) => count < th) ?? null;
    return { trait: t, count, level, next };
  })
    .filter((s) => s.count > 0)
    .sort((a, b) => b.level - a.level || b.count - a.count);
}

export function computeHand(placed: Placed[], opt: EvalOptions = {}): HandResult {
  return evaluateBoard(
    placed.map((p) => {
      const d = UNIT_MAP[p.unit.defId];
      return { uid: p.unit.uid, rank: d.rank, suit: d.suit as Suit | 'W' };
    }),
    opt,
  );
}
