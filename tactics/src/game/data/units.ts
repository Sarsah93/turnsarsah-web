// 유닛(노드 펫) 로스터 — 5개 섹터 × 8종 + 와일드 봇(조커)
// 모든 유닛은 트럼프 카드처럼 [문양(Suit) + 숫자(Rank)]를 가진다.
//  - 숫자 → 비용 등급: 2~4=1칩, 5~7=2칩, 8~10=3칩, J~Q=4칩, K~A=5칩
//  - 문양 → 직업 시너지, 섹터 → 출신 시너지
//  - 필드 위 유닛들의 카드로 포커 족보가 완성되면 '연산 보너스' 발동

import type { Ability, Cost, ModelSpec, Rank, Sector, Suit, UnitDef } from '../types';

const COST_BY_RANK = (r: number): Cost => (r <= 4 ? 1 : r <= 7 ? 2 : r <= 10 ? 3 : r <= 12 ? 4 : 5);
const COST_MULT = [1, 1, 1.15, 1.32, 1.55, 1.8];

type Role = UnitDef['role'];
const ROLE_BASE: Record<Role, Omit<UnitDef, 'id' | 'name' | 'sector' | 'suit' | 'rank' | 'cost' | 'ability' | 'model' | 'role'>> = {
  tank: { hp: 720, ad: 48, as: 0.6, range: 1, armor: 40, mr: 40, mana: 90, startMana: 30 },
  fighter: { hp: 620, ad: 58, as: 0.7, range: 1, armor: 30, mr: 25, mana: 70, startMana: 20 },
  assassin: { hp: 520, ad: 66, as: 0.8, range: 1, armor: 20, mr: 20, mana: 60, startMana: 10 },
  ranged: { hp: 470, ad: 56, as: 0.75, range: 4, armor: 15, mr: 15, mana: 60, startMana: 0 },
  caster: { hp: 470, ad: 40, as: 0.65, range: 4, armor: 15, mr: 20, mana: 50, startMana: 20 },
};

function u(
  id: string,
  name: string,
  sector: Sector,
  suit: Suit,
  rank: Rank,
  role: Role,
  ability: Ability,
  model: ModelSpec,
): UnitDef {
  const cost = COST_BY_RANK(rank);
  const b = ROLE_BASE[role];
  const m = COST_MULT[cost];
  return {
    id,
    name,
    sector,
    suit,
    rank,
    cost,
    role,
    ...b,
    hp: Math.round(b.hp * m),
    ad: Math.round(b.ad * m),
    ability,
    model: { scale: 0.92 + cost * 0.06, ...model },
  };
}

