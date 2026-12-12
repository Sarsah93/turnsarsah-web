# 스토리 모드: 챕터·스테이지 데이터 + 진행 저장 (user://gapday.cfg 의 [story] 구역)
# 챕터마다 4스테이지: 퍼즐 → 퍼즐(이벤트) → 짧은 런(5판) → 보스전. 마지막 장은 한 판짜리 최종전.
# 적 진영 표기: "유닛id*별@열,행"  (행 0 = 맨 앞줄)
# 목표(별 2·3번째): trait{id,lv} / hand{min} / survive{n} / fast{secs} / suit{suit,n} / use{unit} / lives{lost}
class_name Story
extends RefCounted

const CFG_PATH := "user://gapday.cfg"

## 처음부터 스토리에서 쓸 수 있는 슈틀링 (초원의 하트 아닌 친구들)
const START_UNLOCKED := ["goblin", "goblin_archer", "wolf_rider", "golden_goblin", "goblin_shaman"]

## 원정 적이 받는 족보 공유·진영 스탯 비율(밸런스 개편 전 난이도 유지): 보스전·최종전 0, 나머지 절반
static func npc_share(spec: Dictionary) -> float:
	return 0.0 if spec.get("kind", "") in ["boss", "final"] else 0.5

const KIND_ICON := {"puzzle": "puzzle", "event": "puzzle", "run": "tent", "boss": "crown", "final": "card"} # GameIcon 이름

## 0장 훈련장: 첫 실행 때 "처음이에요"를 고르면 여기로. 깨지 않아도 1장은 열려 있다.
## 스테이지마다 와일디 말풍선 안내(Tutorial 의 c0s1~c0s3 단계)가 붙는다.
const TRAINING := {"n": 0, "sector": "meadow", "boss": "wild_bot", "stages": [
	{"id": "c0s1", "kind": "puzzle", "level": 3,
		"squad": ["hobgoblin", "goblin", "goblin_archer"],
		"rounds": [{"enemy": ["goblin*1@3,0", "goblin_archer*1@3,3"], "power": 0.55}],
		"goals": [{"type": "survive", "n": 2}, {"type": "fast", "secs": 25}],
		"talk_pre": "c0s1_pre", "talk_post": "c0s1_post"},
	{"id": "c0s2", "kind": "event", "level": 4,
		"squad": ["goblin", "goblin", "goblin_archer", "goblin_shaman", "hobgoblin"],
		"rounds": [{"enemy": ["hobgoblin*1@3,0", "goblin*1@2,0", "goblin_archer*1@4,3", "goblin_archer*1@2,3"], "power": 0.6}],
		"goals": [{"type": "hand", "min": "ONE_PAIR"}, {"type": "trait", "id": "D", "lv": 1}],
		"talk_pre": "c0s2_pre", "talk_post": "c0s2_post"},
	{"id": "c0s3", "kind": "run", "label": "train_run", "level": 3, "gold": 8, "lives": 3,
		"squad": ["goblin", "goblin_archer"], "reward_skin": "pet_cadet",
		"rounds": [
			{"enemy": ["goblin*1@3,0", "goblin_archer*1@3,3"], "power": 0.6},
			{"enemy": ["goblin*1@2,0", "wolf_rider*1@4,0", "goblin_archer*1@3,3"], "power": 0.6},
			{"enemy": ["hobgoblin*1@3,0", "goblin*1@2,0", "goblin_archer*1@4,3", "goblin_shaman*1@2,3"], "power": 0.6},
		],
		"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
		"talk_pre": "c0s3_pre", "talk_post": "c0s3_post"},
]}

