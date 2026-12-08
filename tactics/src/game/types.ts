// 턴살사 택틱스 — 공용 타입 정의

export type Suit = 'S' | 'H' | 'D' | 'C';
export type Rank = 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14; // 11=J 12=Q 13=K 14=A
export type Sector = 'meadow' | 'desert' | 'forest' | 'cave' | 'swamp';
export type Cost = 1 | 2 | 3 | 4 | 5;
export type Star = 1 | 2 | 3;

/** 귀여운 로우폴리 캐릭터를 코드로 조립하기 위한 모델 스펙 */
export interface ModelSpec {
  body: 'bean' | 'blob' | 'quad' | 'serpent' | 'bird' | 'golem' | 'bot' | 'spider';
  skin: string;
  accent: string;
  belly?: string;
  ears?: 'pointy' | 'round' | 'fin' | 'long';
  horns?: 'small' | 'big' | 'crown';
  tusks?: boolean;
  tail?: 'short' | 'long' | 'stinger' | 'flame';
  wings?: 'bat' | 'feather' | 'dragon';
  shell?: boolean;
  crystals?: string;
  bandage?: boolean;
  hood?: string;
  hat?: 'crown' | 'feather' | 'helmet' | 'pharaoh' | 'mask';
  weapon?: 'sword' | 'staff' | 'bow' | 'axe' | 'spear' | 'dagger' | 'club' | 'shield';
  eyes?: 'dot' | 'big' | 'sleepy' | 'glow' | 'angry';
  heads?: number;
  mount?: string; // 탈것(늑대 등) 색
  scale?: number;
}

export type AbilityKind =
  | 'strike' // 단일 강타
  | 'cleave' // 대상 주변 범위
  | 'bolt' // 원거리 투사체 + 상태이상
  | 'heal' // 가장 약한 아군 회복
  | 'shield' // 자신 보호막
  | 'stun' // 기절
  | 'dot' // 지속 피해 부여
  | 'rally' // 아군 공속 버프
  | 'gold' // 칩 획득 + 공격
  | 'leap'; // 가장 먼 적에게 도약

export type StatusKind = 'bleed' | 'poison' | 'burn' | 'stun' | 'slow' | 'regen' | 'rally' | 'petrify';

export interface Ability {
  name: string;
  desc: string;
  kind: AbilityKind;
  power: number; // ★1 기준 기본 위력
  status?: StatusKind;
  duration?: number;
  radius?: number;
}

export interface UnitDef {
  id: string;
  name: string;
  sector: Sector | 'joker';
  suit: Suit | 'W'; // W = 와일드(조커)
  rank: Rank | 0; // 0 = 조커
  cost: Cost;
  hp: number;
  ad: number;
  as: number; // 초당 공격 횟수
  range: number; // 헥스 칸 수
  armor: number;
  mr: number;
  mana: number; // 최대 마나
  startMana: number;
  ability: Ability;
  model: ModelSpec;
  role: 'tank' | 'fighter' | 'ranged' | 'caster' | 'assassin';
}

export interface ItemDef {
  id: string;
  name: string;
  icon: string;
  desc: string;
  stats: Partial<{ ad: number; ap: number; hp: number; armor: number; mr: number; as: number; mana: number; crit: number }>;
}

/** 플레이어/봇이 보유한 유닛 인스턴스 */
export interface UnitInst {
  uid: string;
  defId: string;
  star: Star;
  items: string[];
}

/** 보드 좌표 (odd-r 오프셋 헥스). 플레이어 진영 기준 row 0~3 (0이 최전열) */
export interface Hex {
  c: number;
  r: number;
}

export interface Placed {
  unit: UnitInst;
  hex: Hex;
}

export type HandType =
  | 'HIGH_CARD'
  | 'ONE_PAIR'
  | 'TWO_PAIR'
  | 'THREE_KIND'
  | 'STRAIGHT'
  | 'FLUSH'
  | 'FULL_HOUSE'
  | 'FOUR_KIND'
  | 'STRAIGHT_FLUSH'
  | 'ROYAL_FLUSH';

export interface HandResult {
  type: HandType;
  /** 족보에 참여한 유닛 uid 목록 */
  scoring: string[];
  /** 표시용 카드 (rank, suit) — 조커가 대체한 값 포함 */
  cards: { rank: Rank; suit: Suit; uid: string; wild: boolean }[];
}

export interface Augment {
  id: string;
  name: string;
  desc: string;
  tier: 1 | 2 | 3;
  icon: string;
}