// ─────────────────────────── 초원 · 고블린 ───────────────────────────
const MEADOW: UnitDef[] = [
  u('goblin', '꼬마 고블린', 'meadow', 'S', 2, 'fighter',
    { name: '장난감 칼 휘두르기', desc: '대상에게 공격력의 180% 피해를 주고 출혈을 부여합니다.', kind: 'strike', power: 1.8, status: 'bleed', duration: 3 },
    { body: 'bean', skin: '#8fd16a', accent: '#b5835a', ears: 'pointy', weapon: 'sword', eyes: 'big' }),
  u('goblin_archer', '고블린 척후병', 'meadow', 'D', 3, 'ranged',
    { name: '세 갈래 솔방울', desc: '가장 가까운 적 3명에게 솔방울을 던져 120 마법 피해.', kind: 'bolt', power: 120, radius: 3 },
    { body: 'bean', skin: '#9bd87a', accent: '#5d8a4a', ears: 'pointy', hood: '#5d8a4a', weapon: 'bow', eyes: 'dot' }),
  u('wolf_rider', '늑대 기수', 'meadow', 'C', 6, 'fighter',
    { name: '돌진', desc: '가장 먼 적에게 뛰어들어 200 피해를 주고 1.2초 기절.', kind: 'leap', power: 200, status: 'stun', duration: 1.2 },
    { body: 'bean', skin: '#8fd16a', accent: '#c9a27a', ears: 'pointy', mount: '#b9b4c9', weapon: 'spear', eyes: 'angry' }),
  u('hobgoblin', '홉고블린', 'meadow', 'H', 5, 'tank',
    { name: '냄비 방패', desc: '4초 동안 350의 보호막을 얻습니다.', kind: 'shield', power: 350, duration: 4 },
    { body: 'bean', skin: '#e89b5c', accent: '#9aa3b5', ears: 'pointy', hat: 'helmet', weapon: 'shield', eyes: 'angry' }),
  u('goblin_shaman', '고블린 주술사', 'meadow', 'D', 9, 'caster',
    { name: '버섯 저주', desc: '대상과 주변에 중독을 걸고 260 마법 피해.', kind: 'dot', power: 260, status: 'poison', duration: 4, radius: 1 },
    { body: 'bean', skin: '#a6dd88', accent: '#b07cd8', ears: 'long', hood: '#7f5aa8', weapon: 'staff', eyes: 'sleepy' }),
  u('golden_goblin', '황금 고블린', 'meadow', 'C', 8, 'tank',
    { name: '반짝 동전', desc: '동전을 던져 220 피해, 50% 확률로 칩 1개 획득.', kind: 'gold', power: 220 },
    { body: 'bean', skin: '#ffd35c', accent: '#ffb627', ears: 'pointy', hat: 'crown', eyes: 'big' }),
  u('troll', '말랑 트롤', 'meadow', 'H', 12, 'tank',
    { name: '낮잠 재생', desc: '최대 체력의 30%를 회복하고 4초간 재생.', kind: 'heal', power: 0.3, status: 'regen', duration: 4 },
    { body: 'golem', skin: '#9fb8a0', accent: '#7d6a55', ears: 'round', tusks: true, weapon: 'club', eyes: 'sleepy' }),
  u('goblin_lord', '고블린 로드', 'meadow', 'S', 14, 'fighter',
    { name: '왕의 회전베기', desc: '주변 적 모두에게 공격력의 300% 피해와 출혈.', kind: 'cleave', power: 3, status: 'bleed', duration: 4, radius: 1 },
    { body: 'bean', skin: '#8fd16a', accent: '#d94f5c', ears: 'pointy', hat: 'crown', weapon: 'sword', eyes: 'angry' }),
];

// ─────────────────────────── 사막 ───────────────────────────
const DESERT: UnitDef[] = [
  u('mummy', '꼬마 미라', 'desert', 'H', 3, 'tank',
    { name: '붕대 감기', desc: '최대 체력의 25%만큼 자신을 회복합니다.', kind: 'heal', power: 0.25 },
    { body: 'bean', skin: '#f2e6c9', accent: '#d8c49a', bandage: true, eyes: 'glow' }),
  u('sand_snake', '모래뱀', 'desert', 'S', 4, 'assassin',
    { name: '깨물기', desc: '공격력의 220% 피해와 중독.', kind: 'strike', power: 2.2, status: 'poison', duration: 3 },
    { body: 'serpent', skin: '#e8c46a', accent: '#c48a3a', eyes: 'big' }),
  u('vulture', '아기 독수리', 'desert', 'D', 5, 'ranged',
    { name: '깃털 폭풍', desc: '대상 주변에 깃털을 흩뿌려 180 마법 피해.', kind: 'bolt', power: 180, radius: 1 },
    { body: 'bird', skin: '#c9a27a', accent: '#f4e3c6', wings: 'feather', eyes: 'big' }),
  u('scorpion', '모래 전갈', 'desert', 'C', 7, 'fighter',
    { name: '꼬리 찌르기', desc: '250 피해와 1.5초 기절.', kind: 'stun', power: 250, duration: 1.5 },
    { body: 'spider', skin: '#e0a458', accent: '#a8652e', tail: 'stinger', eyes: 'dot' }),
  u('needle_lizard', '가시 도마뱀', 'desert', 'S', 10, 'assassin',
    { name: '가시 구르기', desc: '가장 먼 적에게 굴러가 공격력의 300% 피해.', kind: 'leap', power: 3 },
    { body: 'quad', skin: '#d9b48f', accent: '#a87b55', tail: 'long', crystals: '#c98f5a', eyes: 'angry' }),
  u('sand_golem', '모래 골렘', 'desert', 'C', 9, 'tank',
    { name: '모래성', desc: '5초 동안 500의 보호막.', kind: 'shield', power: 500, duration: 5 },
    { body: 'golem', skin: '#e6c88f', accent: '#c4a36a', eyes: 'glow' }),
  u('sphinx', '스핑크스', 'desert', 'D', 11, 'caster',
    { name: '수수께끼', desc: '대상에게 520 마법 피해와 2초 기절.', kind: 'stun', power: 520, duration: 2 },
    { body: 'quad', skin: '#f0cf7a', accent: '#4a7fd1', hat: 'pharaoh', eyes: 'glow' }),
  u('sand_dragon', '모래 드래곤', 'desert', 'H', 13, 'caster',
    { name: '모래 브레스', desc: '대상 주변 2칸에 420 마법 피해와 화상.', kind: 'cleave', power: 420, status: 'burn', duration: 3, radius: 2 },
    { body: 'quad', skin: '#f0b66a', accent: '#e07a3a', wings: 'dragon', horns: 'big', tail: 'long', eyes: 'big' }),
];