const CHAPTERS := [
	{"n": 1, "sector": "meadow", "boss": "goblin_lord", "stages": [
		{"id": "c1s1", "kind": "puzzle", "level": 4,
			"squad": ["goblin", "goblin_archer", "wolf_rider", "golden_goblin", "goblin_shaman"],
			"rounds": [{"enemy": ["goblin*1@2,0", "goblin*1@4,0", "goblin_archer*1@3,3", "goblin*1@3,1"], "power": 0.85}],
			"goals": [{"type": "trait", "id": "D", "lv": 1}, {"type": "survive", "n": 3}],
			"talk_pre": "c1s1_pre", "talk_post": "c1s1_post"},
		{"id": "c1s2", "kind": "event", "level": 4,
			"squad": ["hobgoblin", "troll", "goblin", "goblin_archer", "goblin_shaman", "wolf_rider"],
			"rounds": [{"enemy": ["wolf_rider*1@2,0", "golden_goblin*1@4,0", "goblin*2@3,0", "goblin_archer*1@1,3", "goblin_shaman*1@5,3"], "power": 0.72}],
			"goals": [{"type": "suit", "suit": "H", "n": 2}, {"type": "survive", "n": 3}],
			"unlock": ["hobgoblin", "troll"], "talk_pre": "c1s2_pre", "talk_post": "c1s2_post"},
		{"id": "c1s3", "kind": "run", "level": 3, "gold": 6, "lives": 3,
			"squad": ["goblin", "goblin_archer"],
			"rounds": [
				{"enemy": ["goblin*1@3,0", "goblin_archer*1@3,3"]},
				{"enemy": ["goblin*1@2,0", "wolf_rider*1@4,0", "goblin_archer*1@3,3"]},
				{"enemy": ["hobgoblin*1@3,0", "goblin*1@2,0", "goblin_archer*1@4,3", "goblin_shaman*1@2,3"]},
				{"enemy": ["hobgoblin*2@3,0", "wolf_rider*1@2,0", "golden_goblin*1@4,0", "goblin_archer*1@4,3", "goblin_shaman*1@2,3"]},
				{"enemy": ["troll*1@3,0", "wolf_rider*2@2,0", "goblin*2@4,0", "goblin_shaman*1@2,3", "goblin_archer*2@4,3"]},
			],
			"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
			"talk_pre": "c1s3_pre", "talk_post": "c1s3_post"},
		{"id": "c1s4", "kind": "boss", "level": 5, "gold": 8, "lives": 2,
			"squad": ["hobgoblin", "troll", "goblin", "wolf_rider"],
			"rounds": [
				{"enemy": ["goblin*2@2,0", "goblin*1@4,0", "goblin_archer*1@3,3", "golden_goblin*1@3,0"]},
				{"boss": "goblin_lord", "power": 0.65},
			],
			"goals": [{"type": "suit", "suit": "H", "n": 2}, {"type": "lives", "lost": 0}],
			"unlock": ["goblin_lord"], "talk_pre": "c1s4_pre", "talk_post": "c1s4_post"},
	]},
	{"n": 2, "sector": "desert", "boss": "sphinx", "stages": [
		{"id": "c2s1", "kind": "puzzle", "level": 5,
			"squad": ["goblin", "goblin_archer", "sand_snake", "hobgoblin", "vulture", "wolf_rider", "scorpion", "golden_goblin"],
			"rounds": [{"enemy": ["mummy*2@3,0", "scorpion*1@2,0", "sand_snake*1@4,0", "vulture*1@2,3", "vulture*1@4,3"], "power": 0.87}],
			"goals": [{"type": "hand", "min": "STRAIGHT"}, {"type": "fast", "secs": 20}],
			"unlock": ["mummy", "sand_snake", "vulture", "scorpion", "needle_lizard"], "talk_pre": "c2s1_pre", "talk_post": "c2s1_post"},
		{"id": "c2s2", "kind": "event", "level": 5,
			"squad": ["sand_golem", "mummy", "goblin_shaman", "vulture", "hobgoblin", "goblin_archer", "troll"],
			"rounds": [{"enemy": ["needle_lizard*1@1,0", "needle_lizard*1@5,0", "sand_snake*2@3,0", "scorpion*1@2,1", "scorpion*1@4,1"], "power": 0.95}],
			"goals": [{"type": "trait", "id": "desert", "lv": 1}, {"type": "survive", "n": 3}],
			"unlock": ["sand_golem"], "talk_pre": "c2s2_pre", "talk_post": "c2s2_post"},
		{"id": "c2s3", "kind": "run", "level": 3, "gold": 6, "lives": 3,
			"squad": ["mummy", "sand_snake"],
			"rounds": [
				{"enemy": ["mummy*1@3,0", "vulture*1@3,3"]},
				{"enemy": ["scorpion*1@3,0", "sand_snake*1@2,0", "vulture*1@4,3"]},
				{"enemy": ["sand_golem*1@3,0", "scorpion*1@2,0", "needle_lizard*1@5,0", "vulture*1@3,3"], "power": 0.9},
				{"enemy": ["sand_golem*2@3,0", "mummy*2@2,0", "needle_lizard*1@5,0", "vulture*1@2,3", "sand_snake*1@4,3"], "power": 0.8},
				{"enemy": ["sand_golem*2@3,0", "scorpion*2@2,0", "needle_lizard*2@5,0", "vulture*2@2,3", "mummy*1@4,0", "sand_dragon*1@4,3"], "power": 0.55},
			],
			"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
			"talk_pre": "c2s3_pre", "talk_post": "c2s3_post"},
		{"id": "c2s4", "kind": "boss", "level": 5, "gold": 8, "lives": 2,
			"squad": ["mummy", "sand_golem", "scorpion", "vulture"],
			"rounds": [
				{"enemy": ["mummy*2@3,0", "sand_snake*1@2,0", "vulture*1@4,3", "scorpion*1@4,0"]},
				{"boss": "sphinx", "power": 0.68, "minions": 4},
			],
			"goals": [{"type": "hand", "min": "ONE_PAIR"}, {"type": "lives", "lost": 0}],
			"unlock": ["sphinx", "sand_dragon"], "talk_pre": "c2s4_pre", "talk_post": "c2s4_post"},
	]},
	{"n": 3, "sector": "forest", "boss": "orc_lord", "stages": [
		{"id": "c3s1", "kind": "puzzle", "level": 5,
			"squad": ["orc_kid", "goblin", "mummy", "goblin_archer", "half_orc", "sand_snake", "orc_savage", "wolf_rider"],
			"rounds": [{"enemy": ["orc_warrior*1@3,0", "orc_savage*1@2,0", "half_orc*2@4,0", "orc_kid*2@3,1", "orc_assassin*1@1,3"], "power": 0.72}],
			"goals": [{"type": "hand", "min": "TWO_PAIR"}, {"type": "survive", "n": 3}],
			"unlock": ["orc_kid", "half_orc", "orc_savage", "orc_assassin", "orc_warrior"], "talk_pre": "c3s1_pre", "talk_post": "c3s1_post"},
		{"id": "c3s2", "kind": "event", "level": 5,
			"squad": ["orc_shaman", "orc_warrior", "half_orc", "orc_savage", "orc_kid", "sand_golem", "vulture"],
			"rounds": [{"enemy": ["orc_assassin*2@1,0", "orc_assassin*1@5,0", "orc_savage*2@3,0", "orc_warrior*1@2,1", "half_orc*1@4,1"], "power": 0.62}],
			"goals": [{"type": "trait", "id": "forest", "lv": 2}, {"type": "fast", "secs": 22}],
			"unlock": ["orc_shaman"], "talk_pre": "c3s2_pre", "talk_post": "c3s2_post"},
		{"id": "c3s3", "kind": "run", "level": 3, "gold": 6, "lives": 3,
			"squad": ["orc_kid", "half_orc"],
			"rounds": [
				{"enemy": ["orc_kid*1@3,0", "half_orc*1@2,0"]},
				{"enemy": ["orc_savage*1@3,0", "orc_kid*1@2,0", "orc_shaman*1@3,3"]},
				{"enemy": ["orc_warrior*1@3,0", "half_orc*1@2,0", "orc_assassin*1@5,0", "orc_shaman*1@3,3"]},
				{"enemy": ["orc_warrior*2@3,0", "half_orc*2@2,0", "orc_savage*1@4,0", "orc_assassin*1@6,1", "orc_shaman*1@3,3"], "power": 0.82},
				{"enemy": ["orc_chieftain*1@3,0", "orc_warrior*2@2,0", "orc_savage*2@4,0", "orc_assassin*2@6,1", "orc_shaman*2@3,3", "half_orc*1@1,0"], "power": 0.68},
			],
			"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
			"talk_pre": "c3s3_pre", "talk_post": "c3s3_post"},
		{"id": "c3s4", "kind": "boss", "level": 6, "gold": 8, "lives": 2,
			"squad": ["orc_shaman", "orc_kid", "orc_warrior", "half_orc", "orc_savage"],
			"rounds": [
				{"enemy": ["orc_savage*2@3,0", "orc_warrior*1@2,0", "orc_assassin*1@5,1", "orc_shaman*1@3,3", "half_orc*1@4,0"], "power": 0.85},
				{"boss": "orc_lord", "power": 0.27, "minions": 3},
			],
			"goals": [{"type": "use", "unit": "orc_shaman"}, {"type": "lives", "lost": 0}],
			"unlock": ["orc_chieftain", "orc_lord"], "talk_pre": "c3s4_pre", "talk_post": "c3s4_post"},
	]},
	{"n": 4, "sector": "cave", "boss": "hydra", "stages": [
		{"id": "c4s1", "kind": "puzzle", "level": 5, "dark": true,
			"squad": ["bat", "slime", "wraith", "spider", "cave_bear", "orc_warrior", "sand_golem", "goblin_shaman"],
			"rounds": [{"enemy": ["cave_bear*2@3,0", "spider*1@2,0", "spider*1@4,0", "wraith*1@2,3", "bat*2@6,1"], "power": 0.9}],
			"goals": [{"type": "trait", "id": "cave", "lv": 2}, {"type": "survive", "n": 3}],
			"unlock": ["slime", "bat", "spider", "wraith", "cave_bear"], "talk_pre": "c4s1_pre", "talk_post": "c4s1_post"},
		{"id": "c4s2", "kind": "event", "level": 5,
			"squad": ["crystal_golem", "goblin", "orc_kid", "slime", "wraith", "spider", "goblin_archer", "mummy"],
			"rounds": [{"enemy": ["crystal_golem*1@3,0", "cave_bear*1@2,0", "cave_bear*1@4,0", "wraith*1@3,3", "spider*1@5,1"], "power": 0.78}],
			"goals": [{"type": "hand", "min": "THREE_KIND"}, {"type": "survive", "n": 3}],
			"unlock": ["crystal_golem"], "talk_pre": "c4s2_pre", "talk_post": "c4s2_post"},
		{"id": "c4s3", "kind": "run", "level": 3, "gold": 6, "lives": 3,
			"squad": ["slime", "bat"],
			"rounds": [
				{"enemy": ["slime*1@3,0", "bat*1@4,1"]},
				{"enemy": ["spider*1@3,0", "slime*1@2,0", "wraith*1@3,3"]},
				{"enemy": ["cave_bear*1@3,0", "spider*1@2,0", "bat*1@5,1", "wraith*1@3,3"]},
				{"enemy": ["crystal_golem*1@3,0", "cave_bear*2@2,0", "spider*1@4,0", "bat*1@6,1", "wraith*2@3,3"], "power": 0.8},
				{"enemy": ["crystal_golem*2@3,0", "cave_bear*2@2,0", "basilisk*1@4,0", "bat*2@6,1", "wraith*2@3,3", "slime*2@1,0"], "power": 0.58},
			],
			"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
			"talk_pre": "c4s3_pre", "talk_post": "c4s3_post"},
		{"id": "c4s4", "kind": "boss", "level": 6, "gold": 8, "lives": 2,
			"squad": ["bat", "wraith", "crystal_golem", "slime", "cave_bear"],
			"rounds": [
				{"enemy": ["cave_bear*2@3,0", "spider*1@2,0", "bat*2@5,1", "wraith*1@3,3", "slime*1@4,0"], "power": 0.8},
				{"boss": "hydra", "power": 0.4, "minions": 3},
			],
			"goals": [{"type": "use", "unit": "bat"}, {"type": "lives", "lost": 0}],
			"unlock": ["basilisk", "hydra"], "talk_pre": "c4s4_pre", "talk_post": "c4s4_post"},
	]},
	{"n": 5, "sector": "swamp", "boss": "lizard_king", "stages": [
		{"id": "c5s1", "kind": "puzzle", "level": 5,
			"squad": ["turtle", "wolf_rider", "scorpion", "golden_goblin", "sand_golem", "orc_warrior", "spider", "orc_kid", "goblin_shaman"],
			"rounds": [{"enemy": ["saurus*2@3,0", "lizardman*2@2,0", "crocodile*2@4,0", "skink*2@2,3", "skink*1@4,3"], "power": 0.85}],
			"goals": [{"type": "hand", "min": "FLUSH"}, {"type": "hand", "min": "STRAIGHT_FLUSH"}],
			"unlock": ["skink", "turtle", "lizardman", "crocodile", "saurus"], "talk_pre": "c5s1_pre", "talk_post": "c5s1_post"},
		{"id": "c5s2", "kind": "event", "level": 6,
			"squad": ["slann", "turtle", "saurus", "lizardman", "skink", "crocodile", "orc_shaman", "wraith"],
			"rounds": [{"enemy": ["kroxigor*1@3,0", "saurus*2@2,0", "lizardman*2@4,0", "crocodile*2@5,0", "skink*2@2,3", "skink*2@4,3"], "power": 0.74}],
			"goals": [{"type": "trait", "id": "swamp", "lv": 2}, {"type": "survive", "n": 4}],
			"unlock": ["slann"], "talk_pre": "c5s2_pre", "talk_post": "c5s2_post"},
		{"id": "c5s3", "kind": "run", "level": 3, "gold": 6, "lives": 3,
			"squad": ["skink", "turtle"],
			"rounds": [
				{"enemy": ["turtle*1@3,0", "skink*1@3,3"]},
				{"enemy": ["lizardman*1@3,0", "turtle*1@2,0", "skink*1@3,3"]},
				{"enemy": ["saurus*1@3,0", "crocodile*1@2,0", "lizardman*1@4,0", "skink*1@3,3"]},
				{"enemy": ["saurus*2@3,0", "crocodile*2@2,0", "lizardman*1@4,0", "slann*1@3,3", "skink*1@5,3"], "power": 0.7},
				{"enemy": ["kroxigor*1@3,0", "saurus*2@2,0", "crocodile*2@4,0", "lizardman*2@5,0", "slann*2@3,3", "skink*2@1,3"], "power": 0.58},
			],
			"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
			"talk_pre": "c5s3_pre", "talk_post": "c5s3_post"},
		{"id": "c5s4", "kind": "boss", "level": 6, "gold": 8, "lives": 2,
			"squad": ["turtle", "slann", "saurus", "crocodile", "skink"],
			"rounds": [
				{"enemy": ["saurus*2@3,0", "crocodile*2@2,0", "lizardman*2@4,0", "skink*1@3,3", "slann*1@5,3"], "power": 0.75},
				{"boss": "lizard_king", "power": 0.64, "minions": 4},
			],
			"goals": [{"type": "use", "unit": "turtle"}, {"type": "lives", "lost": 0}],
			"unlock": ["kroxigor", "lizard_king"], "talk_pre": "c5s4_pre", "talk_post": "c5s4_post"},
	]},
	{"n": 6, "sector": "meadow", "boss": "", "stages": [
		{"id": "c6s1", "kind": "final", "level": 6,
			"squad": ["goblin_lord*2", "sphinx*2", "orc_lord*2", "hydra*2", "lizard_king*2", "wild_bot*2", "troll*2", "sand_dragon*2"],
			"rounds": [{"enemy": ["troll*2@3,0", "crystal_golem*2@2,0", "orc_chieftain*2@4,0", "kroxigor*2@1,0", "basilisk*2@5,0", "sand_dragon*2@2,3", "slann*2@4,3"], "power": 1.12}],
			"goals": [{"type": "use", "unit": "wild_bot"}, {"type": "hand", "min": "FULL_HOUSE"}],
			"unlock": ["wild_bot"], "talk_pre": "c6s1_pre", "talk_post": "c6s1_post"},
	]},
]

