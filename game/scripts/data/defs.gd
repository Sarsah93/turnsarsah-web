# 게임 데이터 정의 (오토로드: Defs)
# - 유닛 41종(5섹터 × 8 + 와일드 봇), 시너지 9종, 족보 10종, 증강 14종, 아이템 8종, 보스 5종
# - 표시 텍스트는 번역 키로만 참조한다. (i18n/strings.csv)
#   유닛:  UNIT_<id>, UNIT_<id>_SKILL, UNIT_<id>_SKILL_DESC
#   시너지: TRAIT_<id>, TRAIT_<id>_DESC, TRAIT_<id>_L1..L3
#   족보:  HAND_<type>, HAND_<type>_DESC
#   증강:  AUG_<id>, AUG_<id>_DESC / 아이템: ITEM_<id>, ITEM_<id>_DESC
extends Node

const SUITS := ["S", "H", "D", "C"]
const SECTORS := ["meadow", "desert", "forest", "cave", "swamp"]
const SUIT_GLYPH := {"S": "♠", "H": "♥", "D": "♦", "C": "♣", "W": "✦"}
const ROLE_ICON := {"tank": "shield", "fighter": "sword", "assassin": "dagger", "ranged": "bow", "caster": "orb"} # GameIcon 이름
# 색: 기본 / 색약 모드(오카베-이토 계열, 빨강·초록을 서로 구분되는 주황·청록·파랑으로). apply_palette() 가 아래 var 들을 바꿔 끼운다.
var SUIT_COLOR := {"S": "#3b4a6b", "H": "#e2475f", "D": "#ff8a3d", "C": "#2f9e6e", "W": "#a35cff"}
var COST_COLOR := {1: "#9aa5b8", 2: "#3fbf7f", 3: "#3a9bff", 4: "#c157ff", 5: "#ffb21e"}
const PALETTE := {
	false: {
		"suit": {"S": "#3b4a6b", "H": "#e2475f", "D": "#ff8a3d", "C": "#2f9e6e", "W": "#a35cff"},
		"cost": {1: "#9aa5b8", 2: "#3fbf7f", 3: "#3a9bff", 4: "#c157ff", 5: "#ffb21e"},
		"trait": {"S": "#3b4a6b", "H": "#e2475f", "D": "#ff8a3d", "C": "#2f9e6e", "meadow": "#6cc04a", "desert": "#e0a03a", "forest": "#7a9a4a", "cave": "#8a7ae0", "swamp": "#3aa0a0", "lava": "#ff6a3a"},
	},
	true: {
		"suit": {"S": "#1f2a44", "H": "#d55e00", "D": "#0072b2", "C": "#009e73", "W": "#7f4fd0"},
		"cost": {1: "#9aa5b8", 2: "#009e73", 3: "#0072b2", 4: "#cc79a7", 5: "#e69f00"},
		"trait": {"S": "#1f2a44", "H": "#d55e00", "D": "#0072b2", "C": "#009e73", "meadow": "#e69f00", "desert": "#8c6d1f", "forest": "#cc79a7", "cave": "#56b4e9", "swamp": "#5a5a5a", "lava": "#b8402a"},
	},
}
var colorblind := false
const MAX_STAR := 4
var STAR_MULT := {1: 1.0, 2: 1.65, 3: 2.7, 4: 4.3}
var SPELL_STAR_MULT := {1: 1.0, 2: 1.5, 3: 2.3, 4: 3.4}
var MERGE_COPIES := 2 # 같은 유닛 몇 개가 모이면 별이 오르나

static func rank_label(r: int) -> String:
	match r:
		0: return "★"
		11: return "J"
		12: return "Q"
		13: return "K"
		14: return "A"
	return str(r)

# ───────────────────────── 유닛 ─────────────────────────
var COST_MULT := [1.0, 1.0, 1.25, 1.55, 1.95, 2.2]
var SPELL_COST_MULT := [1.0, 1.0, 1.15, 1.35, 1.6, 1.75] # 고정 수치 스킬(마법)의 코스트 배율
const ROLE_BASE := {
	"tank": {"hp": 720, "ad": 48, "as": 0.6, "range": 1, "armor": 40, "mr": 40, "mana": 90, "start_mana": 30},
	"fighter": {"hp": 620, "ad": 58, "as": 0.7, "range": 2, "armor": 30, "mr": 25, "mana": 70, "start_mana": 20},
	"assassin": {"hp": 520, "ad": 66, "as": 0.8, "range": 1, "armor": 20, "mr": 20, "mana": 60, "start_mana": 10},
	"ranged": {"hp": 470, "ad": 56, "as": 0.75, "range": 4, "armor": 15, "mr": 15, "mana": 60, "start_mana": 0},
	"caster": {"hp": 470, "ad": 40, "as": 0.65, "range": 3, "armor": 15, "mr": 20, "mana": 50, "start_mana": 20},
}

static func cost_by_rank(r: int) -> int:
	if r <= 4: return 1
	if r <= 7: return 2
	if r <= 10: return 3
	if r <= 12: return 4
	return 5