// ─────────────────────────── 깊은 숲 · 오크 ───────────────────────────
const FOREST: UnitDef[] = [
  u('orc_kid', '아기 오크', 'forest', 'C', 2, 'fighter',
    { name: '박치기', desc: '200 피해와 1초 기절.', kind: 'stun', power: 200, duration: 1 },
    { body: 'bean', skin: '#7cb87a', accent: '#8a6a4a', ears: 'round', tusks: true, eyes: 'big' }),
  u('half_orc', '하프 오크', 'forest', 'H', 4, 'tank',
    { name: '버티기', desc: '4초 동안 320 보호막.', kind: 'shield', power: 320, duration: 4 },
    { body: 'bean', skin: '#b5c98a', accent: '#6b8bb5', ears: 'round', tusks: true, weapon: 'shield', eyes: 'dot' }),
  u('orc_savage', '오크 야만전사', 'forest', 'S', 6, 'fighter',
    { name: '분노의 도끼', desc: '공격력의 250% 피해와 출혈.', kind: 'strike', power: 2.5, status: 'bleed', duration: 3 },
    { body: 'bean', skin: '#6faa6a', accent: '#c45a4a', ears: 'round', tusks: true, weapon: 'axe', eyes: 'angry' }),
  u('orc_shaman', '오크 북잡이', 'forest', 'D', 7, 'caster',
    { name: '전투의 북', desc: '주변 아군 공격속도 +35% (4초).', kind: 'rally', power: 0.35, duration: 4, radius: 2 },
    { body: 'bean', skin: '#86b87e', accent: '#e0a040', ears: 'round', tusks: true, hat: 'feather', weapon: 'staff', eyes: 'sleepy' }),
  u('orc_warrior', '오크 전사', 'forest', 'C', 10, 'fighter',
    { name: '대지 내려찍기', desc: '주변 적에게 공격력의 200% 피해.', kind: 'cleave', power: 2, radius: 1 },
    { body: 'bean', skin: '#6a9e66', accent: '#9aa3b5', ears: 'round', tusks: true, hat: 'helmet', weapon: 'sword', eyes: 'angry' }),
  u('orc_assassin', '하이오크 그림자', 'forest', 'S', 8, 'assassin',
    { name: '그림자 도약', desc: '가장 먼 적에게 도약해 공격력의 280% 피해.', kind: 'leap', power: 2.8 },
    { body: 'bean', skin: '#c46a6a', accent: '#5a3d7a', ears: 'round', tusks: true, hood: '#3d2d55', weapon: 'dagger', eyes: 'glow' }),
  u('orc_chieftain', '오크 족장', 'forest', 'H', 11, 'tank',
    { name: '족장의 함성', desc: '6초 동안 700 보호막.', kind: 'shield', power: 700, duration: 6 },
    { body: 'golem', skin: '#78a870', accent: '#d9a441', ears: 'round', tusks: true, horns: 'small', weapon: 'axe', eyes: 'angry' }),
  u('orc_lord', '하이오크 로드', 'forest', 'D', 13, 'fighter',
    { name: '불꽃 얼음 연격', desc: '주변 2칸 적에게 공격력의 320% 피해와 화상.', kind: 'cleave', power: 3.2, status: 'burn', duration: 3, radius: 2 },
    { body: 'golem', skin: '#d0705a', accent: '#5ab0e0', ears: 'round', tusks: true, horns: 'crown', weapon: 'sword', eyes: 'glow' }),
];