## 시즌 2 원정 (Defs.season2 일 때만): 결번의 네 주를 계절 순서대로(겨울 ♠J → 봄 ♥A → 여름 ♦Q → 가을 ♣K) 찾아가고, 틈새날에 이레를 만난다.
## 스테이지 "sector" = 배경 땅, "season" = 섬의 계절(눈·꽃잎·단풍)을 그 판 동안 덮어씀
const S2_CHAPTERS := [
	{"n": 7, "sector": "meadow", "boss": "", "season": 2, "stages": [
		{"id": "c7s1", "kind": "event", "level": 5, "sector": "meadow", "season": "winter",
			"squad": ["shushu", "wraith", "spider", "bat", "orc_assassin", "goblin_archer", "mummy", "crystal_golem"],
			"rounds": [{"enemy": ["orc_warrior*2@3,0", "orc_savage*2@2,0", "half_orc*2@4,0", "orc_shaman*1@2,3", "orc_assassin*1@4,3"], "power": 0.7}],
			"goals": [{"type": "suit", "suit": "S", "n": 3}, {"type": "fast", "secs": 22}],
			"unlock": ["shushu"], "talk_pre": "c7s1_pre", "talk_post": "c7s1_post"},
		{"id": "c7s2", "kind": "run", "level": 3, "gold": 6, "lives": 3, "sector": "meadow", "season": "spring",
			"squad": ["hana", "goblin"],
			"rounds": [
				{"enemy": ["goblin*1@3,0", "goblin_archer*1@3,3"]},
				{"enemy": ["hobgoblin*1@3,0", "goblin*1@2,0", "goblin_shaman*1@3,3"]},
				{"enemy": ["troll*1@3,0", "wolf_rider*1@2,0", "goblin*1@4,0", "goblin_archer*1@3,3"]},
				{"enemy": ["troll*2@3,0", "hobgoblin*2@2,0", "wolf_rider*1@4,0", "goblin_archer*1@2,3", "goblin_shaman*1@4,3"], "power": 0.85},
				{"enemy": ["goblin_lord*1@3,0", "troll*2@2,0", "hobgoblin*2@4,0", "wolf_rider*2@5,0", "goblin_shaman*2@2,3", "goblin_archer*2@4,3"], "power": 0.62},
			],
			"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
			"unlock": ["hana"], "talk_pre": "c7s2_pre", "talk_post": "c7s2_post"},
		{"id": "c7s3", "kind": "puzzle", "level": 5, "sector": "desert", "season": "summer",
			"squad": ["mirage", "sand_snake", "scorpion", "vulture", "mummy", "needle_lizard", "goblin_archer", "wolf_rider"],
			"rounds": [{"enemy": ["sand_golem*2@3,0", "mummy*2@2,0", "scorpion*2@4,0", "sand_dragon*1@3,3", "vulture*1@5,3"], "power": 0.6}],
			"goals": [{"type": "hand", "min": "STRAIGHT"}, {"type": "survive", "n": 3}],
			"unlock": ["mirage"], "talk_pre": "c7s3_pre", "talk_post": "c7s3_post"},
		{"id": "c7s4", "kind": "event", "level": 6, "sector": "forest", "season": "autumn",
			"squad": ["moa", "orc_kid", "half_orc", "orc_shaman", "turtle", "skink", "slime", "goblin_shaman"],
			"rounds": [{"enemy": ["kroxigor*1@3,0", "saurus*2@2,0", "crocodile*2@4,0", "lizardman*2@1,0", "skink*2@3,3", "slann*1@5,3"], "power": 0.58}],
			"goals": [{"type": "survive", "n": 4}, {"type": "use", "unit": "turtle"}],
			"unlock": ["moa"], "talk_pre": "c7s4_pre", "talk_post": "c7s4_post"},
		{"id": "c7s5", "kind": "final", "level": 7, "sector": "meadow",
			"squad": ["irry*2", "shushu*2", "mirage*2", "moa*2", "hana*2", "wild_bot*2", "troll*2", "sphinx*2"],
			"rounds": [{"enemy": ["goblin_lord*2@3,0", "orc_lord*2@2,0", "lizard_king*2@4,0", "troll*2@1,0", "kroxigor*2@5,0", "hydra*2@2,3", "sphinx*2@4,3"], "power": 0.95}],
			"goals": [{"type": "use", "unit": "irry"}, {"type": "hand", "min": "STRAIGHT"}],
			"unlock": ["irry"], "talk_pre": "c7s5_pre", "talk_post": "c7s5_post"},
	]},
]