# [id, sector, suit, rank, role, ability, model]
# ability: kind, power, (status, duration, radius)
const RAW_UNITS := [
	# ── 초원 · 고블린 ──
	["goblin", "meadow", "S", 2, "fighter", {"kind": "strike", "power": 1.8, "status": "bleed", "duration": 3.0},
		{"body": "bean", "skin": "#8fd16a", "accent": "#b5835a", "ears": "pointy", "weapon": "sword", "eyes": "big"}],
	["goblin_archer", "meadow", "D", 3, "ranged", {"kind": "bolt", "power": 120, "radius": 3},
		{"body": "bean", "skin": "#9bd87a", "accent": "#5d8a4a", "ears": "pointy", "hood": "#5d8a4a", "weapon": "bow", "eyes": "dot"}],
	["wolf_rider", "meadow", "C", 6, "fighter", {"kind": "leap", "power": 200, "status": "stun", "duration": 1.2},
		{"body": "bean", "skin": "#8fd16a", "accent": "#c9a27a", "ears": "pointy", "mount": "#b9b4c9", "weapon": "spear", "eyes": "angry"}],
	["hobgoblin", "meadow", "H", 5, "tank", {"kind": "shield", "power": 350, "duration": 4.0},
		{"body": "bean", "skin": "#e89b5c", "accent": "#9aa3b5", "ears": "pointy", "hat": "helmet", "weapon": "shield", "eyes": "angry"}],
	["goblin_shaman", "meadow", "D", 9, "caster", {"kind": "dot", "power": 260, "status": "poison", "duration": 4.0, "radius": 1},
		{"body": "bean", "skin": "#a6dd88", "accent": "#b07cd8", "ears": "long", "hood": "#7f5aa8", "weapon": "staff", "eyes": "sleepy"}],
	["golden_goblin", "meadow", "C", 8, "tank", {"kind": "gold", "power": 220},
		{"body": "bean", "skin": "#ffd35c", "accent": "#ffb627", "ears": "pointy", "hat": "crown", "eyes": "big"}],
	["troll", "meadow", "H", 12, "tank", {"kind": "heal", "power": 0.3, "status": "regen", "duration": 4.0},
		{"body": "golem", "skin": "#9fb8a0", "accent": "#7d6a55", "ears": "round", "tusks": true, "weapon": "club", "eyes": "sleepy"}],
	["goblin_lord", "meadow", "S", 14, "fighter", {"kind": "cleave", "power": 3.0, "status": "bleed", "duration": 4.0, "radius": 1},
		{"body": "bean", "skin": "#8fd16a", "accent": "#d94f5c", "ears": "pointy", "hat": "crown", "weapon": "sword", "eyes": "angry"}],
	# ── 사막 ──
	["mummy", "desert", "H", 3, "tank", {"kind": "heal", "power": 0.25},
		{"body": "bean", "skin": "#f2e6c9", "accent": "#d8c49a", "bandage": true, "eyes": "glow"}],
	["sand_snake", "desert", "S", 4, "assassin", {"kind": "strike", "power": 2.2, "status": "poison", "duration": 3.0},
		{"body": "serpent", "skin": "#e8c46a", "accent": "#c48a3a", "eyes": "big"}],
	["vulture", "desert", "D", 5, "ranged", {"kind": "bolt", "power": 180, "radius": 1},
		{"body": "bird", "skin": "#c9a27a", "accent": "#f4e3c6", "wings": "feather", "eyes": "big"}],
	["scorpion", "desert", "C", 7, "fighter", {"kind": "stun", "power": 250, "duration": 1.5},
		{"body": "spider", "skin": "#e0a458", "accent": "#a8652e", "tail": "stinger", "eyes": "dot"}],
	["needle_lizard", "desert", "S", 10, "assassin", {"kind": "leap", "power": 3.0},
		{"body": "quad", "skin": "#d9b48f", "accent": "#a87b55", "tail": "long", "crystals": "#c98f5a", "eyes": "angry"}],
	["sand_golem", "desert", "C", 9, "tank", {"kind": "shield", "power": 500, "duration": 5.0},
		{"body": "golem", "skin": "#e6c88f", "accent": "#c4a36a", "eyes": "glow"}],
	["sphinx", "desert", "D", 11, "caster", {"kind": "stun", "power": 520, "duration": 2.0},
		{"body": "quad", "skin": "#f0cf7a", "accent": "#4a7fd1", "hat": "pharaoh", "eyes": "glow"}],
	["sand_dragon", "desert", "H", 13, "caster", {"kind": "cleave", "power": 420, "status": "burn", "duration": 3.0, "radius": 2},
		{"body": "quad", "skin": "#f0b66a", "accent": "#e07a3a", "wings": "dragon", "horns": "big", "tail": "long", "eyes": "big"}],
	# ── 깊은 숲 · 오크 ──
	["orc_kid", "forest", "C", 2, "fighter", {"kind": "stun", "power": 200, "duration": 1.0},
		{"body": "bean", "skin": "#7cb87a", "accent": "#8a6a4a", "ears": "round", "tusks": true, "eyes": "big"}],
	["half_orc", "forest", "H", 4, "tank", {"kind": "shield", "power": 320, "duration": 4.0},
		{"body": "bean", "skin": "#b5c98a", "accent": "#6b8bb5", "ears": "round", "tusks": true, "weapon": "shield", "eyes": "dot"}],
	["orc_savage", "forest", "S", 6, "fighter", {"kind": "strike", "power": 2.5, "status": "bleed", "duration": 3.0},
		{"body": "bean", "skin": "#6faa6a", "accent": "#c45a4a", "ears": "round", "tusks": true, "weapon": "axe", "eyes": "angry"}],
	["orc_shaman", "forest", "D", 7, "caster", {"kind": "rally", "power": 0.35, "duration": 4.0, "radius": 2},
		{"body": "bean", "skin": "#86b87e", "accent": "#e0a040", "ears": "round", "tusks": true, "hat": "feather", "weapon": "staff", "eyes": "sleepy"}],
	["orc_warrior", "forest", "C", 10, "fighter", {"kind": "cleave", "power": 2.0, "radius": 1},
		{"body": "bean", "skin": "#6a9e66", "accent": "#9aa3b5", "ears": "round", "tusks": true, "hat": "helmet", "weapon": "sword", "eyes": "angry"}],
	["orc_assassin", "forest", "S", 8, "assassin", {"kind": "leap", "power": 2.8},
		{"body": "bean", "skin": "#c46a6a", "accent": "#5a3d7a", "ears": "round", "tusks": true, "hood": "#3d2d55", "weapon": "dagger", "eyes": "glow"}],
	["orc_chieftain", "forest", "H", 11, "tank", {"kind": "shield", "power": 700, "duration": 6.0},
		{"body": "golem", "skin": "#78a870", "accent": "#d9a441", "ears": "round", "tusks": true, "horns": "small", "weapon": "axe", "eyes": "angry"}],
	["orc_lord", "forest", "D", 13, "fighter", {"kind": "cleave", "power": 3.2, "status": "burn", "duration": 3.0, "radius": 2},
		{"body": "golem", "skin": "#d0705a", "accent": "#5ab0e0", "ears": "round", "tusks": true, "horns": "crown", "weapon": "sword", "eyes": "glow"}],
	# ── 동굴 ──
	["slime", "cave", "H", 2, "tank", {"kind": "heal", "power": 0.2},
		{"body": "blob", "skin": "#7cc8ff", "accent": "#bfe6ff", "eyes": "big"}],
	["bat", "cave", "S", 3, "assassin", {"kind": "strike", "power": 2.0},
		{"body": "bird", "skin": "#7a6a9e", "accent": "#f29bb2", "wings": "bat", "ears": "pointy", "eyes": "big"}],
	["spider", "cave", "C", 5, "fighter", {"kind": "stun", "power": 160, "status": "poison", "duration": 1.2},
		{"body": "spider", "skin": "#5a5470", "accent": "#a8f070", "eyes": "big"}],
	["wraith", "cave", "D", 6, "caster", {"kind": "bolt", "power": 300, "radius": 1},
		{"body": "blob", "skin": "#d8e6f5", "accent": "#8fb8e0", "hood": "#a9b8d8", "eyes": "glow"}],
	["cave_bear", "cave", "H", 9, "tank", {"kind": "stun", "power": 200, "duration": 2.0},
		{"body": "golem", "skin": "#9a7458", "accent": "#e8d2b8", "ears": "round", "eyes": "dot"}],
	["crystal_golem", "cave", "D", 10, "tank", {"kind": "shield", "power": 600, "duration": 5.0},
		{"body": "golem", "skin": "#8a8fb5", "accent": "#c4a8ff", "crystals": "#c4a8ff", "eyes": "glow"}],
	["basilisk", "cave", "S", 12, "fighter", {"kind": "stun", "power": 300, "status": "petrify", "duration": 2.0, "radius": 1},
		{"body": "quad", "skin": "#6fa8a0", "accent": "#c4a8ff", "crystals": "#a0e0ff", "tail": "long", "eyes": "glow"}],
	["hydra", "cave", "C", 14, "caster", {"kind": "bolt", "power": 480, "status": "poison", "duration": 4.0, "radius": 3},
		{"body": "serpent", "skin": "#6aa87a", "accent": "#c8e88a", "heads": 3, "eyes": "big"}],
	# ── 늪 · 리자드 ──
	["skink", "swamp", "D", 2, "ranged", {"kind": "bolt", "power": 160, "status": "slow", "duration": 3.0},
		{"body": "bean", "skin": "#f0a05a", "accent": "#3aa0a0", "ears": "fin", "tail": "short", "weapon": "spear", "eyes": "big"}],
	["turtle", "swamp", "C", 4, "tank", {"kind": "shield", "power": 380, "duration": 4.0},
		{"body": "quad", "skin": "#7aa86a", "accent": "#8a6a4a", "shell": true, "eyes": "sleepy"}],
	["lizardman", "swamp", "S", 5, "fighter", {"kind": "strike", "power": 2.2, "status": "slow", "duration": 3.0},
		{"body": "bean", "skin": "#5ab07a", "accent": "#e0c060", "ears": "fin", "tail": "short", "weapon": "spear", "eyes": "dot"}],
	["crocodile", "swamp", "H", 7, "tank", {"kind": "heal", "power": 0.15},
		{"body": "quad", "skin": "#6a9a5a", "accent": "#f4e3a6", "tail": "long", "eyes": "big"}],
	["slann", "swamp", "D", 8, "caster", {"kind": "cleave", "power": 340, "radius": 2},
		{"body": "bean", "skin": "#f0b04a", "accent": "#a070e0", "ears": "fin", "tail": "long", "hat": "crown", "weapon": "staff", "eyes": "sleepy"}],
	["saurus", "swamp", "H", 10, "fighter", {"kind": "cleave", "power": 2.2, "radius": 1},
		{"body": "bean", "skin": "#4a90b0", "accent": "#e0c060", "ears": "fin", "tail": "long", "weapon": "club", "eyes": "angry"}],
	["kroxigor", "swamp", "C", 11, "tank", {"kind": "stun", "power": 250, "duration": 1.5, "radius": 1},
		{"body": "golem", "skin": "#3f8a68", "accent": "#d9a55a", "ears": "fin", "tail": "long", "spikes": true, "weapon": "chakram", "eyes": "angry"}],
	["lizard_king", "swamp", "S", 13, "fighter", {"kind": "strike", "power": 4.5},
		{"body": "bean", "skin": "#3a8a8a", "accent": "#ffd35c", "ears": "fin", "tail": "long", "hat": "crown", "weapon": "sword", "eyes": "glow"}],
]

