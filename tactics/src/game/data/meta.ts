// 증강(제단), 아이템(전리품), 경제/레벨 테이블, 라운드 구성, 섹터 보스
import type { Augment, ItemDef, Sector } from '../types';

// ── 제단 증강: 기존 '제단 스킬'을 오토배틀러용으로 재해석 ──
export const AUGMENTS: Augment[] = [
  { id: 'prepper', name: '생존주의자', icon: '🎒', tier: 1, desc: '모든 아군 유닛의 최대 체력 +150.' },
  { id: 'sharp_cards', name: '날카로운 카드', icon: '🗡️', tier: 1, desc: '모든 아군 유닛의 공격력 +15%.' },
  { id: 'chip_invest', name: '칩 투자', icon: '🪙', tier: 1, desc: '즉시 칩 12개를 얻습니다.' },
  { id: 'utilization', name: '응용', icon: '🧪', tier: 1, desc: '모든 아군의 공격이 20% 확률로 출혈 또는 중독을 겁니다.' },
  { id: 'oneness', name: '물아일체', icon: '🍃', tier: 2, desc: '모든 아군이 12% 확률로 공격을 회피합니다.' },
  { id: 'biorhythm', name: '생체 리듬 가속', icon: '💓', tier: 2, desc: '모든 아군이 초당 최대 체력의 1.5%를 회복합니다.' },
  { id: 'gear', name: '보호구 장착', icon: '🛡️', tier: 2, desc: '모든 아군이 받는 피해 -12%.' },
  { id: 'dyschromatopsia', name: '색각이상', icon: '🌈', tier: 2, desc: '족보 판정 시 ♦=♥, ♠=♣를 같은 문양으로 취급합니다. (플러시가 쉬워집니다)' },
  { id: 'bottom_deal', name: '밑장빼기', icon: '🃏', tier: 2, desc: '와일드 봇(조커) 1개를 즉시 얻고, 이후 상점에 조커가 더 자주 등장합니다.' },
  { id: 'prob_warp', name: '확률왜곡', icon: '🎲', tier: 2, desc: '새로고침 시 25% 확률로 칩을 소모하지 않습니다.' },
  { id: 'phase_shift', name: '위상전이', icon: '🌀', tier: 3, desc: '매 전투에서 처음 쓰러진 아군이 체력 50%로 1회 부활합니다.' },
  { id: 'pattern_jam', name: '패턴 교란', icon: '📈', tier: 3, desc: '완성된 족보의 연산 보너스가 한 단계 높은 족보로 적용됩니다.' },
  { id: 'overload', name: '과부하', icon: '⚡', tier: 3, desc: '같은 족보로 연속 전투하면 피해 +10%씩 누적 (최대 +30%).' },
  { id: 'unstable_sync', name: '불안정 동조', icon: '💥', tier: 3, desc: '체력 50% 이하인 적에게 주는 피해 +20%.' },
];
export const AUG_MAP = Object.fromEntries(AUGMENTS.map((a) => [a.id, a]));

// ── 전리품(아이템) 부품 ──
export const ITEMS: ItemDef[] = [
  { id: 'dagger', name: '고블린 단검', icon: '🗡️', desc: '공격력 +15%', stats: { ad: 0.15 } },
  { id: 'staff', name: '주술 지팡이', icon: '🪄', desc: '스킬 위력 +20%', stats: { ap: 0.2 } },
  { id: 'vest', name: '가죽 조끼', icon: '🦺', desc: '방어력 +25', stats: { armor: 25 } },
  { id: 'cloak', name: '노드 망토', icon: '🧣', desc: '마법 저항 +25', stats: { mr: 25 } },
  { id: 'belt', name: '튼튼 허리띠', icon: '🎗️', desc: '체력 +180', stats: { hp: 180 } },
  { id: 'feather', name: '바람 깃털', icon: '🪶', desc: '공격속도 +15%', stats: { as: 0.15 } },
  { id: 'tear', name: '노드 물방울', icon: '💧', desc: '시작 마나 +15', stats: { mana: 15 } },
  { id: 'coin', name: '행운 동전', icon: '🪙', desc: '치명타 확률 +15%', stats: { crit: 0.15 } },
];
export const ITEM_MAP = Object.fromEntries(ITEMS.map((i) => [i.id, i]));

// ── 경제 ──
export const MAX_LEVEL = 9;
/** 다음 레벨까지 필요한 경험치 (index = 현재 레벨) */
export const XP_TO_NEXT = [0, 2, 2, 6, 10, 20, 36, 56, 80, 0];
/** 레벨별 상점 등장 확률 [1~5코스트] */
export const SHOP_ODDS: number[][] = [
  [], [1, 0, 0, 0, 0], [1, 0, 0, 0, 0], [0.75, 0.25, 0, 0, 0], [0.55, 0.3, 0.15, 0, 0], [0.45, 0.33, 0.2, 0.02, 0],
  [0.3, 0.4, 0.25, 0.05, 0], [0.19, 0.3, 0.35, 0.15, 0.01], [0.18, 0.25, 0.32, 0.22, 0.03], [0.15, 0.2, 0.25, 0.3, 0.1],
];
/** 코스트별 공용 풀 수량 */
export const POOL_SIZE = [0, 18, 15, 13, 10, 9];
export const REROLL_COST = 2;
export const XP_COST = 4;
export const BENCH_SIZE = 9;
export const BOARD_COLS = 7;
export const BOARD_ROWS = 4;

