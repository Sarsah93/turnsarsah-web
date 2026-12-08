// 포커 족보 → '연산 보너스' (족보에 참여한 유닛에게만 적용)
import type { HandType } from '../types';

export interface HandBonus {
  name: string;
  short: string;
  desc: string;
  hp: number; // 배율 가산 (0.25 = +25%)
  ad: number;
  as: number;
  startMana: number;
  doubleCast?: boolean;
  invuln?: number; // 전투 시작 무적 초
  color: string;
}

export const HAND_ORDER: HandType[] = [
  'HIGH_CARD', 'ONE_PAIR', 'TWO_PAIR', 'THREE_KIND', 'STRAIGHT', 'FLUSH', 'FULL_HOUSE', 'FOUR_KIND', 'STRAIGHT_FLUSH', 'ROYAL_FLUSH',
];

export const HAND_BONUS: Record<HandType, HandBonus> = {
  HIGH_CARD: { name: '하이 카드', short: 'HIGH', desc: '가장 높은 카드 1장: 공격력 +10%', hp: 0, ad: 0.1, as: 0, startMana: 0, color: '#9aa5b8' },
  ONE_PAIR: { name: '원 페어', short: '1P', desc: '참여 2유닛: 공격속도 +20%', hp: 0, ad: 0, as: 0.2, startMana: 0, color: '#7ad1a8' },
  TWO_PAIR: { name: '투 페어', short: '2P', desc: '참여 4유닛: 공격속도 +20%, 공격력 +10%', hp: 0, ad: 0.1, as: 0.2, startMana: 0, color: '#5ac8e0' },
  THREE_KIND: { name: '트리플', short: '3K', desc: '참여 3유닛: 공격력 +40%, 공격속도 +15%', hp: 0, ad: 0.4, as: 0.15, startMana: 0, color: '#5a9bff' },
  STRAIGHT: { name: '스트레이트', short: 'ST', desc: '참여 5유닛: 시작 마나 +40, 공격속도 +20%', hp: 0, ad: 0, as: 0.2, startMana: 40, color: '#8a7aff' },
  FLUSH: { name: '플러시', short: 'FL', desc: '참여 5유닛: 체력 +25%, 공격력 +25%', hp: 0.25, ad: 0.25, as: 0, startMana: 0, color: '#c157ff' },
  FULL_HOUSE: { name: '풀 하우스', short: 'FH', desc: '참여 5유닛: 체력 +35%, 공격력 +30%', hp: 0.35, ad: 0.3, as: 0.1, startMana: 0, color: '#ff5fa2' },
  FOUR_KIND: { name: '포 카드', short: '4K', desc: '참여 4유닛: 스킬 2회 연속 시전, 체력 +20%', hp: 0.2, ad: 0.1, as: 0, startMana: 20, doubleCast: true, color: '#ff7a3d' },
  STRAIGHT_FLUSH: { name: '스트레이트 플러시', short: 'SF', desc: '참여 5유닛: 모든 능력치 +50%, 시작 마나 +40', hp: 0.5, ad: 0.5, as: 0.3, startMana: 40, color: '#ffb21e' },
  ROYAL_FLUSH: { name: '로열 플러시', short: 'RF', desc: '참여 5유닛: 모든 능력치 +80%, 전투 시작 3초 무적', hp: 0.8, ad: 0.8, as: 0.4, startMana: 50, invuln: 3, color: '#ffe14d' },
};