const WILD_ID := "wild_bot"

# ───────────────────────── 시즌 2: 전설 4마리 + 두 번째 조커 '이레' ─────────────────────────
# season2 가 켜져야 게임에 나온다(웹: ?s2=1, 개발: --s2=1 또는 S2=1). 기획: tactics/docs/lore/10_seasons.md
# 전설은 진영(땅) 시너지가 없고 문양 시너지만 받는다. 코스트는 숫자대로(J·Q 4, K·A 5).
const IRRY_ID := "irry"
const LEGEND_IDS := ["shushu", "mirage", "moa", "hana"]
const RAW_LEGENDS := [
	["shushu", "legend", "S", 11, "assassin", {"kind": "ambush", "power": 2.4, "status": "stun", "duration": 0.8},
		{"body": "legend", "sculpt": "shushu", "skin": "#fbfbff", "accent": "#3b4a6b", "eyes": "big"}],
	["mirage", "legend", "D", 12, "caster", {"kind": "mirror", "power": 250, "status": "dazzle", "duration": 2.5, "radius": 3},
		{"body": "legend", "sculpt": "mirage", "skin": "#2fa6c8", "accent": "#ffc94a", "eyes": "big"}],
	["moa", "legend", "C", 13, "tank", {"kind": "hoard", "power": 520, "duration": 5.0, "radius": 1},
		{"body": "legend", "sculpt": "moa", "skin": "#dc8a48", "accent": "#2f9e6e", "eyes": "big"}],
	["hana", "legend", "H", 14, "fighter", {"kind": "cleave", "power": 2.4, "status": "burn", "duration": 3.0, "radius": 1},
		{"body": "legend", "sculpt": "hana", "skin": "#ffd3df", "accent": "#e2475f", "eyes": "big"}],
]
const HANA_REBIRTH := 0.4 # 하나: 한 판에 한 번, 쓰러지면 이 체력 비율로 다시 일어선다
var season2 := false
## 시즌 2를 모두에게 열지. 열 때 true 로 (개발 빌드 "dev" 에서는 늘 켜짐, --s2=0 으로 끌 수 있음)
const SEASON2_OPEN := false