## 시즌 3 원정 (Defs.season2 와 season3 이 모두 켜졌을 때): 틈새날 밤의 붉은 연기를 따라 용암 지대로.
## 고블린이 조폐 화로를 노리고, 화로장 살라가 이레의 빈 핍을 알아본다.
const S3_CHAPTERS := [
	{"n": 8, "sector": "lava", "boss": "forge_master", "season": 3, "stages": [
		{"id": "c8s1", "kind": "event", "level": 5, "sector": "lava",
			"squad": ["ember_newt", "soot_puff", "troll", "hobgoblin", "orc_shaman", "goblin_archer", "sand_snake", "spider"],
			"rounds": [{"enemy": ["hobgoblin*2@3,0", "goblin*2@2,0", "wolf_rider*2@4,0", "goblin_archer*1@2,3", "goblin_shaman*1@4,3"], "power": 0.72}],
			"goals": [{"type": "trait", "id": "lava", "lv": 1}, {"type": "fast", "secs": 22}],
			"unlock": ["ember_newt", "soot_puff"], "talk_pre": "c8s1_pre", "talk_post": "c8s1_post"},
		{"id": "c8s2", "kind": "puzzle", "level": 5, "sector": "lava",
			"squad": ["ember_newt", "soot_puff", "troll", "sand_golem", "crystal_golem", "orc_shaman", "goblin_shaman", "vulture"],
			"rounds": [{"enemy": ["anvil_tortoise*2@3,0", "bellows_toad*2@2,0", "magma_crab*1@5,0", "ember_newt*2@4,0", "soot_puff*2@3,3"], "power": 0.94}],
			"goals": [{"type": "trait", "id": "lava", "lv": 1}, {"type": "survive", "n": 4}],
			"unlock": ["bellows_toad", "anvil_tortoise"], "talk_pre": "c8s2_pre", "talk_post": "c8s2_post"},
		{"id": "c8s3", "kind": "run", "level": 3, "gold": 6, "lives": 3, "sector": "lava",
			"squad": ["magma_crab", "cinder_fox"],
			"rounds": [
				{"enemy": ["goblin*1@3,0", "goblin_archer*1@3,3"]},
				{"enemy": ["hobgoblin*1@3,0", "goblin*1@2,0", "goblin_shaman*1@3,3"]},
				{"enemy": ["troll*1@3,0", "wolf_rider*1@2,0", "hobgoblin*1@4,0", "goblin_archer*1@3,3"], "power": 0.85},
				{"enemy": ["troll*2@3,0", "hobgoblin*2@2,0", "wolf_rider*1@4,0", "goblin_archer*1@2,3", "goblin_shaman*1@4,3"], "power": 0.72},
				{"enemy": ["goblin_lord*1@3,0", "troll*2@2,0", "hobgoblin*2@4,0", "wolf_rider*2@5,0", "goblin_shaman*2@2,3", "golden_goblin*2@4,3"], "power": 0.56},
			],
			"goals": [{"type": "lives", "lost": 1}, {"type": "lives", "lost": 0}],
			"unlock": ["magma_crab", "cinder_fox"], "talk_pre": "c8s3_pre", "talk_post": "c8s3_post"},
		{"id": "c8s4", "kind": "event", "level": 6, "sector": "lava",
			"squad": ["crucible", "ember_newt", "soot_puff", "bellows_toad", "anvil_tortoise", "magma_crab", "cinder_fox", "irry"],
			"rounds": [{"enemy": ["crystal_golem*2@3,0", "cave_bear*2@2,0", "basilisk*2@4,0", "spider*2@1,0", "wraith*2@3,3", "bat*2@5,3"], "power": 0.63}],
			"goals": [{"type": "use", "unit": "crucible"}, {"type": "trait", "id": "lava", "lv": 3}],
			"unlock": ["crucible"], "talk_pre": "c8s4_pre", "talk_post": "c8s4_post"},
		{"id": "c8s5", "kind": "boss", "level": 6, "gold": 8, "lives": 2, "sector": "lava",
			"squad": ["irry", "ember_newt", "anvil_tortoise", "bellows_toad", "soot_puff"],
			"rounds": [
				{"enemy": ["anvil_tortoise*2@3,0", "cinder_fox*2@2,0", "magma_crab*2@4,0", "soot_puff*1@3,3", "crucible*1@5,3"], "power": 0.72},
				{"boss": "forge_master", "power": 0.6, "minions": 4},
			],
			"goals": [{"type": "use", "unit": "irry"}, {"type": "lives", "lost": 0}],
			"unlock": ["forge_master"], "talk_pre": "c8s5_pre", "talk_post": "c8s5_post"},
	]},
]