// ─────────────────────────── 동굴 ───────────────────────────
const CAVE: UnitDef[] = [
  u('slime', '말랑 슬라임', 'cave', 'H', 2, 'tank',
    { name: '말랑 튕기기', desc: '최대 체력의 20%를 회복합니다.', kind: 'heal', power: 0.2 },
    { body: 'blob', skin: '#7cc8ff', accent: '#bfe6ff', eyes: 'big' }),
  u('bat', '꼬마 박쥐', 'cave', 'S', 3, 'assassin',
    { name: '쪼옥', desc: '공격력의 200% 피해, 피해의 50% 회복.', kind: 'strike', power: 2 },
    { body: 'bird', skin: '#7a6a9e', accent: '#f29bb2', wings: 'bat', ears: 'pointy', eyes: 'big' }),
  u('spider', '독거미', 'cave', 'C', 5, 'fighter',
    { name: '거미줄', desc: '대상에게 중독과 1.2초 기절.', kind: 'stun', power: 160, status: 'poison', duration: 1.2 },
    { body: 'spider', skin: '#5a5470', accent: '#a8f070', eyes: 'big' }),
  u('wraith', '꼬마 유령', 'cave', 'D', 6, 'caster',
    { name: '오싹 메아리', desc: '대상에게 300 마법 피해, 주변으로 메아리.', kind: 'bolt', power: 300, radius: 1 },
    { body: 'blob', skin: '#d8e6f5', accent: '#8fb8e0', hood: '#a9b8d8', eyes: 'glow' }),
  u('cave_bear', '동굴곰', 'cave', 'H', 9, 'tank',
    { name: '곰 포옹', desc: '200 피해와 2초 기절.', kind: 'stun', power: 200, duration: 2 },
    { body: 'golem', skin: '#9a7458', accent: '#e8d2b8', ears: 'round', eyes: 'dot' }),
  u('crystal_golem', '크리스탈 골렘', 'cave', 'C', 10, 'tank',
    { name: '수정 갑옷', desc: '5초 동안 600 보호막.', kind: 'shield', power: 600, duration: 5 },
    { body: 'golem', skin: '#8a8fb5', accent: '#c4a8ff', crystals: '#c4a8ff', eyes: 'glow' }),
  u('basilisk', '바실리스크', 'cave', 'S', 12, 'fighter',
    { name: '석화의 눈', desc: '주변 적을 2초 석화시키고 300 피해.', kind: 'stun', power: 300, status: 'petrify', duration: 2, radius: 1 },
    { body: 'quad', skin: '#6fa8a0', accent: '#c4a8ff', crystals: '#a0e0ff', tail: 'long', eyes: 'glow' }),
  u('hydra', '아기 히드라', 'cave', 'D', 14, 'caster',
    { name: '세 머리 브레스', desc: '적 3명에게 480 마법 피해와 중독.', kind: 'bolt', power: 480, status: 'poison', duration: 4, radius: 3 },
    { body: 'serpent', skin: '#6aa87a', accent: '#c8e88a', heads: 3, eyes: 'big' }),
];