## 시즌 2 켜고 끄기 (유닛 표를 다시 만든다)
func set_season2(on: bool) -> void:
	if on == season2:
		return
	season2 = on
	rebuild_units()

# ───────────────────────── 시즌 3: 용암 지대 Cinder Forge ─────────────────────────
# season3 가 켜져야 게임에 나온다(웹: ?s3=1, 개발: --s3=1). 개발 빌드("dev")에서는 늘 켜짐(--s3=0 으로 끔). 기획: tactics/docs/lore/12_cinder_forge.md
# 진영 시너지 '단조': 용암 유닛이 처음 체력 절반 아래가 되면 4초 동안 방어력·마법 저항·공격 속도 +20/35/60%
const RAW_LAVA := [
	["ember_newt", "lava", "C", 3, "fighter", {"kind": "strike", "power": 1.8, "status": "burn", "duration": 3.0},
		{"body": "lava", "sculpt": "ember_newt", "pal": 1, "skin": "#c86a5a", "accent": "#ffb347", "eyes": "big"}],
	["soot_puff", "lava", "D", 4, "ranged", {"kind": "bolt", "power": 170, "status": "burn", "duration": 3.0},
		{"body": "lava", "sculpt": "soot_puff", "pal": 0, "skin": "#4a4458", "accent": "#ff8a3d", "eyes": "glow"}],
	["bellows_toad", "lava", "H", 6, "tank", {"kind": "bellows", "power": 0.12, "radius": 1},
		{"body": "lava", "sculpt": "bellows_toad", "pal": 1, "skin": "#6e6080", "accent": "#ffb347", "eyes": "sleepy"}],
	["magma_crab", "lava", "S", 7, "assassin", {"kind": "leap", "power": 2.2, "status": "burn", "duration": 3.0},
		{"body": "lava", "sculpt": "magma_crab", "pal": 1, "skin": "#5e5870", "accent": "#ff6a3a", "eyes": "dot"}],
	["anvil_tortoise", "lava", "H", 8, "tank", {"kind": "stun", "power": 170, "duration": 1.0, "radius": 1},
		{"body": "lava", "sculpt": "anvil_tortoise", "pal": 1, "skin": "#6e6a7c", "accent": "#ff8a3d", "eyes": "sleepy"}],
	["cinder_fox", "lava", "S", 9, "fighter", {"kind": "cleave", "power": 2.0, "status": "burn", "duration": 3.0, "radius": 1},
		{"body": "lava", "sculpt": "cinder_fox", "pal": 1, "skin": "#5e5870", "accent": "#ffb347", "eyes": "big"}],
	["crucible", "lava", "C", 12, "caster", {"kind": "cleave", "power": 345, "status": "slow", "duration": 2.0, "radius": 2},
		{"body": "lava", "sculpt": "crucible", "pal": 1, "skin": "#6e6a7c", "accent": "#ffc94d", "eyes": "big"}],
	["forge_master", "lava", "D", 14, "fighter", {"kind": "mint", "power": 5.0, "status": "stun", "duration": 1.5},
		{"body": "lava", "sculpt": "forge_master", "pal": 1, "skin": "#5e5870", "accent": "#ffb347", "eyes": "glow"}],
]
const LAVA_TRAIT := {"id": "lava", "kind": "sector", "color": "#ff6a3a", "icon": "land_lava"}
var season3 := false
## 시즌 3을 모두에게 열지. 열 때 true 로 (개발 빌드 "dev" 에서는 늘 켜짐, --s3=0 으로 끌 수 있음)
const SEASON3_OPEN := false

## 시즌 3 켜고 끄기 (유닛 표 + 특성 목록에 용암 지대를 넣고 뺀다)
func set_season3(on: bool) -> void:
	if on == season3:
		return
	season3 = on
	TRAITS = TRAITS.filter(func(t): return t.id != "lava")
	if on:
		var lt: Dictionary = LAVA_TRAIT.duplicate()
		lt.color = PALETTE[colorblind].trait.lava
		TRAITS.append(lt)
	rebuild_units()

## 지금 열린 땅들 (시즌 3이면 용암 지대 포함). 섬·스테이지 배정 등은 그대로 SECTORS(다섯 땅)를 쓴다
func lands() -> Array:
	return SECTORS + (["lava"] if season3 else [])

## 땅 바깥 무리(전설·조커)의 표시용 정의 — trait_def 가 이걸로 대신 답한다(시너지 계산에는 안 쓰임)
const EXTRA_LANDS := {
	"legend": {"id": "legend", "kind": "sector", "color": "#e0a020", "icon": "land_legend"},
	"joker": {"id": "joker", "kind": "sector", "color": "#a35cff", "icon": "land_joker"},
}

var units: Array = []          # 일반 유닛 40종 (Dictionary)
var all_units: Array = []      # + 와일드 봇
var unit_map: Dictionary = {}

func _init() -> void:
	rebuild_units()

func _ready() -> void:
	apply_palette(bool(Settings.get_v("colorblind")))
	Settings.changed.connect(func(): apply_palette(bool(Settings.get_v("colorblind"))))

## 색약 모드 켜고 끄기: 무늬·비용·특성 색을 통째로 바꿔 끼운다 (TRAITS 사전은 제자리에서 고침 → 참조하던 곳도 같이 바뀜)
func apply_palette(cb: bool) -> void:
	if cb == colorblind and SUIT_COLOR == PALETTE[cb].suit:
		return
	colorblind = cb
	var pal: Dictionary = PALETTE[cb]
	SUIT_COLOR = (pal.suit as Dictionary).duplicate()
	COST_COLOR = (pal.cost as Dictionary).duplicate()
	for t in TRAITS:
		t.color = pal.trait[t.id]
	TexCache.refresh_cards()