## 스토리에만 나오는 보스 (아레나 Defs.BOSSES 의 스테이지 배정과 섞지 않는다)
const STORY_BOSSES := [
	{"stage": 0, "unit": "forge_master", "power": 0.6, "sector": "lava", "rule": "HOT_ANVIL", "minions": ["anvil_tortoise", "cinder_fox", "magma_crab", "bellows_toad", "soot_puff", "ember_newt"]},
]

## 지금 열린 장들 (시즌 2가 켜져 있으면 7장까지, 시즌 3도 켜져 있으면 8장까지)
static func chapters() -> Array:
	if not Defs.season2:
		return [TRAINING] + CHAPTERS
	return [TRAINING] + CHAPTERS + S2_CHAPTERS + (S3_CHAPTERS if Defs.season3 else [])

static func is_training(id: String) -> bool:
	return id.begins_with("c0")

## 대화 장면: 장면 id → 말하는 이 목록. 대사 키 = "ST_<장면>_<번호(1부터)>"
## narr = 해설(초상 없음), 나머지는 유닛 id
const TALK := {
	"prologue": ["narr", "narr", "wild_bot", "wild_bot", "wild_bot"],
	"c0s1_pre": ["wild_bot", "wild_bot", "hobgoblin"],
	"c0s1_post": ["wild_bot", "goblin"],
	"c0s2_pre": ["wild_bot", "wild_bot", "goblin"],
	"c0s2_post": ["goblin_shaman", "wild_bot"],
	"c0s3_pre": ["wild_bot", "wild_bot"],
	"c0s3_post": ["wild_bot", "wild_bot", "narr"],
	"c1s1_pre": ["wild_bot", "goblin", "wild_bot"],
	"c1s1_post": ["goblin", "wild_bot"],
	"c1s2_pre": ["wild_bot", "hobgoblin", "troll", "wild_bot"],
	"c1s2_post": ["troll", "hobgoblin", "wild_bot"],
	"c1s3_pre": ["narr", "wild_bot"],
	"c1s3_post": ["wild_bot", "goblin_archer"],
	"c1s4_pre": ["goblin_lord", "wild_bot", "goblin_lord", "hobgoblin"],
	"c1s4_post": ["goblin_lord", "troll", "goblin_lord", "wild_bot"],
	"c2s1_pre": ["narr", "wild_bot", "sand_snake"],
	"c2s1_post": ["sand_snake", "wild_bot"],
	"c2s2_pre": ["sand_golem", "wild_bot", "sand_golem"],
	"c2s2_post": ["sand_golem", "mummy"],
	"c2s3_pre": ["narr", "wild_bot"],
	"c2s3_post": ["mummy", "wild_bot"],
	"c2s4_pre": ["sphinx", "wild_bot", "sphinx", "mummy"],
	"c2s4_post": ["sphinx", "wild_bot", "sphinx", "sphinx"],
	"c3s1_pre": ["narr", "orc_kid", "wild_bot"],
	"c3s1_post": ["orc_kid", "wild_bot"],
	"c3s2_pre": ["orc_shaman", "wild_bot", "orc_shaman"],
	"c3s2_post": ["orc_shaman", "orc_kid"],
	"c3s3_pre": ["narr", "wild_bot"],
	"c3s3_post": ["orc_shaman", "wild_bot"],
	"c3s4_pre": ["orc_lord", "wild_bot", "orc_lord", "orc_kid"],
	"c3s4_post": ["orc_chieftain", "orc_lord", "orc_kid", "wild_bot"],
	"c4s1_pre": ["narr", "bat", "wild_bot"],
	"c4s1_post": ["bat", "wild_bot"],
	"c4s2_pre": ["crystal_golem", "wild_bot", "crystal_golem"],
	"c4s2_post": ["crystal_golem", "wraith"],
	"c4s3_pre": ["narr", "wild_bot"],
	"c4s3_post": ["wraith", "wild_bot"],
	"c4s4_pre": ["hydra", "hydra", "hydra", "wild_bot", "bat"],
	"c4s4_post": ["wraith", "bat", "hydra", "wild_bot"],
	"c5s1_pre": ["narr", "turtle", "wild_bot"],
	"c5s1_post": ["turtle", "wild_bot"],
	"c5s2_pre": ["slann", "wild_bot", "slann"],
	"c5s2_post": ["slann", "wild_bot"],
	"c5s3_pre": ["narr", "wild_bot"],
	"c5s3_post": ["skink", "wild_bot"],
	"c5s4_pre": ["lizard_king", "wild_bot", "lizard_king"],
	"c5s4_post": ["lizard_king", "wild_bot", "lizard_king", "wild_bot"],
	"c6s1_pre": ["narr", "wild_bot", "wild_bot", "goblin_lord", "sphinx", "wild_bot"],
	"c6s1_post": ["narr", "wild_bot", "wild_bot", "narr"],
	"c7s1_pre": ["narr", "wild_bot", "shushu", "wild_bot"],
	"c7s1_post": ["shushu", "wild_bot"],
	"c7s2_pre": ["narr", "hana", "wild_bot"],
	"c7s2_post": ["hana", "wild_bot"],
	"c7s3_pre": ["narr", "mirage", "wild_bot"],
	"c7s3_post": ["mirage", "wild_bot"],
	"c7s4_pre": ["narr", "moa", "wild_bot"],
	"c7s4_post": ["moa", "wild_bot"],
	"c7s5_pre": ["narr", "irry", "wild_bot", "irry", "goblin_lord", "wild_bot"],
	"c7s5_post": ["narr", "irry", "hana", "wild_bot", "narr"],
	"c8s1_pre": ["narr", "wild_bot", "mirage", "ember_newt"],
	"c8s1_post": ["ember_newt", "soot_puff", "wild_bot"],
	"c8s2_pre": ["narr", "anvil_tortoise", "bellows_toad", "wild_bot"],
	"c8s2_post": ["bellows_toad", "anvil_tortoise", "wild_bot"],
	"c8s3_pre": ["narr", "goblin_lord", "wild_bot"],
	"c8s3_post": ["cinder_fox", "magma_crab", "wild_bot"],
	"c8s4_pre": ["narr", "crucible", "wild_bot"],
	"c8s4_post": ["crucible", "wild_bot"],
	"c8s5_pre": ["narr", "forge_master", "irry", "forge_master", "wild_bot"],
	"c8s5_post": ["forge_master", "irry", "forge_master", "wild_bot", "narr"],
}