// ── 라운드 구성 ──
export type RoundKind = 'draft' | 'creep' | 'pvp' | 'boss';
export interface RoundInfo {
  stage: number;
  round: number;
  kind: RoundKind;
  augment?: boolean;
}

export function roundInfo(stage: number, round: number): RoundInfo {
  if (stage === 1) return { stage, round, kind: round === 1 ? 'draft' : 'creep' };
  const kind: RoundKind = round === 4 ? 'draft' : round === 7 ? 'boss' : 'pvp';
  const augment = (stage === 2 && round === 1) || (stage === 3 && round === 2) || (stage === 4 && round === 2);
  return { stage, round, kind, augment };
}
export const roundsInStage = (stage: number) => (stage === 1 ? 4 : 7);
export const nextRound = (stage: number, round: number) =>
  round >= roundsInStage(stage) ? { stage: stage + 1, round: 1 } : { stage, round: round + 1 };

/** 패배 시 플레이어 피해: 스테이지 기본 + 생존 적 유닛 수 */
export const STAGE_DAMAGE = [0, 0, 2, 5, 8, 10, 12, 17, 150];

// ── 섹터 보스 (x-7 라운드) — 기존 챕터 보스 규칙을 계승 ──
export interface BossDef {
  stage: number;
  unitId: string;
  sector: Sector;
  title: string;
  rule: 'BAN_SUIT' | 'BLIND_HAND' | 'BERSERK' | 'ECHO' | 'MUD';
  ruleText: string;
  minions: string[];
}
export const BOSSES: BossDef[] = [
  { stage: 2, unitId: 'goblin_lord', sector: 'meadow', title: '초원의 왕', rule: 'BAN_SUIT', ruleText: '♥ 금지: 하트 유닛은 족보 판정에서 제외됩니다.', minions: ['goblin', 'goblin_archer', 'hobgoblin', 'goblin'] },
  { stage: 3, unitId: 'sphinx', sector: 'desert', title: '모래의 수수께끼', rule: 'BLIND_HAND', ruleText: '암막: 이번 전투는 족보 보너스가 절반만 적용됩니다.', minions: ['mummy', 'sand_snake', 'scorpion', 'vulture', 'sand_golem'] },
  { stage: 4, unitId: 'orc_lord', sector: 'forest', title: '숲의 폭군', rule: 'BERSERK', ruleText: '버서커: 보스 체력이 50% 이하가 되면 공격속도 2배.', minions: ['orc_savage', 'orc_warrior', 'orc_shaman', 'half_orc', 'orc_assassin'] },
  { stage: 5, unitId: 'hydra', sector: 'cave', title: '동굴의 메아리', rule: 'ECHO', ruleText: '메아리: 모든 적 공격이 40% 확률로 한 번 더 적중합니다.', minions: ['crystal_golem', 'wraith', 'basilisk', 'spider', 'cave_bear', 'bat'] },
  { stage: 6, unitId: 'lizard_king', sector: 'swamp', title: '늪의 군주', rule: 'MUD', ruleText: '진흙: 아군 2명이 전투 시작 3초간 움직이지 못합니다.', minions: ['kroxigor', 'slann', 'saurus', 'crocodile', 'lizardman', 'skink'] },
];

export const SECTOR_INFO: Record<Sector, { name: string; color: string; ground: string; sky: string; accent: string }> = {
  meadow: { name: '초원', color: '#7ccf5a', ground: '#a8e07a', sky: '#bfe8ff', accent: '#ffe08a' },
  desert: { name: '사막', color: '#f0c070', ground: '#f6d89a', sky: '#ffe2c4', accent: '#ff9f5a' },
  forest: { name: '깊은 숲', color: '#5aa060', ground: '#8cc47a', sky: '#cdeccf', accent: '#d9f08a' },
  cave: { name: '동굴', color: '#8a7ae0', ground: '#b6a8e8', sky: '#d8d0ff', accent: '#9fe8ff' },
  swamp: { name: '늪', color: '#3aa0a0', ground: '#88c8b0', sky: '#c8f0e8', accent: '#d0f070' },
};

export const BOT_PROFILES = [
  { name: '모래시계 미미', avatar: '🦊', color: '#ff8a3d' },
  { name: '노드술사 루', avatar: '🐰', color: '#e2475f' },
  { name: '칩 수집가', avatar: '🐻', color: '#b5835a' },
  { name: '버그헌터 K', avatar: '🐸', color: '#3fbf7f' },
  { name: '로열 플러셔', avatar: '🦄', color: '#c157ff' },
  { name: '스왑 장인', avatar: '🐧', color: '#3a9bff' },
  { name: '조커 러버', avatar: '🐱', color: '#ffb21e' },
];