## 유닛 표 다시 만들기(배율을 바꾼 뒤 밸런스 실험에서 호출)
func rebuild_units() -> void:
	units = []
	var raws: Array = RAW_UNITS + (RAW_LEGENDS if season2 else []) + (RAW_LAVA if season3 else [])
	for raw in raws:
		var rank: int = raw[3]
		var cost := cost_by_rank(rank)
		var role: String = raw[4]
		var b: Dictionary = ROLE_BASE[role]
		var m: float = COST_MULT[cost]
		var model: Dictionary = (raw[6] as Dictionary).duplicate()
		if not model.has("scale"):
			model["scale"] = 0.92 + cost * 0.06
		# 사거리 등급: 근접 1(탱커·암살자) / 중거리 2(전사, 4코스트 이상 큰 탱커) / 원거리 3(마법사)·4(원거리)
		var rng_: int = 2 if role == "tank" and cost >= 4 else b.range
		var d := {
			"id": raw[0], "sector": raw[1], "suit": raw[2], "rank": rank, "cost": cost, "role": role,
			"hp": roundf(b.hp * m), "ad": roundf(b.ad * m), "as": b["as"], "range": rng_,
			"armor": b.armor, "mr": b.mr, "mana": b.mana, "start_mana": b.start_mana,
			"ability": raw[5], "model": model,
		}
		units.append(d)
	var wild := {
		"id": WILD_ID, "sector": "joker", "suit": "W", "rank": 0, "cost": 3, "role": "caster",
		"hp": roundf(580.0 / 1.32 * COST_MULT[3]), "ad": roundf(48.0 / 1.32 * COST_MULT[3]), "as": 0.7, "range": 3, "armor": 22, "mr": 25, "mana": 60, "start_mana": 30,
		"ability": {"kind": "heal", "power": 0.25},
		"model": {"body": "bot", "skin": "#f4f1ff", "accent": "#ff5fa2", "eyes": "glow", "scale": 1.0},
	}
	all_units = units.duplicate()
	all_units.append(wild)
	if season2:
		# 이레: 빈칸만 메우는 조커 — 족보에서 이미 있는 숫자는 될 수 없다(짝을 못 만든다). 스킬 '접기'
		all_units.append({
			"id": IRRY_ID, "sector": "joker", "suit": "W", "rank": 0, "cost": 3, "role": "caster", "gap": true,
			"hp": roundf(560.0 / 1.32 * COST_MULT[3]), "ad": roundf(44.0 / 1.32 * COST_MULT[3]), "as": 0.65, "range": 3, "armor": 20, "mr": 30, "mana": 55, "start_mana": 25,
			"ability": {"kind": "fold", "power": 0.14, "duration": 1.2},
			"model": {"body": "legend", "sculpt": "irry", "skin": "#fbf6ea", "accent": "#a35cff", "eyes": "big", "scale": 1.12},
		})
	unit_map = {}
	for d in all_units:
		unit_map[d.id] = d

func unit(id: String) -> Dictionary:
	return unit_map[id]

func unit_name(id: String) -> String:
	return tr("UNIT_" + id)

# ───────────────────────── 시너지 ─────────────────────────
# id, kind, color, icon
var TRAITS := [
	{"id": "S", "kind": "suit", "color": "#3b4a6b", "icon": "♠"},
	{"id": "H", "kind": "suit", "color": "#e2475f", "icon": "♥"},
	{"id": "D", "kind": "suit", "color": "#ff8a3d", "icon": "♦"},
	{"id": "C", "kind": "suit", "color": "#2f9e6e", "icon": "♣"},
	{"id": "meadow", "kind": "sector", "color": "#6cc04a", "icon": "land_meadow"},
	{"id": "desert", "kind": "sector", "color": "#e0a03a", "icon": "land_desert"},
	{"id": "forest", "kind": "sector", "color": "#7a9a4a", "icon": "land_forest"},
	{"id": "cave", "kind": "sector", "color": "#8a7ae0", "icon": "land_cave"},
	{"id": "swamp", "kind": "sector", "color": "#3aa0a0", "icon": "land_swamp"},
]
const TRAIT_THRESHOLDS := [2, 4, 6]
const TRAIT_VALUES := {
	"S": {"ad": [0, 0.1, 0.2, 0.32], "crit": [0, 0.05, 0.1, 0.18]},
	"H": {"hp": [0, 110, 200, 340], "regen": [0, 0.005, 0.008, 0.012]},
	"D": {"ap": [0, 0.1, 0.22, 0.4], "mana_regen": [0, 1, 2, 3]},
	"C": {"def": [0, 18, 32, 50]},
	# 진영: 고유 효과 + 진영 유닛 체력·공격력 공통 보너스(stat)
	"meadow": {"chance": [0, 0.25, 0.45, 0.75], "stat": [0, 0.06, 0.11, 0.24]},
	"desert": {"chance": [0, 0.25, 0.45, 0.75], "power": [0, 0.01, 0.01, 0.017], "stat": [0, 0.06, 0.11, 0.24]},
	"forest": {"lifesteal": [0, 0.22, 0.38, 0.55], "stat": [0, 0.06, 0.11, 0.24]},
	"cave": {"chance": [0, 0.3, 0.5, 0.7], "stat": [0, 0.06, 0.11, 0.24]},
	"swamp": {"slow": [0, 0.18, 0.3, 0.45], "stat": [0, 0.06, 0.11, 0.24]},
	"lava": {"temper": [0, 0.2, 0.35, 0.6], "stat": [0, 0.06, 0.11, 0.24]},
}

func trait_def(id: String) -> Dictionary:
	for t in TRAITS:
		if t.id == id:
			return t
	return EXTRA_LANDS.get(id, {})

