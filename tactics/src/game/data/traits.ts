// 시너지: 문양(직업) 4종 + 섹터(출신) 5종
import type { Sector, Suit } from '../types';

export interface TraitDef {
  id: string;
  name: string;
  icon: string;
  color: string;
  kind: 'suit' | 'sector';
  key: Suit | Sector;
  thresholds: number[];
  desc: string;
  levels: string[];
}

export const TRAITS: TraitDef[] = [
  {
    id: 'S', name: '스페이드 · 블레이드', icon: '♠', color: '#3b4a6b', kind: 'suit', key: 'S', thresholds: [2, 4, 6],
    desc: '스페이드 유닛의 공격력과 치명타 확률이 증가합니다.',
    levels: ['공격력 +15%, 치명타 +10%', '공격력 +30%, 치명타 +20%', '공격력 +55%, 치명타 +35%'],
  },
  {
    id: 'H', name: '하트 · 바이탈', icon: '♥', color: '#e2475f', kind: 'suit', key: 'H', thresholds: [2, 4, 6],
    desc: '하트 유닛의 최대 체력이 증가하고 초당 체력을 회복합니다.',
    levels: ['체력 +200, 초당 1% 회복', '체력 +450, 초당 2% 회복', '체력 +800, 초당 3.5% 회복'],
  },
  {
    id: 'D', name: '다이아 · 프리즘', icon: '♦', color: '#ff8a3d', kind: 'suit', key: 'D', thresholds: [2, 4, 6],
    desc: '다이아 유닛의 스킬 위력과 마나 회복이 증가합니다.',
    levels: ['스킬 위력 +20%, 초당 마나 +2', '스킬 위력 +45%, 초당 마나 +4', '스킬 위력 +80%, 초당 마나 +7'],
  },
  {
    id: 'C', name: '클로버 · 아이언', icon: '♣', color: '#2f9e6e', kind: 'suit', key: 'C', thresholds: [2, 4, 6],
    desc: '클로버 유닛의 방어력과 마법 저항력이 증가합니다.',
    levels: ['방어/마저 +25', '방어/마저 +55', '방어/마저 +95'],
  },
  {
    id: 'meadow', name: '초원 · 고블린 무리', icon: '🌿', color: '#6cc04a', kind: 'sector', key: 'meadow', thresholds: [2, 4, 6],
    desc: '초원 유닛의 공격이 확률적으로 출혈을 일으킵니다.',
    levels: ['출혈 확률 25%', '출혈 확률 45%', '출혈 확률 75%'],
  },
  {
    id: 'desert', name: '사막 · 모래바람', icon: '🏜️', color: '#e0a03a', kind: 'sector', key: 'desert', thresholds: [2, 4, 6],
    desc: '사막 유닛의 공격이 확률적으로 중독(점점 강해지는 피해)을 일으킵니다.',
    levels: ['중독 확률 25%', '중독 확률 45%', '중독 확률 75%'],
  },
  {
    id: 'forest', name: '깊은 숲 · 오크 투지', icon: '🪓', color: '#7a9a4a', kind: 'sector', key: 'forest', thresholds: [2, 4, 6],
    desc: '깊은 숲 유닛이 입힌 피해의 일부만큼 체력을 회복합니다.',
    levels: ['피해 흡혈 15%', '피해 흡혈 28%', '피해 흡혈 45%'],
  },
  {
    id: 'cave', name: '동굴 · 메아리', icon: '🔮', color: '#8a7ae0', kind: 'sector', key: 'cave', thresholds: [2, 4, 6],
    desc: '동굴 유닛의 공격이 확률적으로 메아리쳐 한 번 더 적중합니다(70% 위력).',
    levels: ['메아리 25%', '메아리 40%', '메아리 60%'],
  },
  {
    id: 'swamp', name: '늪 · 잠김', icon: '🐊', color: '#3aa0a0', kind: 'sector', key: 'swamp', thresholds: [2, 4, 6],
    desc: '늪 유닛의 공격이 대상의 공격속도를 늦춥니다.',
    levels: ['둔화 12%', '둔화 22%', '둔화 35%'],
  },
];

export const TRAIT_MAP = Object.fromEntries(TRAITS.map((t) => [t.id, t]));

/** 수치 테이블 (레벨 1~3, 0=미발동) */
export const TRAIT_VALUES = {
  S: { ad: [0, 0.15, 0.3, 0.55], crit: [0, 0.1, 0.2, 0.35] },
  H: { hp: [0, 200, 450, 800], regen: [0, 0.01, 0.02, 0.035] },
  D: { ap: [0, 0.2, 0.45, 0.8], manaRegen: [0, 2, 4, 7] },
  C: { def: [0, 25, 55, 95] },
  meadow: { chance: [0, 0.25, 0.45, 0.75] },
  desert: { chance: [0, 0.25, 0.45, 0.75] },
  forest: { lifesteal: [0, 0.15, 0.28, 0.45] },
  cave: { chance: [0, 0.25, 0.4, 0.6] },
  swamp: { slow: [0, 0.12, 0.22, 0.35] },
};