# ───────────────────────── 조회 ─────────────────────────
static func chapter(n: int) -> Dictionary:
	var all := chapters()
	for ch in all:
		if int(ch.n) == n:
			return ch
	return all[1] if n > 0 else all[0]

static func stage(id: String) -> Dictionary:
	for ch in [TRAINING] + CHAPTERS + S2_CHAPTERS + S3_CHAPTERS:
		for s in ch.stages:
			if s.id == id:
				return s
	return {}

static func chapter_of(id: String) -> int:
	return int(id.substr(1, 1))

static func index_of(id: String) -> int:
	return int(id.substr(3))

static func next_stage(id: String) -> String:
	var ids := all_ids()
	var i := ids.find(id)
	return ids[i + 1] if i >= 0 and i + 1 < ids.size() else ""

static func all_ids() -> Array:
	var out: Array = []
	for ch in chapters():
		for s in ch.stages:
			out.append(s.id)
	return out

static func max_stars() -> int:
	return all_ids().size() * 3

## "goblin*2@3,0" → {"unit":{...}, "hex":Vector2i}
static func parse_enemy(spec: String, prefix := "e") -> Dictionary:
	var a := spec.split("@")
	var b := a[0].split("*")
	var c := a[1].split(",")
	return {"unit": Game.make_unit(b[0], int(b[1]) if b.size() > 1 else 1, [], prefix), "hex": Vector2i(int(c[0]), int(c[1]))}