# ───────────────────────── 족보 ─────────────────────────
const HAND_ORDER := ["HIGH_CARD", "ONE_PAIR", "TWO_PAIR", "THREE_KIND", "STRAIGHT", "FLUSH", "FULL_HOUSE", "FOUR_KIND", "STRAIGHT_FLUSH", "ROYAL_FLUSH"]
# 족보 = 가장 큰 힘: 높은 족보일수록 항상 더 세다(패턴 교란 증강이 확실히 이득이 되도록).
# 족보에 든 카드는 전부, 나머지 유닛도 HAND_TEAM_SHARE 만큼 받는다.
const HAND_TEAM_SHARE := 0.75
const HAND_BONUS := {
	"HIGH_CARD": {"hp": 0.14, "ad": 0.16, "as": 0.0, "start_mana": 0, "color": "#9aa5b8"},
	"ONE_PAIR": {"hp": 0.21, "ad": 0.2, "as": 0.1, "start_mana": 0, "color": "#7ad1a8"},
	"TWO_PAIR": {"hp": 0.25, "ad": 0.24, "as": 0.1, "start_mana": 0, "color": "#5ac8e0"},
	"THREE_KIND": {"hp": 0.25, "ad": 0.4, "as": 0.15, "start_mana": 0, "color": "#5a9bff"},
	"STRAIGHT": {"hp": 0.32, "ad": 0.32, "as": 0.2, "start_mana": 30, "color": "#8a7aff"},
	"FLUSH": {"hp": 0.4, "ad": 0.4, "as": 0.05, "start_mana": 0, "color": "#c157ff"},
	"FULL_HOUSE": {"hp": 0.5, "ad": 0.45, "as": 0.1, "start_mana": 0, "color": "#ff5fa2"},
	"FOUR_KIND": {"hp": 0.55, "ad": 0.5, "as": 0.1, "start_mana": 20, "double_cast": true, "color": "#ff7a3d"},
	"STRAIGHT_FLUSH": {"hp": 0.7, "ad": 0.65, "as": 0.3, "start_mana": 40, "color": "#ffb21e"},
	"ROYAL_FLUSH": {"hp": 0.95, "ad": 0.9, "as": 0.4, "start_mana": 50, "invuln": 3.0, "color": "#ffe14d"},
}

# ───────────────────────── 증강 / 아이템 ─────────────────────────
const AUGMENTS := [
	{"id": "prepper", "tier": 1},
	{"id": "sharp_cards", "tier": 1},
	{"id": "chip_invest", "tier": 1},
	{"id": "utilization", "tier": 1},
	{"id": "thick_hide", "tier": 1},
	{"id": "quick_hands", "tier": 1},
	{"id": "study_notes", "tier": 1},
	{"id": "mana_tea", "tier": 1},
	{"id": "oneness", "tier": 2},
	{"id": "biorhythm", "tier": 2},
	{"id": "gear", "tier": 2},
	{"id": "dyschromatopsia", "tier": 2},
	{"id": "bottom_deal", "tier": 2},
	{"id": "prob_warp", "tier": 2},
	{"id": "vampire_chip", "tier": 2},
	{"id": "magnifier", "tier": 2},
	{"id": "phase_shift", "tier": 3},
	{"id": "pattern_jam", "tier": 3},
	{"id": "overload", "tier": 3},
	{"id": "unstable_sync", "tier": 3},
	{"id": "royal_seal", "tier": 3},
	{"id": "treasure_chest", "tier": 3},
	{"id": "opening_guard", "tier": 3},
	{"id": "full_deck", "tier": 3},
]
## 스테이지별 은총 등급 (2-1 실버, 3-2 골드, 4-2 프리즘)
static func aug_tier_for(stage: int) -> int:
	return 1 if stage <= 2 else (2 if stage == 3 else 3)

## 은총 셋 고르기: 그 등급에서 skip(이미 가진 것·방금 본 것)을 빼고 셋. 모자라면 다른 등급으로 채운다
static func augment_offer(skip: Array, tier: int, rng: Rng) -> Array:
	var a: Array = rng.shuffle(AUGMENTS.filter(func(x): return x.tier == tier and not x.id in skip))
	var b: Array = rng.shuffle(AUGMENTS.filter(func(x): return x.tier != tier and not x.id in skip))
	return (a + b).slice(0, 3).map(func(x): return x.id)

## 고를 때 한 번 받는 것 (칩·경험치·와일드 봇). Game._gain_augment 가 쓴다
const AUG_ON_GAIN := {
	"chip_invest": {"gold": 12}, "treasure_chest": {"gold": 30}, "study_notes": {"xp": 8}, "bottom_deal": {"wild": 1},
}
## 아이템: 같은 아이템(같은 단계) 두 개가 모이면 한 단계 위로 합쳐진다. id = "dagger"(1단계) / "dagger@2" / "dagger@3"
const ITEM_MAX_TIER := 3
const ITEM_TIER_MULT := [0.0, 1.0, 2.2, 4.5] # 단계별 능력치 배율 (두 개를 합치면 따로 끼는 것보다 조금 더 세고 칸도 아낀다)
const ITEMS := [
	{"id": "dagger", "color": "#ff6b7a", "stats": {"ad": 0.15}},
	{"id": "staff", "color": "#b07cff", "stats": {"ap": 0.2}},
	{"id": "vest", "color": "#f0a05a", "stats": {"armor": 25}},
	{"id": "cloak", "color": "#6f86ff", "stats": {"mr": 25}},
	{"id": "belt", "color": "#3fbf7f", "stats": {"hp": 180}},
	{"id": "feather", "color": "#4fd1b0", "stats": {"as": 0.15}},
	{"id": "tear", "color": "#3aa8ff", "stats": {"mana": 15}},
	{"id": "coin", "color": "#ffb21e", "stats": {"crit": 0.15}},
]
const PCT_STATS := ["ad", "ap", "as", "crit"]
var _item_cache := {}

static func item_base(id: String) -> String:
	return id.get_slice("@", 0)

static func item_tier(id: String) -> int:
	return clampi(int(id.get_slice("@", 1)), 1, ITEM_MAX_TIER) if "@" in id else 1

static func item_id(base: String, tier: int) -> String:
	return base if tier <= 1 else "%s@%d" % [base, tier]

## 단계가 반영된 아이템 정의: {id, base, tier, color, stats}
func item_def(id: String) -> Dictionary:
	if _item_cache.has(id):
		return _item_cache[id]
	var base := item_base(id)
	var tier := item_tier(id)
	for it in ITEMS:
		if it.id == base:
			var d: Dictionary = it.duplicate(true)
			d.id = id
			d.base = base
			d.tier = tier
			for k in d.stats:
				d.stats[k] = d.stats[k] * ITEM_TIER_MULT[tier]
			_item_cache[id] = d
			return d
	return {}