// ─────────────────────────── 늪 · 리자드 ───────────────────────────
const SWAMP: UnitDef[] = [
  u('skink', '리자드 스킨크', 'swamp', 'D', 2, 'ranged',
    { name: '투창', desc: '대상에게 160 마법 피해와 둔화.', kind: 'bolt', power: 160, status: 'slow', duration: 3 },
    { body: 'bean', skin: '#f0a05a', accent: '#3aa0a0', ears: 'fin', tail: 'short', weapon: 'spear', eyes: 'big' }),
  u('turtle', '늑대거북', 'swamp', 'C', 4, 'tank',
    { name: '등껍질 숨기', desc: '4초 동안 380 보호막.', kind: 'shield', power: 380, duration: 4 },
    { body: 'quad', skin: '#7aa86a', accent: '#8a6a4a', shell: true, eyes: 'sleepy' }),
  u('lizardman', '리자드맨', 'swamp', 'S', 5, 'fighter',
    { name: '창 찌르기', desc: '공격력의 220% 피해와 둔화.', kind: 'strike', power: 2.2, status: 'slow', duration: 3 },
    { body: 'bean', skin: '#5ab07a', accent: '#e0c060', ears: 'fin', tail: 'short', weapon: 'spear', eyes: 'dot' }),
  u('crocodile', '아기 악어', 'swamp', 'H', 7, 'tank',
    { name: '앙 물기', desc: '180 피해 후 최대 체력의 15% 회복.', kind: 'heal', power: 0.15 },
    { body: 'quad', skin: '#6a9a5a', accent: '#f4e3a6', tail: 'long', eyes: 'big' }),
  u('slann', '리자드 슬란', 'swamp', 'D', 8, 'caster',
    { name: '명상 파동', desc: '대상 주변 2칸에 340 마법 피해.', kind: 'cleave', power: 340, radius: 2 },
    { body: 'blob', skin: '#f0b04a', accent: '#a070e0', hat: 'crown', eyes: 'sleepy' }),
  u('saurus', '리자드 사우루스', 'swamp', 'H', 10, 'fighter',
    { name: '꼬리 휩쓸기', desc: '주변 적에게 공격력의 220% 피해.', kind: 'cleave', power: 2.2, radius: 1 },
    { body: 'bean', skin: '#4a90b0', accent: '#e0c060', ears: 'fin', tail: 'long', weapon: 'club', eyes: 'angry' }),
  u('kroxigor', '크록시고르', 'swamp', 'C', 11, 'tank',
    { name: '늪 내려찍기', desc: '주변 적 1.5초 기절, 250 피해.', kind: 'stun', power: 250, duration: 1.5, radius: 1 },
    { body: 'golem', skin: '#4a8a6a', accent: '#c48a4a', ears: 'fin', tail: 'short', weapon: 'club', eyes: 'dot' }),
  u('lizard_king', '리자드 킹', 'swamp', 'S', 13, 'fighter',
    { name: '왕의 일격', desc: '공격력의 450% 피해, 대상 처치 시 마나 50% 회복.', kind: 'strike', power: 4.5 },
    { body: 'bean', skin: '#3a8a8a', accent: '#ffd35c', ears: 'fin', tail: 'long', hat: 'crown', weapon: 'sword', eyes: 'glow' }),
];

/** 조커: 족보 판정 시 어떤 카드로든 취급되는 와일드카드 */
export const WILD_BOT: UnitDef = {
  id: 'wild_bot',
  name: '와일드 봇',
  sector: 'joker',
  suit: 'W',
  rank: 0,
  cost: 3,
  role: 'caster',
  hp: 560,
  ad: 40,
  as: 0.7,
  range: 3,
  armor: 25,
  mr: 25,
  mana: 60,
  startMana: 30,
  ability: { name: '연산 지원', desc: '가장 약한 아군을 최대 체력의 25% 회복시킵니다. 족보 판정 시 어떤 카드로든 취급됩니다.', kind: 'heal', power: 0.25 },
  model: { body: 'bot', skin: '#f4f1ff', accent: '#ff5fa2', eyes: 'glow', scale: 1 },
};

export const UNITS: UnitDef[] = [...MEADOW, ...DESERT, ...FOREST, ...CAVE, ...SWAMP];
export const ALL_UNITS: UnitDef[] = [...UNITS, WILD_BOT];
export const UNIT_MAP: Record<string, UnitDef> = Object.fromEntries(ALL_UNITS.map((d) => [d.id, d]));

export const RANK_LABEL: Record<number, string> = { 0: '★', 11: 'J', 12: 'Q', 13: 'K', 14: 'A' };
export const rankLabel = (r: number) => RANK_LABEL[r] ?? String(r);
export const SUIT_GLYPH: Record<string, string> = { S: '♠', H: '♥', D: '♦', C: '♣', W: '✦' };
export const SUIT_COLOR: Record<string, string> = { S: '#3b4a6b', H: '#e2475f', D: '#ff8a3d', C: '#2f9e6e', W: '#a35cff' };
export const COST_COLOR: Record<number, string> = { 1: '#9aa5b8', 2: '#3fbf7f', 3: '#3a9bff', 4: '#c157ff', 5: '#ffb21e' };

/** 별 등급에 따른 능력치 배율 */
export const STAR_MULT: Record<number, number> = { 1: 1, 2: 1.8, 3: 3.2 };