## 이 라운드의 적 진영 (보스 라운드면 보스 + 부하)
static func enemy_board(r: Dictionary) -> Array:
	if r.has("boss"):
		var b := boss_def(r)
		var out: Array = [{"unit": Game.make_unit(b.unit, 2, [], "b"), "hex": Vector2i(3, 1)}]
		var spots := [Vector2i(1, 0), Vector2i(5, 0), Vector2i(2, 0), Vector2i(4, 0), Vector2i(0, 2), Vector2i(6, 2)]
		var ms: int = r.get("minion_star", 1)
		for i in mini(b.minions.size(), int(r.get("minions", 9))):
			out.append({"unit": Game.make_unit(b.minions[i], ms, [], "m"), "hex": spots[i % spots.size()]})
		return out
	var out: Array = []
	for e in r.enemy:
		out.append(parse_enemy(e))
	return out

static func boss_def(r: Dictionary) -> Dictionary:
	if not r.has("boss"):
		return {}
	for b in Defs.BOSSES + STORY_BOSSES:
		if b.unit == r.boss:
			var d: Dictionary = b.duplicate()
			d.power = r.get("power", b.power)
			d.ap_mult = d.power
			return d
	return {}

## 출전 유닛 표기 "id" 또는 "id*별"
static func squad_unit(spec: String) -> Dictionary:
	var b := spec.split("*")
	return Game.make_unit(b[0], int(b[1]) if b.size() > 1 else 1)

static func is_battle_only(s: Dictionary) -> bool:
	return s.kind in ["puzzle", "event", "final"]