## 표시 이름: "고블린 단검", 2단계 "고블린 단검+", 3단계 "고블린 단검++"
func item_name(id: String) -> String:
	return tr("ITEM_" + item_base(id)) + "+".repeat(item_tier(id) - 1)

## 효과 설명(단계 반영 수치)
func item_desc(id: String) -> String:
	var d := item_def(id)
	if d.is_empty():
		return ""
	var k: String = d.stats.keys()[0]
	var v: float = d.stats[k]
	return tr("ITEM_" + d.base + "_DESC") % int(round(v * 100.0 if k in PCT_STATS else v))

func augment_def(id: String) -> Dictionary:
	for a in AUGMENTS:
		if a.id == id:
			return a
	return {}

# ───────────────────────── 경제 ─────────────────────────
const MAX_LEVEL := 9
const XP_TO_NEXT := [0, 2, 2, 6, 10, 20, 36, 56, 80, 0]
# 레벨별 상점 확률(1~5코). 고코스트가 판이 끝나기 전에 충분히 보이도록 앞당김
const SHOP_ODDS := [
	[], [1, 0, 0, 0, 0], [1, 0, 0, 0, 0], [0.75, 0.25, 0, 0, 0], [0.5, 0.33, 0.17, 0, 0], [0.38, 0.35, 0.22, 0.05, 0],
	[0.25, 0.35, 0.28, 0.1, 0.02], [0.16, 0.26, 0.32, 0.2, 0.06], [0.12, 0.2, 0.3, 0.27, 0.11],
	# 9레벨부터는 4·5코가 조금씩만 늘어난다: 높은 레벨에서도 골드를 들여 새로고침해야 원하는 고코스트를 모은다
	[0.13, 0.19, 0.28, 0.26, 0.14],
	# 10~13레벨은 엔드리스 딜에서만 (13 넘게 올리면 13레벨 확률 그대로)
	[0.12, 0.18, 0.28, 0.27, 0.15], [0.11, 0.17, 0.28, 0.28, 0.16], [0.1, 0.16, 0.28, 0.29, 0.17], [0.1, 0.15, 0.28, 0.29, 0.18],
]

static func shop_odds(level: int) -> Array:
	return SHOP_ODDS[clampi(level, 1, SHOP_ODDS.size() - 1)]

## 다음 레벨까지 경험치 (9레벨 위는 엔드리스 딜에서만: 104, 128, 152 …)
static func xp_need(level: int) -> int:
	if level < 9:
		return XP_TO_NEXT[level]
	return 80 + 24 * (level - 8)
const POOL_SIZE := [0, 14, 12, 10, 8, 6] # 2개 합성이라 풀을 줄여 3성이 너무 흔하지 않게
const LEGEND_POOL := {4: 6, 5: 4} # 전설은 하나뿐인 존재라 같은 코스트보다 2장 적게 (5코 전설 3성 = 4장 독점)

## 상점 풀에 넣을 장수
func pool_size(d: Dictionary) -> int:
	if d.sector == "legend":
		return int(LEGEND_POOL.get(int(d.cost), POOL_SIZE[d.cost]))
	return POOL_SIZE[d.cost]
const REROLL_COST := 2
var OWNED3_ODDS := 1.5 # 3성 이상 가진 유닛이 상점에 나올 가중치 (1 = 보정 없음, econ_sim 실험용)
var MERGE_GOLD := 1 # 합성 1번마다 다음 라운드에 주는 골드 (econ_sim 실험용으로 var)
var JOKER_SUB_MAX_COST := 3 # 조커 '합성 대체'로 바꿀 수 있는 최대 코스트(조커 값 3골드 → 판매로 이득을 못 보게)
const XP_COST := 4
const BENCH_SIZE := 9
const BOARD_COLS := 7
const BOARD_ROWS := 4
const STAGE_DAMAGE := [0, 0, 2, 5, 8, 10, 12, 17, 150] # 마지막 칸(8스테이지~)은 판을 끝내는 큰 피해: 시작 체력 × 1.5 로 바꿔 쓴다

# ───────────────────────── 그랜드 테이블 모드 ─────────────────────────
# classic 기본 / long 롱 테이블(체력 200) / crown 트리플 크라운(왕관 3개 먼저) / endless 엔드리스 딜(혼자, 끝없는 스테이지)
const VARIANTS := {
	"classic": {"hp": 100, "icon": "card"},
	"long": {"hp": 200, "icon": "candle"},
	"crown": {"hp": 100, "icon": "crown", "crowns": 2, "sets": 3},
	"endless": {"hp": 100, "icon": "infinity", "solo": true, "lives": 3, "cap": 12},
}
const ONLINE_VARIANTS := ["classic", "long", "crown"]

static func variant_hp(v: String) -> int:
	return int(VARIANTS.get(v, VARIANTS.classic).hp)

# ───────────────────────── 라운드 ─────────────────────────
static func round_info(stage: int, round: int) -> Dictionary:
	if stage == 1:
		return {"stage": stage, "round": round, "kind": "draft" if round == 1 else "creep", "augment": false}
	var kind := "pvp"
	if round == 4: kind = "draft"
	elif round == 7: kind = "boss"
	var aug := (stage == 2 and round == 1) or (stage == 3 and round == 2) or (stage == 4 and round == 2)
	return {"stage": stage, "round": round, "kind": kind, "augment": aug}

static func rounds_in_stage(stage: int) -> int:
	return 4 if stage == 1 else 7

static func next_round(stage: int, round: int) -> Vector2i:
	if round >= rounds_in_stage(stage):
		return Vector2i(stage + 1, 1)
	return Vector2i(stage, round + 1)