# ───────────────────────── 진행 저장 ─────────────────────────
static var stars := {}           # stage id → 최고 별
static var unlocked: Array = []  # 스토리 상점에 나오는 유닛
static var talks := {}           # 본 대화 장면
static var run := {}             # 이어하기용 저장(짧은 런·보스전 진행 중)
static var _loaded := false
static var save_enabled := true

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	unlocked = START_UNLOCKED.duplicate()
	if DisplayServer.get_name() == "headless":
		save_enabled = false
		return
	var c := SaveFile.cfg()
	stars = SaveFile.val(c, "story", "stars", {})
	unlocked = SaveFile.val(c, "story", "unlocked", START_UNLOCKED.duplicate())
	talks = SaveFile.val(c, "story", "talks", {})
	run = SaveFile.val(c, "story", "run", {})

static func reload() -> void:
	_loaded = false
	stars = {}
	unlocked = []
	talks = {}
	run = {}
	_ensure()

static func flush() -> void:
	if not save_enabled or not _loaded:
		return
	var c := SaveFile.cfg()
	c.set_value("story", "stars", stars)
	c.set_value("story", "unlocked", unlocked)
	c.set_value("story", "talks", talks)
	c.set_value("story", "run", run)
	SaveFile.save()

static func stars_of(id: String) -> int:
	_ensure()
	return int(stars.get(id, 0))

static func total_stars() -> int:
	_ensure()
	var n := 0
	for k in stars:
		n += int(stars[k])
	return n

static func cleared(id: String) -> bool:
	return stars_of(id) > 0

## 스테이지가 열렸나: 맨 처음 스테이지이거나 바로 앞 스테이지를 깼을 때
static func is_open(id: String) -> bool:
	var ids := all_ids()
	var i := ids.find(id)
	return i == 0 or id == "c1s1" or (i > 0 and cleared(ids[i - 1])) # 훈련장(0장)은 건너뛰어도 1장이 열려 있다

static func chapter_open(n: int) -> bool:
	return is_open(chapter(n).stages[0].id)

static func chapter_stars(n: int) -> int:
	var t := 0
	for s in chapter(n).stages:
		t += stars_of(s.id)
	return t

## 지금 도전할 스테이지 (안 깬 첫 스테이지, 다 깼으면 마지막)
static func frontier() -> String:
	var skip_training := cleared("c1s1") # 이미 원정을 시작했으면 훈련장으로 되돌아가지 않는다
	for id in all_ids():
		if skip_training and is_training(id):
			continue
		if not cleared(id):
			return id
	return all_ids()[-1]

static func unlock(ids: Array) -> Array:
	_ensure()
	var fresh: Array = []
	for id in ids:
		if not id in unlocked:
			unlocked.append(id)
			fresh.append(id)
	return fresh

static func is_unlocked(id: String) -> bool:
	_ensure()
	return id in unlocked

static func record(id: String, n: int) -> void:
	_ensure()
	if n > int(stars.get(id, 0)):
		stars[id] = n

static func talk_seen(scene: String) -> bool:
	_ensure()
	return talks.has(scene)

static func mark_talk(scene: String) -> void:
	_ensure()
	talks[scene] = true

static func save_run(data: Dictionary) -> void:
	_ensure()
	run = data
	flush()

static func clear_run() -> void:
	_ensure()
	run = {}
	flush()

static func has_run(id: String) -> bool:
	_ensure()
	return not run.is_empty() and run.get("id", "") == id

# ───────────────────────── 목표 ─────────────────────────
## 목표 설명 (번역 + 값)
static func goal_text(g: Dictionary) -> String:
	match g.type:
		"trait":
			return TranslationServer.translate("GOAL_TRAIT") % [("" if str(Defs.trait_def(g.id).icon).begins_with("land_") else Defs.trait_def(g.id).icon + " ") + TranslationServer.translate("TRAIT_" + g.id), Defs.TRAIT_THRESHOLDS[int(g.lv) - 1]]
		"hand":
			return TranslationServer.translate("GOAL_HAND") % TranslationServer.translate("HAND_" + g.min)
		"survive":
			return TranslationServer.translate("GOAL_SURVIVE") % g.n
		"fast":
			return TranslationServer.translate("GOAL_FAST") % g.secs
		"suit":
			return TranslationServer.translate("GOAL_SUIT") % [Defs.SUIT_GLYPH[g.suit], g.n]
		"use":
			return TranslationServer.translate("GOAL_USE") % Defs.unit_name(g.unit)
		"lives":
			return TranslationServer.translate("GOAL_NO_LOSS") if int(g.lost) == 0 else TranslationServer.translate("GOAL_LIVES") % g.lost
	return ""

## 전투 한 판(결정전)에서 목표를 이뤘나. snap = 전투 시작 때 기록 {hand, traits, units}
static func goal_met(g: Dictionary, snap: Dictionary, c: Combat, losses: int) -> bool:
	match g.type:
		"trait":
			for t in snap.get("traits", []):
				if t.id == g.id and int(t.get("level", 0)) >= int(g.lv):
					return true
			return false
		"hand":
			return Defs.HAND_ORDER.find(snap.get("hand", "HIGH_CARD")) >= Defs.HAND_ORDER.find(g.min)
		"survive":
			return c != null and c.fighters.filter(func(f): return f.team == 0 and f.alive).size() >= int(g.n)
		"fast":
			return c != null and c.time <= float(g.secs)
		"suit":
			return (snap.get("units", []) as Array).filter(func(id): return Defs.unit(id).suit == g.suit).size() >= int(g.n)
		"use":
			return g.unit in snap.get("units", [])
		"lives":
			return losses <= int(g.lost)
	return false