# ───────────────────────── 섹터 보스 ─────────────────────────
# power: 보스 팀 체력·공격력 배율 — 시뮬레이션(econ_sim)으로 보스별 승률 ≈ 50% 에 맞춤
var BOSSES := [
	{"stage": 2, "unit": "goblin_lord", "power": 0.68, "sector": "meadow", "rule": "BAN_SUIT", "minions": ["goblin", "goblin_archer", "hobgoblin", "goblin"]},
	{"stage": 3, "unit": "sphinx", "power": 1.1, "sector": "desert", "rule": "BLIND_HAND", "minions": ["mummy", "sand_snake", "scorpion", "vulture", "sand_golem"]},
	{"stage": 4, "unit": "orc_lord", "power": 0.8, "sector": "forest", "rule": "BERSERK", "minions": ["orc_savage", "orc_warrior", "orc_shaman", "half_orc", "orc_assassin"]},
	{"stage": 5, "unit": "hydra", "power": 0.97, "sector": "cave", "rule": "ECHO", "minions": ["crystal_golem", "wraith", "basilisk", "spider", "cave_bear", "bat"]},
	{"stage": 6, "unit": "lizard_king", "power": 0.95, "sector": "swamp", "rule": "MUD", "minions": ["kroxigor", "slann", "saurus", "crocodile", "lizardman", "skink"]},
]

func boss_for_stage(stage: int) -> Dictionary:
	for b in BOSSES:
		if b.stage == stage:
			return b
	return BOSSES[BOSSES.size() - 1]

# ───────────────────────── 섹터 표시 ─────────────────────────
const SECTOR_INFO := {
	"meadow": {"color": "#7ccf5a", "ground": "#afd68a", "sky": "#bfe8ff", "accent": "#ffe08a"},
	"desert": {"color": "#f0c070", "ground": "#f6d89a", "sky": "#ffe2c4", "accent": "#ff9f5a"},
	"forest": {"color": "#5aa060", "ground": "#8cc47a", "sky": "#cdeccf", "accent": "#d9f08a"},
	"cave": {"color": "#8a7ae0", "ground": "#b6a8e8", "sky": "#d8d0ff", "accent": "#9fe8ff"},
	"swamp": {"color": "#3aa0a0", "ground": "#88c8b0", "sky": "#c8f0e8", "accent": "#d0f070"},
	"lava": {"color": "#ff6a3a", "ground": "#c9a08a", "sky": "#ffd9c4", "accent": "#ffb347"},
}

## 보드(큰 판 + 칸 + 벤치) 색. 지역 바닥과 어울리게 지역별로 덮어쓴다.
const BOARD_DEFAULT := {
	"plate": "#f4ecdf",
	"mine": ["#fffaf0", "#fbefdc"], "mine_side": "#e2c9a2",
	"foe": ["#efe6ff", "#e6dcfb"], "foe_side": "#cbbbe8",
	"bench": "#d9b48a", "bench_slot": "#f1dabd",
}
const BOARD_BY_SECTOR := {
	# 초원: 밝은 자작나무 마루 + 따뜻한 나무 판, 상대 칸은 들꽃 연보라
	"meadow": {
		"plate": "#cfb08a",
		"mine": ["#f5ead2", "#ecdfc2"], "mine_side": "#b4936a",
		"foe": ["#e8e0f0", "#ddd3ea"], "foe_side": "#ab9cc0",
		"bench": "#b8946a", "bench_slot": "#ddc7a7",
	},
	# 숲: 짙은 나무껍질 판 + 나무 마루, 상대 칸은 이끼
	"forest": {
		"plate": "#a8916c",
		"mine": ["#e8dec4", "#ddd1b4"], "mine_side": "#8a6e4c",
		"foe": ["#d3dfc4", "#c6d4b5"], "foe_side": "#7d9470",
		"bench": "#937756", "bench_slot": "#c5b395",
	},
	# 동굴: 보랏빛 석판 + 옅은 돌, 상대 칸은 수정빛 하늘색
	"cave": {
		"plate": "#a59ec6",
		"mine": ["#eeeaf6", "#e2dcf0"], "mine_side": "#9a90bd",
		"foe": ["#d4e6ef", "#c6dce8"], "foe_side": "#88a8bb",
		"bench": "#8f87ad", "bench_slot": "#c6c0d8",
	},
	# 늪: 젖은 청록 돌판 + 이끼 낀 돌, 상대 칸은 마른 유목
	"swamp": {
		"plate": "#82a99a",
		"mine": ["#e6efe0", "#d9e6d2"], "mine_side": "#86a292",
		"foe": ["#eadfcf", "#dfd2bf"], "foe_side": "#a8937a",
		"bench": "#6f9385", "bench_slot": "#b6cabb",
	},
	# 사막: 흰 판 대신 사암 판, 내 칸은 밝은 모래돌, 상대 칸은 붉은 사암
	"desert": {
		"plate": "#d4b991",
		"mine": ["#efe3c9", "#e6d6b6"], "mine_side": "#b3946c",
		"foe": ["#e4cbb8", "#dbbea8"], "foe_side": "#a9866f",
		"bench": "#b39068", "bench_slot": "#d6bf9c",
	},
	# 용암 지대(S3): 식은 현무암 판 + 잿빛 벽돌, 상대 칸은 쇳빛 모루
	"lava": {
		"plate": "#9a7268",
		"mine": ["#f6e6dc", "#ecd6ca"], "mine_side": "#a87a6a",
		"foe": ["#e6dde6", "#d9cfda"], "foe_side": "#9a8a9c",
		"bench": "#86605a", "bench_slot": "#ceaa9e",
	},
}

static func board_palette(sector: String) -> Dictionary:
	var pal := BOARD_DEFAULT.duplicate()
	pal.merge(BOARD_BY_SECTOR.get(sector, {}), true)
	return pal

static func sector_for_stage(stage: int) -> String:
	if stage <= 2: return "meadow"
	if stage == 3: return "desert"
	if stage == 4: return "forest"
	if stage == 5: return "cave"
	return "swamp"

# 라이벌 7명 (이름은 번역 키 RIVAL_<n>)
const RIVALS := [
	{"key": "RIVAL_1", "icon": "face_fox", "color": "#ff8a3d"},
	{"key": "RIVAL_2", "icon": "face_rabbit", "color": "#e2475f"},
	{"key": "RIVAL_3", "icon": "face_bear", "color": "#b5835a"},
	{"key": "RIVAL_4", "icon": "face_frog", "color": "#3fbf7f"},
	{"key": "RIVAL_5", "icon": "face_unicorn", "color": "#c157ff"},
	{"key": "RIVAL_6", "icon": "face_penguin", "color": "#3a9bff"},
	{"key": "RIVAL_7", "icon": "face_cat", "color": "#ffb21e"},
]
