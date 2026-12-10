# 유닛별 스킬 연출: 몸동작(UnitView.cast) + 이펙트(Fx) + 소리를 한 묶음으로.
# 유닛마다 시안 A/B/C 를 두고 게임은 PICK(없으면 A)을 쓴다. 시안 비교는 scenes/skill_sheet.tscn.
# 스킨을 입었으면 그 위에 스킨 장식(시즌이면 더 화려하게: 눈송이·박쥐·하트·사탕 + 시즌 소리)을 덧입힌다.
#
# 이펙트 한 단계 = {"op": 종류, "at": "self"|"tgt"|"mid", "y": 높이, "d": 지연(초), ...}
#   toss k 소품 · s 크기 · hide   drop k · s · h      burst c 색들 · n · sp · up · g · sz · sh(ball/cube/flake/coin/card/소품: Fx.PROPS) · toward
#   ring r c · rings n gap r c · slash r w c · beam c w · proj c n sz t(이모지) · spiral c r h · pillars c n r h sh
#   cone c n spread · dome r c · shock r · web r · jaws c s · stars · sparkles c n spread up · poof c
class_name SkillFx
extends RefCounted

## 게임에서 쓸 시안 (유닛 id → 0/1/2). 없으면 0(A)
static var PICK := {
	"goblin": 1, "goblin_archer": 2, "wolf_rider": 0, "hobgoblin": 1, "goblin_shaman": 1, "golden_goblin": 0, "troll": 2, "goblin_lord": 2,
	"mummy": 0, "sand_snake": 2, "vulture": 0, "scorpion": 0, "needle_lizard": 0, "sand_golem": 2, "sphinx": 2, "sand_dragon": 2,
	"orc_kid": 2, "half_orc": 0, "orc_savage": 2, "orc_shaman": 0, "orc_warrior": 0, "orc_assassin": 0, "orc_chieftain": 2, "orc_lord": 0,
	"slime": 0, "bat": 0, "spider": 0, "wraith": 2, "cave_bear": 2, "crystal_golem": 0, "basilisk": 1, "hydra": 0,
	"skink": 0, "turtle": 0, "lizardman": 1, "crocodile": 0, "slann": 2, "saurus": 1, "kroxigor": 0, "lizard_king": 0, "wild_bot": 0,
	"shushu": 0, "mirage": 0, "moa": 0, "hana": 0, "irry": 0,
	"ember_newt": 0, "soot_puff": 0, "bellows_toad": 0, "magma_crab": 0, "anvil_tortoise": 0, "cinder_fox": 0, "crucible": 0, "forge_master": 0,
}
## 시안 비교 화면에서 강제로 고를 때 (-1 = PICK 따름)
static var force_variant := -1

const GREEN := "#6fe08a"
const GOLD := "#ffd35c"

const STYLES := {
	# ───────── 초원 (고블린) ─────────
	"goblin": [
		{"n": "장난감 칼 내려베기", "m": "swing", "snd": [["sk_toy", 0.12]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.6, "w": 1.6, "c": "#ffe08a", "d": 0.22}]},
		{"n": "세 번 콕콕 찌르기", "m": "jab3", "snd": [["sk_poke", 0.1, 1.2], ["sk_poke", 0.35, 1.3], ["sk_toy", 0.6, 1.15]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.45, "r": 0.45, "w": 1.0, "c": "#ffe08a", "d": 0.1},
			{"op": "slash", "at": "tgt", "y": 0.65, "r": 0.45, "w": 1.0, "c": "#ffe08a", "d": 0.35},
			{"op": "slash", "at": "tgt", "y": 0.55, "r": 0.55, "w": 1.3, "c": "#fff3c4", "d": 0.6},
			{"op": "burst", "at": "tgt", "y": 0.55, "c": ["#ffe08a", "#ffffff"], "n": 8, "sz": 0.05, "sp": 2.0, "d": 0.62},
			{"op": "ring", "at": "tgt", "y": 0.55, "r": 0.5, "c": "#ffe08a", "d": 0.62}]},
		{"n": "빙글 칼춤", "m": "spin2", "snd": [["sk_toy", 0.05], ["sk_strike", 0.3]], "fx": [
			{"op": "slash", "at": "self", "y": 0.5, "r": 0.7, "w": 6.2, "c": "#ffe08a", "d": 0.1}]},
	],
	"goblin_archer": [
		{"n": "솔방울 세 발", "m": "aim", "snd": [["sk_pinecone", 0.28]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#a8652e", "n": 3, "sz": 0.12, "d": 0.28},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#a8652e", "#d9b48f"], "n": 10, "sh": "cube", "sz": 0.05, "d": 0.55}]},
		{"n": "하늘로 쏘아 솔방울 비", "m": "flap", "snd": [["sk_pinecone", 0.15], ["sk_pinecone", 0.5, 0.9]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#a8652e", "#d9b48f"], "n": 12, "sh": "cube", "sz": 0.05, "d": 0.95}]},
		{"n": "연사 반동", "m": "aim", "snd": [["shoot", 0.2], ["shoot", 0.3, 1.1], ["shoot", 0.4, 1.2]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#a8652e", "n": 1, "sz": 0.1, "d": 0.2},
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#a8652e", "n": 1, "sz": 0.1, "d": 0.3},
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#a8652e", "n": 1, "sz": 0.1, "d": 0.4}]},
	],
	"wolf_rider": [
		{"n": "늑대 도약 돌진", "m": "leap", "snd": [["sk_gallop", 0.0], ["sk_pound", 0.55]], "fx": [
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#c9a27a", "#e8d2b8"], "n": 8, "sz": 0.08, "up": 1.0, "d": 0.0},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 1.1, "d": 0.55},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.6}]},
		{"n": "흙먼지 질주", "m": "dash", "snd": [["sk_gallop", 0.0]], "fx": [
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#c9a27a"], "n": 14, "sz": 0.1, "up": 0.8, "sp": 1.2, "d": 0.05},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.3}]},
		{"n": "아우~ 울부짖고 돌격", "m": "roar", "snd": [["sk_howl", 0.0], ["sk_pound", 0.7]], "fx": [
			{"op": "rings", "at": "self", "y": 1.0, "n": 3, "gap": 0.12, "r": 0.9, "c": "#e8d2b8"},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 1.0, "d": 0.7}]},
	],
	"hobgoblin": [
		{"n": "냄비뚜껑 쾅 방어", "m": "curl", "snd": [["sk_clang", 0.3]], "fx": [
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#bfe8ff", "d": 0.3},
			{"op": "burst", "at": "self", "y": 0.8, "c": ["#ffffff", "#9aa3b5"], "n": 8, "sz": 0.04, "d": 0.3}]},
		{"n": "쿵쿵 버티기", "m": "stomp", "snd": [["sk_pound", 0.25], ["sk_clang", 0.6]], "fx": [
			{"op": "shock", "at": "self", "y": 0.05, "r": 0.8, "d": 0.25},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#bfe8ff", "d": 0.6}]},
		{"n": "냄비 두드리기", "m": "drum", "snd": [["sk_clang", 0.1], ["sk_clang", 0.3, 1.2], ["sk_clang", 0.5, 0.9]], "fx": [
			{"op": "rings", "at": "self", "y": 0.7, "n": 3, "gap": 0.2, "r": 0.8, "c": "#9aa3b5"},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#bfe8ff", "d": 0.5}]},
	],
	"goblin_shaman": [
		{"n": "버섯 퐁퐁 저주", "m": "wiggle", "snd": [["sk_mushroom", 0.2]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#b07cd8", "#9be36a"], "n": 12, "sz": 0.05, "up": 1.2, "g": 1.0, "d": 0.3}]},
		{"n": "보라 연기 나선", "m": "float", "snd": [["sk_mushroom", 0.1], ["sk_dot", 0.5]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.1, "c": "#b07cd8", "r": 0.55, "h": 1.5},
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#b07cd8", "sz": 0.16, "d": 0.5},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#b07cd8", "#9be36a"], "n": 10, "sz": 0.06, "g": 1.0, "d": 0.75}]},
		{"n": "주문 끄덕끄덕", "m": "nod", "snd": [["sk_riddle", 0.0, 1.3], ["sk_mushroom", 0.45]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.7, "c": "#b07cd8", "w": 0.07, "d": 0.35}]},
	],
	"golden_goblin": [
		{"n": "동전 분수", "m": "bounce", "snd": [["sk_gold", 0.1], ["sk_gold", 0.45, 1.2]], "fx": [
			{"op": "burst", "at": "self", "y": 0.8, "c": ["#ffd35c", "#ffb627"], "n": 14, "sh": "coin", "sz": 0.09, "up": 3.2, "sp": 1.2, "g": 7.0, "life": 1.1},
			{"op": "burst", "at": "self", "y": 0.8, "c": ["#ffe9a0", "#ffd35c"], "n": 10, "sh": "coin", "sz": 0.07, "up": 2.6, "sp": 1.6, "g": 7.0, "life": 1.0, "d": 0.35},
			{"op": "ring", "at": "self", "y": 0.1, "r": 1.0, "c": GOLD, "d": 0.3},
			{"op": "sparkles", "at": "self", "y": 0.6, "c": GOLD, "n": 8, "spread": 0.6, "up": 1.0, "d": 0.6}]},
		{"n": "반짝 회전", "m": "spin2", "snd": [["sk_gold", 0.0]], "fx": [
			{"op": "sparkles", "at": "self", "y": 0.9, "c": GOLD, "n": 12, "spread": 0.7, "up": 1.2}]},
		{"n": "에헴 인사", "m": "nod", "snd": [["sk_gold", 0.2, 0.9]], "fx": [
			{"op": "ring", "at": "self", "y": 0.2, "r": 1.0, "c": GOLD}]},
	],
	"troll": [
		{"n": "꾸벅 낮잠", "m": "nap", "snd": [["sk_snore", 0.15]], "fx": [
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 10, "spread": 0.6, "up": 1.0, "d": 0.5}]},
		{"n": "기지개 쭉", "m": "roar", "snd": [["sk_snore", 0.0, 1.2], ["sk_heal", 0.5]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.1, "c": GREEN, "r": 0.6, "h": 1.3, "d": 0.4}]},
		{"n": "웅크려 쿨쿨 (콧방울)", "m": "curl", "snd": [["sk_snore", 0.1, 0.85], ["sk_boing", 0.95, 1.6]], "fx": [
			{"op": "bubble", "at": "self", "y": 0.75, "fwd": 0.35, "c": "#bfe8ff", "s": 0.24, "life": 1.15},
			{"op": "dome", "at": "self", "y": 0.4, "r": 0.9, "c": "#a8f0b0", "d": 0.3},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 10, "spread": 0.6, "up": 1.0, "d": 0.6}]},
	],
	"goblin_lord": [
		{"n": "왕의 두 바퀴 회전베기", "m": "spin2", "snd": [["sk_royal", 0.0], ["sk_cleave", 0.2]], "fx": [
			{"op": "slash", "at": "self", "y": 0.5, "r": 1.1, "w": 6.2, "c": GOLD, "d": 0.1},
			{"op": "slash", "at": "self", "y": 0.6, "r": 1.4, "w": 6.2, "c": "#d94f5c", "d": 0.3}]},
		{"n": "왕검 내려찍기", "m": "slam", "snd": [["sk_royal", 0.0], ["sk_pound", 0.45]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 1.4, "d": 0.45},
			{"op": "burst", "at": "tgt", "y": 0.2, "c": [GOLD, "#ffffff"], "n": 12, "sz": 0.06, "d": 0.45}]},
		{"n": "도약 회전베기", "m": "leap", "snd": [["sk_royal", 0.0], ["sk_cleave", 0.55]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.5, "r": 1.2, "w": 6.2, "c": GOLD, "d": 0.55},
			{"op": "sparkles", "at": "tgt", "y": 0.6, "c": GOLD, "n": 10, "d": 0.6}]},
	],
	# ───────── 사막 ─────────
	"mummy": [
		{"n": "붕대 칭칭", "m": "wiggle", "snd": [["sk_wrap", 0.05], ["sk_heal", 0.45]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#f2e6c9", "r": 0.55, "h": 1.3, "n": 18, "sz": 0.07},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 8, "d": 0.45}]},
		{"n": "빙그르 다시 감기", "m": "spin2", "snd": [["sk_wrap", 0.0]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#f2e6c9", "r": 0.7, "h": 1.0, "n": 14}]},
		{"n": "움츠려 재생", "m": "curl", "snd": [["sk_heal", 0.25]], "fx": [
			{"op": "ring", "at": "self", "y": 0.2, "r": 0.9, "c": GREEN, "d": 0.3}]},
	],
	"sand_snake": [
		{"n": "똬리 틀고 앙", "m": "coil", "snd": [["sk_hiss", 0.0], ["sk_bite", 0.3]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.45, "d": 0.3},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#9be36a"], "n": 7, "sz": 0.05, "g": 0.5, "up": 0.8, "d": 0.4}]},
		{"n": "쉬익 돌진", "m": "dash", "snd": [["sk_hiss", 0.0, 1.2], ["sk_bite", 0.22]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#9be36a"], "n": 8, "sz": 0.05, "g": 0.5, "d": 0.25}]},
		{"n": "통통 깨물기", "m": "bounce", "snd": [["sk_bite", 0.25], ["sk_bite", 0.55, 1.2]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.35, "d": 0.25},
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.35, "d": 0.55}]},
	],
	"vulture": [
		{"n": "깃털 폭풍", "m": "flap", "snd": [["sk_feather", 0.1], ["sk_bolt", 0.4, 0.8]], "fx": [
			{"op": "burst", "at": "self", "y": 1.0, "c": ["#f4e3c6", "#c9a27a"], "n": 10, "sh": "flake", "sz": 0.08, "up": 1.0, "g": 0.8, "life": 1.2},
			{"op": "proj", "at": "tgt", "y": 0.7, "c": "#f4e3c6", "n": 3, "sz": 0.1, "d": 0.35},
			{"op": "burst", "at": "tgt", "y": 0.8, "c": ["#f4e3c6"], "n": 10, "sh": "flake", "sz": 0.08, "g": 0.6, "d": 0.6}]},
		{"n": "급강하", "m": "leap", "snd": [["sk_feather", 0.0], ["sk_strike", 0.55]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.6, "w": 1.6, "c": "#f4e3c6", "d": 0.5},
			{"op": "burst", "at": "tgt", "y": 0.8, "c": ["#f4e3c6"], "n": 10, "sh": "flake", "sz": 0.08, "g": 0.6, "d": 0.55}]},
		{"n": "깃털 회오리", "m": "spin2", "snd": [["sk_feather", 0.0, 1.2]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.1, "c": "#f4e3c6", "r": 0.7, "h": 1.2},
			{"op": "proj", "at": "tgt", "y": 0.7, "c": "#f4e3c6", "n": 3, "sz": 0.1, "d": 0.3}]},
	],
	"scorpion": [
		{"n": "꼬리 콕", "m": "coil", "snd": [["sk_poke", 0.3]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.9, "r": 0.4, "w": 0.8, "c": "#e0a458", "d": 0.3},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.35}]},
		{"n": "꼬리 휘두르기", "m": "tail_whip", "snd": [["sk_sweep", 0.0], ["sk_poke", 0.35]], "fx": [
			{"op": "slash", "at": "self", "y": 0.4, "r": 0.8, "w": 4.0, "c": "#e0a458", "d": 0.1},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.35}]},
		{"n": "펄쩍 찌르기", "m": "leap", "snd": [["sk_poke", 0.55]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 0.7, "d": 0.55}]},
	],
	"needle_lizard": [
		{"n": "가시 데굴데굴", "m": "roll", "snd": [["sk_spikes", 0.1]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#c98a5a", "#ffe0b0"], "n": 12, "sh": "cube", "sz": 0.05, "sp": 2.5, "d": 0.4},
			{"op": "slash", "at": "tgt", "y": 0.4, "r": 0.6, "w": 6.2, "c": "#c98a5a", "d": 0.4}]},
		{"n": "가시 도약", "m": "leap", "snd": [["sk_spikes", 0.5]], "fx": [
			{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#c98a5a", "n": 7, "r": 0.5, "h": 0.5, "life": 0.7, "d": 0.55}]},
		{"n": "가시 쌩", "m": "dash", "snd": [["sk_spikes", 0.15]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#c98a5a"], "n": 10, "sh": "cube", "sz": 0.05, "toward": true, "d": 0.2}]},
	],
	"sand_golem": [
		{"n": "모래성 쌓기", "m": "stomp", "snd": [["sk_sand", 0.2]], "fx": [
			{"op": "pillars", "at": "self", "y": 0.0, "c": "#e6c88f", "n": 8, "r": 0.75, "h": 0.8, "life": 1.3, "d": 0.2},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.1, "c": "#f6d89a", "d": 0.5}]},
		{"n": "모래 껍질", "m": "curl", "snd": [["sk_sand", 0.1, 0.9]], "fx": [
			{"op": "burst", "at": "self", "y": 0.2, "c": ["#e6c88f", "#f6d89a"], "n": 16, "sh": "cube", "sz": 0.06, "up": 2.0, "sp": 0.6},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.1, "c": "#f6d89a", "d": 0.4}]},
		{"n": "우르르 포효", "m": "roar", "snd": [["sk_roar", 0.0, 0.8], ["sk_sand", 0.4]], "fx": [
			{"op": "pillars", "at": "self", "y": 0.0, "c": "#e6c88f", "n": 6, "r": 0.9, "h": 1.0, "d": 0.3},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.1, "c": "#f6d89a", "d": 0.5}]},
	],
	"sphinx": [
		{"n": "수수께끼 물음표", "m": "nod", "snd": [["sk_riddle", 0.0], ["sk_stun", 0.5]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.9, "c": "#4a7fd1", "w": 0.06, "d": 0.45},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.5}]},
		{"n": "둥실 신탁", "m": "float", "snd": [["sk_riddle", 0.0, 0.9]], "fx": [
			{"op": "rings", "at": "self", "y": 0.3, "n": 3, "gap": 0.18, "r": 1.0, "c": "#4a7fd1"}]},
		{"n": "포효 파동", "m": "roar", "snd": [["sk_roar", 0.0, 1.2], ["sk_stun", 0.5]], "fx": [
			{"op": "rings", "at": "tgt", "y": 0.5, "n": 3, "gap": 0.12, "r": 0.9, "c": GOLD, "d": 0.35},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.5}]},
	],
	"sand_dragon": [
		{"n": "모래 브레스", "m": "coil", "snd": [["sk_breath", 0.2]], "fx": [
			{"op": "cone", "at": "self", "y": 0.8, "c": ["#f0b66a", "#e07a3a", "#ffe08a"], "n": 22, "spread": 0.6, "d": 0.25},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#ff8a3d", "#ffd35c"], "n": 8, "sz": 0.05, "up": 1.5, "g": 1.0, "d": 0.6}]},
		{"n": "날아올라 불어대기", "m": "flap", "snd": [["sk_feather", 0.0, 0.7], ["sk_breath", 0.35]], "fx": [
			{"op": "cone", "at": "self", "y": 1.3, "c": ["#f0b66a", "#e07a3a"], "n": 20, "spread": 0.5, "d": 0.35}]},
		{"n": "포효 후 브레스", "m": "roar", "snd": [["sk_roar", 0.0], ["sk_breath", 0.45]], "fx": [
			{"op": "rings", "at": "self", "y": 1.0, "n": 2, "gap": 0.15, "r": 0.9, "c": "#e07a3a"},
			{"op": "cone", "at": "self", "y": 0.8, "c": ["#f0b66a", "#e07a3a"], "n": 22, "spread": 0.7, "d": 0.5}]},
	],
	# ───────── 숲 (오크) ─────────
	"orc_kid": [
		{"n": "고개 숙여 박치기", "m": "headbutt", "snd": [["sk_bonk", 0.3]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.5, "r": 0.5, "d": 0.3},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.35}]},
		{"n": "통통 박치기", "m": "bounce", "snd": [["sk_bonk", 0.3], ["sk_bonk", 0.6, 1.2]], "fx": [
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.6}]},
		{"n": "돌진 박치기", "m": "dash", "snd": [["sk_bonk", 0.2]], "fx": [
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#c9a27a"], "n": 6, "sz": 0.07, "up": 0.6},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.25}]},
	],
	"half_orc": [
		{"n": "웅크려 버티기", "m": "curl", "snd": [["sk_shield", 0.3], ["sk_pound", 0.25, 1.2]], "fx": [
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#9ab5e0", "d": 0.3},
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#b5a07a"], "n": 8, "sz": 0.07, "up": 0.6, "d": 0.3}]},
		{"n": "으라차 함성", "m": "roar", "snd": [["sk_roar", 0.0, 1.1], ["sk_shield", 0.4]], "fx": [
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#9ab5e0", "d": 0.4}]},
		{"n": "쿵쿵 발 구르기", "m": "stomp", "snd": [["sk_pound", 0.25], ["sk_pound", 0.6, 1.1]], "fx": [
			{"op": "shock", "at": "self", "y": 0.05, "r": 0.8, "d": 0.25},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#9ab5e0", "d": 0.6}]},
	],
	"orc_savage": [
		{"n": "투덜 도끼 내려찍기", "m": "swing", "snd": [["sk_axe", 0.2]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.7, "w": 1.8, "c": "#ff5f6d", "d": 0.22},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff5f6d"], "n": 8, "sz": 0.05, "d": 0.25}]},
		{"n": "포효 후 도끼질", "m": "roar", "snd": [["sk_roar", 0.0, 1.2], ["sk_axe", 0.6]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.7, "w": 1.8, "c": "#ff5f6d", "d": 0.6}]},
		{"n": "돌진 엑스베기", "m": "dash", "snd": [["sk_axe", 0.15], ["sk_axe", 0.3, 1.15]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.5, "r": 0.6, "w": 1.6, "c": "#ff5f6d", "d": 0.15},
			{"op": "slash", "at": "tgt", "y": 0.8, "r": 0.6, "w": 1.6, "c": "#ff5f6d", "d": 0.3}]},
	],
	"orc_shaman": [
		{"n": "전투의 북 둥둥", "m": "drum", "snd": [["sk_drum", 0.0]], "fx": [
			{"op": "rings", "at": "self", "y": 0.2, "n": 4, "gap": 0.18, "r": 1.6, "c": "#ffb21e"},
			{"op": "rings", "at": "self", "y": 0.05, "n": 4, "gap": 0.18, "r": 0.8, "c": "#ff8a3d", "d": 0.09},
			{"op": "sparkles", "at": "self", "y": 0.2, "c": "#ffb21e", "n": 10, "spread": 0.9, "d": 0.5}]},
		{"n": "통통 흥겨운 북", "m": "bounce", "snd": [["sk_drum", 0.0, 1.15]], "fx": [
			{"op": "rings", "at": "self", "y": 0.2, "n": 3, "gap": 0.3, "r": 1.6, "c": "#ffb21e"}]},
		{"n": "주술 춤", "m": "wiggle", "snd": [["sk_rally", 0.0]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#ffb21e", "r": 0.7, "h": 1.4},
			{"op": "ring", "at": "self", "y": 0.2, "r": 1.8, "c": "#ffb21e", "d": 0.5}]},
	],
	"orc_warrior": [
		{"n": "대지 내려찍기", "m": "slam", "snd": [["sk_pound", 0.45]], "fx": [
			{"op": "shock", "at": "self", "y": 0.05, "r": 1.6, "d": 0.45},
			{"op": "burst", "at": "self", "y": 0.1, "c": ["#8a6a4a", "#b5a07a"], "n": 14, "sh": "cube", "sz": 0.07, "sp": 2.2, "d": 0.45}]},
		{"n": "뛰어올라 쾅", "m": "leap", "snd": [["sk_pound", 0.6]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.4, "d": 0.6},
			{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#8a6a4a", "n": 6, "r": 0.7, "h": 0.4, "life": 0.6, "d": 0.6}]},
		{"n": "쿵쿵 지진", "m": "stomp", "snd": [["sk_pound", 0.25], ["sk_pound", 0.6]], "fx": [
			{"op": "shock", "at": "self", "y": 0.05, "r": 1.0, "d": 0.25},
			{"op": "shock", "at": "self", "y": 0.05, "r": 1.5, "d": 0.6}]},
	],
	"orc_assassin": [
		{"n": "그림자 속으로 쏙", "m": "vanish", "snd": [["sk_shadow", 0.0], ["sk_strike", 0.5]], "fx": [
			{"op": "poof", "at": "self", "y": 0.4, "c": "#5a3d7a"},
			{"op": "poof", "at": "tgt", "y": 0.4, "c": "#5a3d7a", "d": 0.45},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.6, "w": 1.6, "c": "#c48aff", "d": 0.5}]},
		{"n": "잔상 대시", "m": "dash", "snd": [["sk_shadow", 0.0, 1.2]], "fx": [
			{"op": "poof", "at": "self", "y": 0.4, "c": "#5a3d7a"},
			{"op": "poof", "at": "mid", "y": 0.4, "c": "#5a3d7a", "d": 0.1},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.6, "w": 1.6, "c": "#c48aff", "d": 0.2}]},
		{"n": "그림자 도약", "m": "leap", "snd": [["sk_shadow", 0.0], ["sk_strike", 0.55]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.7, "w": 2.0, "c": "#c48aff", "d": 0.55}]},
	],
	"orc_chieftain": [
		{"n": "족장의 함성", "m": "roar", "snd": [["sk_roar", 0.0, 0.85], ["sk_shield", 0.45]], "fx": [
			{"op": "rings", "at": "self", "y": 1.1, "n": 4, "gap": 0.12, "r": 1.3, "c": "#d9a441"},
			{"op": "dome", "at": "self", "y": 0.5, "r": 1.3, "c": "#ffe08a", "d": 0.45}]},
		{"n": "쿵쿵 위엄", "m": "stomp", "snd": [["sk_pound", 0.25, 0.8], ["sk_pound", 0.6, 0.8]], "fx": [
			{"op": "shock", "at": "self", "y": 0.05, "r": 1.2, "d": 0.25},
			{"op": "dome", "at": "self", "y": 0.5, "r": 1.3, "c": "#ffe08a", "d": 0.6}]},
		{"n": "가슴 두드리기", "m": "drum", "snd": [["sk_drum", 0.0, 0.8]], "fx": [
			{"op": "rings", "at": "self", "y": 0.8, "n": 3, "gap": 0.22, "r": 1.0, "c": "#d9a441"},
			{"op": "dome", "at": "self", "y": 0.5, "r": 1.3, "c": "#ffe08a", "d": 0.6}]},
	],
	"orc_lord": [
		{"n": "불꽃·얼음 연격", "m": "swing", "snd": [["sk_firefrost", 0.15]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.5, "r": 0.8, "w": 2.0, "c": "#ff6a3d", "d": 0.2},
			{"op": "slash", "at": "tgt", "y": 0.8, "r": 0.8, "w": 2.0, "c": "#5ab0e0", "d": 0.4},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff6a3d", "#ffd35c"], "n": 8, "sz": 0.05, "g": 1.5, "d": 0.2},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#bfe8ff", "#ffffff"], "n": 8, "sh": "cube", "sz": 0.05, "d": 0.4}]},
		{"n": "불얼음 회오리", "m": "spin2", "snd": [["sk_firefrost", 0.0]], "fx": [
			{"op": "slash", "at": "self", "y": 0.5, "r": 1.1, "w": 6.2, "c": "#ff6a3d", "d": 0.05},
			{"op": "slash", "at": "self", "y": 0.7, "r": 1.3, "w": 6.2, "c": "#5ab0e0", "d": 0.3}]},
		{"n": "불얼음 내려찍기", "m": "slam", "snd": [["sk_firefrost", 0.35], ["sk_pound", 0.45]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.3, "d": 0.45},
			{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#ff6a3d", "#5ab0e0"], "n": 14, "sz": 0.06, "d": 0.45}]},
	],
	# ───────── 동굴 ─────────
	"slime": [
		{"n": "말랑 통통통", "m": "bounce", "snd": [["sk_boing", 0.0], ["sk_boing", 0.3, 1.12], ["sk_boing", 0.6, 1.25]], "fx": [
			{"op": "ring", "at": "self", "y": 0.05, "r": 0.8, "c": "#7cc8ff", "d": 0.3},
			{"op": "ring", "at": "self", "y": 0.05, "r": 1.0, "c": "#7cc8ff", "d": 0.6},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 8, "d": 0.6}]},
		{"n": "말랑 흔들", "m": "wiggle", "snd": [["sk_boing", 0.0, 0.9]], "fx": [
			{"op": "burst", "at": "self", "y": 0.5, "c": ["#7cc8ff", "#bfe6ff"], "n": 10, "sz": 0.07, "up": 2.0, "g": 6.0},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 8, "d": 0.4}]},
		{"n": "꾹 눌렀다 뿅", "m": "curl", "snd": [["sk_boing", 0.4, 0.8]], "fx": [
			{"op": "ring", "at": "self", "y": 0.05, "r": 1.0, "c": "#7cc8ff", "d": 0.45}]},
	],
	"bat": [
		{"n": "쪼옥 뽀뽀", "m": "kiss", "snd": [["sk_smooch", 0.25]], "fx": [
			{"op": "lips", "at": "tgt", "y": 0.95, "d": 0.25},
			{"op": "ring", "at": "tgt", "y": 0.9, "r": 0.45, "c": "#ff8fb8", "d": 0.27}]},
		{"n": "날아들어 쪽", "m": "flap", "snd": [["sk_feather", 0.0, 1.4], ["sk_smooch", 0.45]], "fx": [
			{"op": "lips", "at": "tgt", "y": 0.9, "d": 0.45},
			{"op": "burst", "at": "tgt", "y": 0.8, "c": ["#f29bb2", "#ffd1dc"], "n": 8, "sz": 0.05, "g": 1.0, "d": 0.6}]},
		{"n": "빙글 윙크", "m": "spin2", "snd": [["sk_smooch", 0.35, 1.2]], "fx": []},
	],
	"spider": [
		{"n": "거미줄 발사", "m": "aim", "snd": [["sk_web", 0.28]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.5, "c": "#ffffff", "sz": 0.12, "d": 0.28},
			{"op": "web", "at": "tgt", "y": 0.06, "r": 0.8, "d": 0.5},
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#a8f070"], "n": 6, "sz": 0.05, "g": 0.6, "d": 0.55}]},
		{"n": "통 튀어 그물", "m": "bounce", "snd": [["sk_web", 0.3], ["sk_web", 0.6, 1.2]], "fx": [
			{"op": "web", "at": "tgt", "y": 0.06, "r": 0.8, "d": 0.6}]},
		{"n": "다리 꼼지락 그물", "m": "wiggle", "snd": [["sk_web", 0.4]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.5, "c": "#ffffff", "w": 0.03, "d": 0.4},
			{"op": "web", "at": "tgt", "y": 0.06, "r": 0.8, "d": 0.45}]},
	],
	"wraith": [
		{"n": "오싹 메아리", "m": "float", "snd": [["sk_echo", 0.1]], "fx": [
			{"op": "rings", "at": "tgt", "y": 0.7, "n": 3, "gap": 0.15, "r": 0.8, "c": "#d8e6f5", "d": 0.35}]},
		{"n": "슈웅 유령 날리기", "m": "kiss", "snd": [["sk_echo", 0.0, 1.2]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.8, "c": "#d8e6f5", "sz": 0.22, "d": 0.2},
			{"op": "poof", "at": "tgt", "y": 0.6, "c": "#d8e6f5", "d": 0.5}]},
		{"n": "흐물흐물 메아리", "m": "wiggle", "snd": [["sk_echo", 0.1, 0.85]], "fx": [
			{"op": "rings", "at": "self", "y": 0.7, "n": 3, "gap": 0.15, "r": 1.0, "c": "#a9b8d8"},
			{"op": "beam", "at": "tgt", "y": 0.7, "c": "#d8e6f5", "w": 0.08, "d": 0.4}]},
	],
	"cave_bear": [
		{"n": "꼬옥 곰 포옹", "m": "hug", "snd": [["sk_hug", 0.3]], "fx": [
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.5}]},
		{"n": "으르렁 쿵", "m": "roar", "snd": [["sk_roar", 0.0, 0.75], ["sk_pound", 0.6]], "fx": [
			{"op": "rings", "at": "self", "y": 1.0, "n": 3, "gap": 0.12, "r": 1.1, "c": "#e8d2b8"},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.6}]},
		{"n": "덮치기 포옹", "m": "leap", "snd": [["sk_pound", 0.55, 0.9], ["sk_hug", 0.6]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.0, "d": 0.55},
			{"op": "burst", "at": "tgt", "y": 0.1, "c": ["#c9a27a", "#e8d2b8"], "n": 12, "sz": 0.08, "up": 1.4, "sp": 1.8, "d": 0.55},
			{"op": "rings", "at": "tgt", "y": 0.7, "n": 2, "gap": 0.12, "r": 0.6, "c": "#e8d2b8", "d": 0.6},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.65}]},
	],
	"crystal_golem": [
		{"n": "수정 갑옷", "m": "curl", "snd": [["sk_crystal", 0.25]], "fx": [
			{"op": "pillars", "at": "self", "y": 0.0, "c": "#c4a8ff", "n": 7, "r": 0.7, "h": 1.0, "life": 1.2, "d": 0.25},
			{"op": "dome", "at": "self", "y": 0.5, "r": 1.2, "c": "#c4a8ff", "d": 0.45}]},
		{"n": "수정 파편 포효", "m": "roar", "snd": [["sk_roar", 0.0, 0.7], ["sk_crystal", 0.35]], "fx": [
			{"op": "burst", "at": "self", "y": 1.0, "c": ["#c4a8ff", "#e8dcff", "#9fe8ff"], "n": 14, "sh": "cube", "sz": 0.07, "up": 2.4, "d": 0.35},
			{"op": "dome", "at": "self", "y": 0.5, "r": 1.2, "c": "#c4a8ff", "d": 0.45}]},
		{"n": "쿵 수정 솟기", "m": "stomp", "snd": [["sk_pound", 0.25, 0.8], ["sk_crystal", 0.6]], "fx": [
			{"op": "pillars", "at": "self", "y": 0.0, "c": "#9fe8ff", "n": 5, "r": 0.9, "h": 1.2, "d": 0.6},
			{"op": "dome", "at": "self", "y": 0.5, "r": 1.2, "c": "#c4a8ff", "d": 0.6}]},
	],
	"basilisk": [
		{"n": "돌이 되는 눈빛", "m": "nod", "snd": [["sk_stone", 0.3]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.8, "c": "#a0e0ff", "w": 0.1, "d": 0.25},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#9aa3b5", "#c8ccd8"], "n": 12, "sh": "cube", "sz": 0.06, "up": 1.0, "d": 0.5}]},
		{"n": "똬리 응시", "m": "coil", "snd": [["sk_hiss", 0.0, 0.8], ["sk_stone", 0.35]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.7, "c": "#c4a8ff", "w": 0.12, "d": 0.3},
			{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#9aa3b5", "n": 5, "r": 0.45, "h": 0.7, "d": 0.45}]},
		{"n": "석화 파동", "m": "roar", "snd": [["sk_stone", 0.4, 0.9]], "fx": [
			{"op": "rings", "at": "tgt", "y": 0.5, "n": 3, "gap": 0.12, "r": 0.8, "c": "#9aa3b5", "d": 0.35}]},
	],
	"hydra": [
		{"n": "세 머리 브레스", "m": "roar", "snd": [["sk_breath", 0.3, 1.2]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.7, "c": "#9be36a", "n": 3, "sz": 0.15, "d": 0.35},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#9be36a", "#c8e88a"], "n": 12, "sz": 0.06, "g": 0.8, "up": 1.2, "d": 0.6}]},
		{"n": "독 안개", "m": "wiggle", "snd": [["sk_breath", 0.2], ["sk_dot", 0.5]], "fx": [
			{"op": "cone", "at": "self", "y": 0.9, "c": ["#9be36a", "#6aa87a", "#c8e88a"], "n": 22, "spread": 0.7, "d": 0.2}]},
		{"n": "하나·둘·셋 물기", "m": "coil", "snd": [["sk_bite", 0.25], ["sk_bite", 0.4, 1.1], ["sk_bite", 0.55, 1.2]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.4, "c": "#ffffff", "s": 0.35, "d": 0.25},
			{"op": "jaws", "at": "tgt", "y": 0.7, "c": "#ffffff", "s": 0.35, "d": 0.4},
			{"op": "jaws", "at": "tgt", "y": 1.0, "c": "#ffffff", "s": 0.35, "d": 0.55}]},
	],
	# ───────── 늪 (리자드) ─────────
	"skink": [
		{"n": "휙 투창 (진짜 창이 날아감)", "m": "throw", "snd": [["sk_javelin", 0.25]], "fx": [
			{"op": "spear", "at": "tgt", "y": 0.15, "d": 0.27, "life": 0.95},
			{"op": "burst", "at": "tgt", "y": 0.1, "c": ["#88c8b0", "#c9a27a"], "n": 10, "sh": "cube", "sz": 0.05, "up": 1.6, "sp": 1.2, "d": 0.55},
			{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.6, "c": "#5ac8e0", "d": 0.55}]},
		{"n": "뛰어 던지기", "m": "leap", "snd": [["sk_javelin", 0.35]], "fx": [
			{"op": "proj", "at": "tgt", "y": 1.2, "c": "#f0a05a", "sz": 0.08, "d": 0.35},
			{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#5ac8e0"], "n": 8, "sz": 0.06, "up": 2.0, "d": 0.6}]},
		{"n": "겨눠 쏘기", "m": "aim", "snd": [["sk_javelin", 0.3, 1.1]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.6, "c": "#f0a05a", "w": 0.04, "d": 0.3}]},
	],
	"turtle": [
		{"n": "등껍질 쏙", "m": "curl", "snd": [["sk_shell", 0.2]], "fx": [
			{"op": "pillars", "at": "self", "y": 0.0, "c": "#7aa86a", "n": 8, "r": 0.62, "h": 0.4, "life": 1.0, "d": 0.2},
			{"op": "dome", "at": "self", "y": 0.3, "r": 1.0, "c": "#8cc8a0", "d": 0.25},
			{"op": "ring", "at": "self", "y": 0.05, "r": 1.0, "c": "#8a6a4a", "d": 0.25}]},
		{"n": "껍질 빙글", "m": "spin2", "snd": [["sk_shell", 0.0], ["sk_sweep", 0.1, 0.8]], "fx": [
			{"op": "ring", "at": "self", "y": 0.1, "r": 1.0, "c": "#8cc8a0"},
			{"op": "dome", "at": "self", "y": 0.3, "r": 1.0, "c": "#8cc8a0", "d": 0.4}]},
		{"n": "꾸벅 졸며 방어", "m": "nap", "snd": [["sk_snore", 0.2, 1.3], ["sk_shell", 0.5]], "fx": [
			{"op": "dome", "at": "self", "y": 0.3, "r": 1.0, "c": "#8cc8a0", "d": 0.5}]},
	],
	"lizardman": [
		{"n": "창 콕콕", "m": "jab", "snd": [["sk_poke", 0.12], ["sk_poke", 0.4, 1.1]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.4, "w": 0.7, "c": "#e0c060", "d": 0.12},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.4, "w": 0.7, "c": "#e0c060", "d": 0.4},
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#5ac8e0"], "n": 6, "sz": 0.05, "d": 0.4}]},
		{"n": "회전 찌르기", "m": "throw", "snd": [["sk_sweep", 0.1], ["sk_poke", 0.3]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.6, "w": 1.4, "c": "#e0c060", "d": 0.3}]},
		{"n": "돌진 찌르기", "m": "dash", "snd": [["sk_poke", 0.2]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.6, "c": "#e0c060", "w": 0.04, "d": 0.15}]},
	],
	"crocodile": [
		{"n": "앙! 크게 물기", "m": "coil", "snd": [["sk_chomp", 0.3]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.7, "d": 0.28},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 8, "d": 0.5}]},
		{"n": "돌진 앙", "m": "dash", "snd": [["sk_chomp", 0.2]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.6, "d": 0.18},
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#5ac8e0"], "n": 8, "sz": 0.06, "up": 1.5, "d": 0.2}]},
		{"n": "냠냠 끄덕", "m": "nod", "snd": [["sk_chomp", 0.15, 1.2], ["sk_chomp", 0.5, 1.1]], "fx": [
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 8, "d": 0.5}]},
	],
	"slann": [
		{"n": "명상 파동", "m": "float", "snd": [["sk_meditate", 0.0]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#c8a8ff", "r": 0.5, "h": 1.4},
			{"op": "rings", "at": "self", "y": 0.5, "n": 4, "gap": 0.15, "r": 2.2, "c": "#a070e0", "d": 0.3}]},
		{"n": "끄덕 파장", "m": "nod", "snd": [["sk_meditate", 0.0, 1.15]], "fx": [
			{"op": "rings", "at": "tgt", "y": 0.5, "n": 3, "gap": 0.15, "r": 1.8, "c": "#a070e0", "d": 0.3}]},
		{"n": "개굴 광선", "m": "wiggle", "snd": [["sk_meditate", 0.0, 0.9], ["sk_bolt", 0.4]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.7, "c": "#c8a8ff", "w": 0.14, "d": 0.4},
			{"op": "ring", "at": "tgt", "y": 0.2, "r": 1.8, "c": "#a070e0", "d": 0.45}]},
	],
	"saurus": [
		{"n": "낮게 꼬리 휩쓸기", "m": "tail_whip", "snd": [["sk_sweep", 0.05]], "fx": [
			{"op": "slash", "at": "self", "y": 0.2, "r": 1.0, "w": 6.2, "c": "#4a90b0", "d": 0.05},
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#88c8b0"], "n": 10, "sz": 0.06, "up": 0.8, "sp": 2.2, "d": 0.2}]},
		{"n": "빙글 두 바퀴", "m": "spin2", "snd": [["sk_sweep", 0.0], ["sk_sweep", 0.3, 1.1]], "fx": [
			{"op": "slash", "at": "self", "y": 0.3, "r": 1.0, "w": 6.2, "c": "#4a90b0", "d": 0.1},
			{"op": "slash", "at": "self", "y": 0.3, "r": 1.2, "w": 6.2, "c": "#e0c060", "d": 0.35},
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#88c8b0"], "n": 10, "sz": 0.06, "up": 0.8, "sp": 2.2, "d": 0.15},
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#88c8b0", "#5ab07a"], "n": 12, "sz": 0.06, "up": 0.9, "sp": 2.6, "d": 0.4}]},
		{"n": "돌진 휩쓸기", "m": "dash", "snd": [["sk_sweep", 0.15]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.3, "r": 0.9, "w": 3.0, "c": "#4a90b0", "d": 0.2}]},
	],
	"kroxigor": [
		{"n": "늪 내려찍기", "m": "slam", "snd": [["sk_splash", 0.45], ["sk_pound", 0.45, 0.8]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.5, "d": 0.45},
			{"op": "burst", "at": "tgt", "y": 0.1, "c": ["#3aa0a0", "#88c8b0", "#d0f070"], "n": 16, "sz": 0.07, "up": 3.0, "sp": 1.6, "d": 0.45},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.55}]},
		{"n": "뛰어 철퍽", "m": "leap", "snd": [["sk_splash", 0.6]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.1, "c": ["#3aa0a0", "#88c8b0"], "n": 16, "sz": 0.07, "up": 3.0, "d": 0.6},
			{"op": "rings", "at": "tgt", "y": 0.05, "n": 3, "gap": 0.12, "r": 1.3, "c": "#3aa0a0", "d": 0.6}]},
		{"n": "쿵쿵 진흙", "m": "stomp", "snd": [["sk_splash", 0.25, 1.2], ["sk_splash", 0.6]], "fx": [
			{"op": "burst", "at": "self", "y": 0.1, "c": ["#8a6a4a", "#3aa0a0"], "n": 12, "sz": 0.07, "up": 2.0, "d": 0.25},
			{"op": "shock", "at": "self", "y": 0.05, "r": 1.4, "d": 0.6}]},
	],
	"lizard_king": [
		{"n": "왕의 일격", "m": "slam", "snd": [["sk_royal", 0.0], ["crit", 0.45], ["sk_crystal", 0.5, 0.8]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": GOLD, "r": 0.55, "h": 1.5, "life": 0.6},
			{"op": "skybeam", "at": "tgt", "y": 0.0, "c": "#fff3a0", "w": 0.28, "d": 0.38},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 1.0, "w": 2.2, "c": GOLD, "d": 0.45},
			{"op": "slash", "at": "tgt", "y": 0.8, "r": 1.2, "w": 2.6, "c": "#ffffff", "d": 0.5},
			{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.4, "d": 0.45},
			{"op": "rings", "at": "tgt", "y": 0.1, "n": 3, "gap": 0.1, "r": 1.5, "c": GOLD, "d": 0.47},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": [GOLD, "#ffffff", "#ffe9a0"], "n": 18, "sh": "cube", "sz": 0.06, "up": 3.0, "sp": 2.2, "d": 0.45},
			{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#ffe066", "n": 6, "r": 0.85, "h": 0.7, "life": 0.8, "d": 0.5},
			{"op": "sparkles", "at": "tgt", "y": 0.4, "c": GOLD, "n": 12, "spread": 0.9, "up": 1.5, "d": 0.6}]},
		{"n": "황금 내려베기", "m": "swing", "snd": [["sk_royal", 0.0], ["crit", 0.22]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.9, "w": 2.0, "c": GOLD, "d": 0.22},
			{"op": "sparkles", "at": "tgt", "y": 0.6, "c": GOLD, "n": 10, "d": 0.25}]},
		{"n": "포효 후 일격", "m": "roar", "snd": [["sk_roar", 0.0], ["crit", 0.7]], "fx": [
			{"op": "rings", "at": "self", "y": 1.0, "n": 3, "gap": 0.12, "r": 1.1, "c": GOLD},
			{"op": "beam", "at": "tgt", "y": 0.7, "c": GOLD, "w": 0.12, "d": 0.65}]},
	],
	"wild_bot": [
		{"n": "지직 흉내", "m": "glitch", "snd": [["sk_glitch", 0.0], ["card_flick", 0.05], ["sk_heal", 0.4]], "fx": [
			{"op": "burst", "at": "self", "y": 1.1, "c": ["#ffffff", "#ffffff", "#ff5f6d"], "n": 7, "sh": "card", "sz": 0.16, "g": 2.0, "up": 2.2, "sp": 1.0, "life": 1.0},
			{"op": "burst", "at": "self", "y": 0.8, "c": ["#ff5fa2", "#5ac8e0", "#ffd35c", "#3fbf7f"], "n": 12, "sh": "flake", "sz": 0.07, "g": 1.5, "up": 1.5},
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": GREEN, "n": 8, "d": 0.4}]},
		{"n": "카드 회오리", "m": "spin2", "snd": [["card_flick", 0.0], ["card_flick", 0.15], ["sk_heal", 0.4]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff5fa2", "r": 0.6, "h": 1.3}]},
		{"n": "통통 물음표", "m": "bounce", "snd": [["sk_glitch", 0.0, 1.2], ["sk_heal", 0.5]], "fx": [
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": GREEN, "n": 8, "d": 0.5}]},
	],
	# ───────── 시즌 2: 전설 4마리 + 이레 (공통: 무지갯빛 접힌 자국 = 네 빛깔 반짝) ─────────
	"shushu": [
		{"n": "눈 속 숨바꼭질", "m": "vanish", "snd": [["sk_hush", 0.0], ["sk_frost", 0.5]], "fx": [
			{"op": "poof", "at": "self", "y": 0.4, "c": "#eef6ff"},
			{"op": "burst", "at": "self", "y": 0.5, "c": ["#ffffff", "#dff4ff"], "n": 12, "sh": "snowflake", "sz": 0.1, "up": 1.2, "g": 1.5, "life": 1.0},
			{"op": "slash", "at": "tgt", "y": 0.55, "r": 0.6, "w": 1.8, "c": "#bfe8ff", "d": 0.5},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#dff4ff", "#ffffff", "#7fe8ff"], "n": 10, "sh": "flake", "sz": 0.06, "d": 0.55},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.6}]},
		{"n": "쉿, 꼬리 콕", "m": "dash", "snd": [["sk_hush", 0.0, 1.15], ["sk_poke", 0.25], ["sk_frost", 0.3]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.45, "r": 0.45, "w": 1.0, "c": "#3b4a6b", "d": 0.22},
			{"op": "slash", "at": "tgt", "y": 0.65, "r": 0.5, "w": 1.2, "c": "#bfe8ff", "d": 0.3},
			{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#cfe8ff", "n": 5, "r": 0.45, "h": 0.4, "life": 0.8, "d": 0.32},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.35}]},
		{"n": "서리 발자국 도약", "m": "leap", "snd": [["sk_hush", 0.0], ["sk_frost", 0.55]], "fx": [
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#ffffff", "#dff4ff"], "n": 10, "sh": "flake", "sz": 0.07, "up": 1.0, "d": 0.0},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 0.9, "d": 0.55},
			{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#cfe8ff", "n": 7, "r": 0.55, "h": 0.55, "life": 0.9, "d": 0.55},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.6}]},
	],
	"mirage": [
		{"n": "거울 깃털 부채", "m": "flap", "snd": [["sk_feather", 0.0, 1.2], ["sk_mirror", 0.2]], "fx": [
			{"op": "burst", "at": "self", "y": 0.7, "c": ["#eaf8ff", "#ffc94a", "#3fbf9f"], "n": 14, "sh": "gem", "sz": 0.08, "up": 1.6, "g": 2.0, "life": 1.0},
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#fff3a8", "n": 3, "sz": 0.12, "d": 0.3},
			{"op": "sparkles", "at": "tgt", "y": 0.6, "c": "#ffd65c", "n": 10, "spread": 0.6, "d": 0.55}]},
		{"n": "아지랑이 빛기둥", "m": "float", "snd": [["sk_mirror", 0.0, 0.9], ["sk_crystal", 0.45, 1.2]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.7, "c": "#fff3a8", "w": 0.08, "d": 0.35},
			{"op": "rings", "at": "tgt", "y": 0.3, "n": 3, "gap": 0.1, "r": 0.6, "c": "#ffc94a", "d": 0.4},
			{"op": "sparkles", "at": "tgt", "y": 0.7, "c": "#ff8a3d", "n": 8, "d": 0.45}]},
		{"n": "여왕의 거울 회전", "m": "spin2", "snd": [["sk_mirror", 0.05]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.1, "c": "#ffc94a", "r": 0.6, "h": 1.3, "sz": 0.07},
			{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#ff8fc8", "#ffd65c", "#7fe8ff", "#b79bff"], "n": 12, "sh": "flake", "sz": 0.06, "d": 0.4}]},
	],
	"moa": [
		{"n": "볼 가득 도토리 방패", "m": "curl", "snd": [["sk_acorn", 0.05], ["sk_shield", 0.4]], "fx": [
			{"op": "burst", "at": "self", "y": 0.9, "c": ["#8a5a2b", "#c06a30", "#6e4520"], "n": 10, "sh": "berry", "sz": 0.09, "up": 1.8, "g": 4.0},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#9fdcb8", "d": 0.35},
			{"op": "ring", "at": "self", "y": 0.2, "r": 1.7, "c": "#2f9e6e", "d": 0.4}]},
		{"n": "곳간 자루 털기", "m": "bounce", "snd": [["sk_acorn", 0.1], ["sk_acorn", 0.45, 1.15], ["sk_shield", 0.6]], "fx": [
			{"op": "burst", "at": "self", "y": 0.3, "c": ["#8a5a2b", "#6e4520"], "n": 12, "sh": "berry", "sz": 0.08, "up": 2.4, "g": 6.0, "d": 0.1},
			{"op": "burst", "at": "self", "y": 0.5, "c": ["#e2552f", "#f0a040"], "n": 8, "sh": "petal", "sz": 0.08, "up": 1.0, "g": 1.0, "d": 0.4},
			{"op": "dome", "at": "self", "y": 0.4, "r": 0.95, "c": "#9fdcb8", "d": 0.6}]},
		{"n": "단풍 망토 휘감기", "m": "hug", "snd": [["sk_sweep", 0.0, 0.9], ["sk_acorn", 0.35]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#e2552f", "r": 0.7, "h": 1.2, "sz": 0.08},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#9fdcb8", "d": 0.45}]},
	],
	"hana": [
		{"n": "봄바람 날갯짓", "m": "flap", "snd": [["sk_chirp", 0.0], ["sk_firefrost", 0.35, 1.2]], "fx": [
			{"op": "slash", "at": "self", "y": 0.5, "r": 0.9, "w": 3.2, "c": "#ff9bc0", "d": 0.3},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff9bc0", "#ffd3df", "#ff8a3d"], "n": 14, "sh": "petal", "sz": 0.09, "up": 1.2, "g": 2.0, "d": 0.35},
			{"op": "ring", "at": "tgt", "y": 0.2, "r": 1.2, "c": "#e2475f", "d": 0.35}]},
		{"n": "알껍데기 박치기", "m": "headbutt", "snd": [["sk_chirp", 0.0, 1.2], ["sk_bonk", 0.3, 1.2]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#fffaf0", "#ffe8c8"], "n": 10, "sh": "cube", "sz": 0.05, "d": 0.3},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 1.1, "d": 0.32},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff9bc0", "#ff8a3d"], "n": 8, "sh": "petal", "sz": 0.08, "d": 0.35}]},
		{"n": "첫 주의 불씨 춤", "m": "spin2", "snd": [["sk_chirp", 0.0], ["sk_firefrost", 0.3, 1.2]], "fx": [
			{"op": "slash", "at": "self", "y": 0.45, "r": 0.85, "w": 6.2, "c": "#ff8a3d", "d": 0.1},
			{"op": "burst", "at": "self", "y": 0.4, "c": ["#ff9bc0", "#ffd65c", "#ff8a3d"], "n": 16, "sh": "petal", "sz": 0.08, "sp": 2.2, "up": 1.0, "d": 0.2}]},
	],
	"irry": [
		{"n": "살포시 접기", "m": "nod", "snd": [["sk_fold", 0.1]], "fx": [
			{"op": "burst", "at": "self", "y": 0.7, "c": ["#fbf6ea", "#e6dcf6"], "n": 6, "sh": "card", "sz": 0.14, "up": 1.6, "g": 2.0, "life": 0.9},
			{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#ff8fc8", "#ffd65c", "#7fe8ff", "#b79bff"], "n": 12, "sh": "flake", "sz": 0.06, "up": 1.2, "g": 1.2, "d": 0.3},
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": GREEN, "n": 8, "d": 0.35}]},
		{"n": "빈칸 메우기", "m": "float", "snd": [["sk_fold", 0.0, 0.9], ["sk_heal", 0.45, 1.2]], "fx": [
			{"op": "spiral", "at": "tgt", "y": 0.05, "c": "#b79bff", "r": 0.5, "h": 1.2, "d": 0.2},
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": GREEN, "n": 8, "d": 0.45}]},
		{"n": "종이 날개 파닥", "m": "flap", "snd": [["sk_feather", 0.0, 1.3], ["sk_fold", 0.3]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.7, "c": "#e6dcf6", "n": 1, "sz": 0.12, "d": 0.2},
			{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#fbf6ea", "#b79bff"], "n": 8, "sh": "card", "sz": 0.12, "up": 1.4, "g": 2.0, "d": 0.4},
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": GREEN, "n": 8, "d": 0.45}]},
	],
	# ───────── 시즌 3 · 용암 지대 (대장간) ─────────
	"ember_newt": [
		{"n": "꼬마 망치 콩!", "m": "swing", "snd": [["sk_hammer", 0.22, 1.25]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.5, "w": 1.4, "c": "#ffb347", "d": 0.2},
			{"op": "burst", "at": "tgt", "y": 0.55, "c": ["#ffb347", "#ff6a3a", "#fff3c4"], "n": 10, "sh": "ball", "sz": 0.04, "up": 1.6, "g": 5.0, "d": 0.24},
			{"op": "stars", "at": "tgt", "y": 1.2, "d": 0.26}]},
		{"n": "콩콩콩 담금질", "m": "jab3", "snd": [["sk_hammer", 0.1, 1.35], ["sk_hammer", 0.35, 1.4], ["sk_ember", 0.6]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.55, "c": ["#ffb347", "#fff3c4"], "n": 5, "sz": 0.035, "up": 1.2, "g": 5.0, "d": 0.1},
			{"op": "burst", "at": "tgt", "y": 0.55, "c": ["#ffb347", "#fff3c4"], "n": 5, "sz": 0.035, "up": 1.2, "g": 5.0, "d": 0.35},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff6a3a", "#ffb347", "#ffe08a"], "n": 12, "sz": 0.05, "up": 1.8, "g": 4.0, "d": 0.6},
			{"op": "ring", "at": "tgt", "y": 0.3, "r": 0.6, "c": "#ff6a3a", "d": 0.6}]},
		{"n": "꼬리 불씨 휙", "m": "tail_whip", "snd": [["sk_sweep", 0.0, 1.2], ["sk_ember", 0.25]], "fx": [
			{"op": "slash", "at": "self", "y": 0.3, "r": 0.6, "w": 3.6, "c": "#ff8a3d", "d": 0.1},
			{"op": "proj", "at": "tgt", "y": 0.5, "c": "#ffb347", "n": 1, "sz": 0.1, "d": 0.2},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#ff6a3a", "#ffb347"], "n": 10, "sz": 0.05, "up": 1.4, "g": 3.0, "d": 0.4}]},
	],
	"soot_puff": [
		{"n": "불씨 튕기기", "m": "bounce", "snd": [["sk_boing", 0.0, 1.3], ["sk_ember", 0.3]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#ff8a3d", "n": 1, "sz": 0.12, "d": 0.25},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff6a3a", "#ffb347", "#4a4458"], "n": 12, "sz": 0.05, "up": 1.5, "g": 3.0, "d": 0.5},
			{"op": "poof", "at": "tgt", "y": 0.4, "c": "#6e6a7c", "d": 0.5}]},
		{"n": "재채기 숯가루", "m": "wiggle", "snd": [["sk_hiss", 0.1, 1.4], ["sk_ember", 0.35, 1.2]], "fx": [
			{"op": "cone", "at": "tgt", "y": 0.6, "c": "#ffb347", "n": 14, "spread": 0.35, "d": 0.25},
			{"op": "poof", "at": "self", "y": 0.7, "c": "#5a5468", "d": 0.2},
			{"op": "sparkles", "at": "tgt", "y": 0.5, "c": "#ff8a3d", "n": 8, "d": 0.5}]},
		{"n": "통통 불씨 세 알", "m": "float", "snd": [["sk_ember", 0.1, 1.3], ["sk_ember", 0.35, 1.4]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.7, "c": "#ff8a3d", "n": 3, "sz": 0.09, "d": 0.25},
			{"op": "burst", "at": "tgt", "y": 0.45, "c": ["#ff6a3a", "#ffe08a"], "n": 10, "sz": 0.04, "up": 1.2, "g": 3.0, "d": 0.55}]},
	],
	"bellows_toad": [
		{"n": "따뜻한 풀무질", "m": "curl", "snd": [["sk_bellows", 0.0]], "fx": [
			{"op": "rings", "at": "self", "y": 0.3, "n": 3, "gap": 0.12, "r": 0.7, "c": "#ffb347", "d": 0.35},
			{"op": "burst", "at": "self", "y": 0.6, "c": ["#ffe08a", "#ffb347", "#ffffff"], "n": 14, "sz": 0.05, "sp": 2.0, "up": 0.8, "g": 0.5, "d": 0.4},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 10, "spread": 1.0, "d": 0.5}]},
		{"n": "볼 빵빵 후~", "m": "roar", "snd": [["sk_bellows", 0.05, 0.9], ["sk_heal", 0.5]], "fx": [
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.1, "c": "#ffd9a8", "d": 0.4},
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#ffb347", "r": 0.8, "h": 1.0, "d": 0.3},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 10, "spread": 1.0, "d": 0.55}]},
		{"n": "풀무 쿵쾅", "m": "stomp", "snd": [["sk_pound", 0.1, 0.9], ["sk_bellows", 0.35]], "fx": [
			{"op": "shock", "at": "self", "y": 0.1, "r": 1.0, "d": 0.15},
			{"op": "burst", "at": "self", "y": 0.2, "c": ["#ffb347", "#ffe08a"], "n": 12, "sz": 0.05, "sp": 2.4, "up": 0.6, "d": 0.4},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 10, "spread": 1.0, "d": 0.5}]},
	],
	"magma_crab": [
		{"n": "흑요석 집게 기습", "m": "leap", "snd": [["sk_leap", 0.0], ["sk_chomp", 0.55, 0.9], ["sk_ember", 0.6]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.6, "c": "#4e4a5c", "s": 0.9, "d": 0.5},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 0.9, "d": 0.55},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff6a3a", "#ffb347", "#4e4a5c"], "n": 12, "sh": "cube", "sz": 0.04, "up": 1.4, "g": 4.0, "d": 0.58}]},
		{"n": "옆걸음 싹둑", "m": "dash", "snd": [["sk_shell", 0.0], ["sk_chomp", 0.3]], "fx": [
			{"op": "burst", "at": "self", "y": 0.05, "c": ["#6e6a7c", "#ff8a3d"], "n": 10, "sh": "cube", "sz": 0.05, "up": 0.6, "d": 0.0},
			{"op": "slash", "at": "tgt", "y": 0.5, "r": 0.5, "w": 1.2, "c": "#ff6a3a", "d": 0.28},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.5, "w": 1.2, "c": "#ffb347", "d": 0.36}]},
		{"n": "용암 거품 튀기기", "m": "headbutt", "snd": [["sk_splash", 0.1, 1.2], ["sk_ember", 0.35]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.5, "c": "#ff6a3a", "n": 2, "sz": 0.1, "d": 0.15},
			{"op": "bubble", "at": "tgt", "y": 0.4, "c": "#ff8a3d", "s": 0.25, "fwd": 0.0, "d": 0.4},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 0.8, "d": 0.4}]},
	],
	"anvil_tortoise": [
		{"n": "모루 울림", "m": "slam", "snd": [["sk_anvil", 0.4]], "fx": [
			{"op": "shock", "at": "self", "y": 0.1, "r": 1.6, "d": 0.42},
			{"op": "rings", "at": "self", "y": 0.25, "n": 3, "gap": 0.15, "r": 0.9, "c": "#ff8a3d", "d": 0.42},
			{"op": "burst", "at": "self", "y": 0.7, "c": ["#ffe08a", "#ffb347", "#ffffff"], "n": 16, "sz": 0.04, "sp": 2.6, "up": 1.6, "g": 5.0, "d": 0.42},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.5}]},
		{"n": "꾸벅… 쿵!", "m": "nap", "snd": [["sk_snore", 0.0, 0.9], ["sk_anvil", 0.8, 0.9]], "fx": [
			{"op": "shock", "at": "self", "y": 0.1, "r": 1.5, "d": 0.85},
			{"op": "burst", "at": "self", "y": 0.6, "c": ["#ffb347", "#ffe08a"], "n": 12, "sz": 0.045, "sp": 2.2, "up": 1.4, "g": 5.0, "d": 0.85},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.9}]},
		{"n": "등딱지 담금질", "m": "stomp", "snd": [["sk_hammer", 0.1, 0.8], ["sk_anvil", 0.45]], "fx": [
			{"op": "pillars", "at": "self", "y": 0.0, "c": "#ff8a3d", "n": 6, "r": 0.9, "h": 0.5, "life": 0.8, "d": 0.45},
			{"op": "shock", "at": "self", "y": 0.1, "r": 1.4, "d": 0.45},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.55}]},
	],
	"cinder_fox": [
		{"n": "불꼬리 회오리", "m": "spin2", "snd": [["sk_sweep", 0.0], ["sk_ember", 0.25, 1.1]], "fx": [
			{"op": "slash", "at": "self", "y": 0.45, "r": 0.85, "w": 6.2, "c": "#ff8a3d", "d": 0.1},
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff6a3a", "r": 0.8, "h": 1.0, "d": 0.15},
			{"op": "burst", "at": "self", "y": 0.4, "c": ["#ff6a3a", "#ffb347", "#ffe08a"], "n": 16, "sz": 0.05, "sp": 2.4, "up": 1.0, "d": 0.3}]},
		{"n": "여우불 세 갈래", "m": "tail_whip", "snd": [["sk_howl", 0.0, 1.4], ["sk_ember", 0.3]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#ffb347", "n": 3, "sz": 0.1, "d": 0.2},
			{"op": "ring", "at": "tgt", "y": 0.2, "r": 1.1, "c": "#ff6a3a", "d": 0.45},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#ff6a3a", "#ffb347"], "n": 12, "sz": 0.05, "sp": 2.0, "d": 0.45}]},
		{"n": "그을음 꼬리 휘감기", "m": "dash", "snd": [["sk_sweep", 0.0, 1.2], ["sk_cleave", 0.3]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.5, "r": 0.9, "w": 3.2, "c": "#ff8a3d", "d": 0.25},
			{"op": "poof", "at": "tgt", "y": 0.4, "c": "#5a5468", "d": 0.35},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#ff6a3a", "#ffb347"], "n": 10, "sz": 0.05, "sp": 2.0, "d": 0.35}]},
	],
	"crucible": [
		{"n": "녹인 금 붓기", "m": "throw", "snd": [["sk_pour", 0.15], ["sk_ember", 0.6]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.8, "c": "#ffc94d", "n": 1, "sz": 0.16, "d": 0.25},
			{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#ffc94d", "n": 8, "r": 1.3, "h": 0.25, "life": 1.2, "d": 0.55},
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#ffc94d", "#ffe08a", "#ff8a3d"], "n": 18, "sz": 0.05, "sp": 2.6, "up": 1.2, "g": 4.0, "d": 0.55},
			{"op": "ring", "at": "tgt", "y": 0.1, "r": 1.6, "c": "#ffc94d", "d": 0.55}]},
		{"n": "보글보글 금물 분수", "m": "bounce", "snd": [["sk_pour", 0.0, 1.1], ["sk_splash", 0.5, 0.9]], "fx": [
			{"op": "burst", "at": "self", "y": 0.7, "c": ["#ffc94d", "#ffe08a"], "n": 14, "sz": 0.06, "up": 2.6, "g": 6.0, "d": 0.1},
			{"op": "proj", "at": "tgt", "y": 0.8, "c": "#ffc94d", "n": 3, "sz": 0.11, "d": 0.35},
			{"op": "bubble", "at": "tgt", "y": 0.3, "c": "#ffc94d", "s": 0.3, "fwd": 0.0, "d": 0.6},
			{"op": "ring", "at": "tgt", "y": 0.1, "r": 1.5, "c": "#ffb347", "d": 0.6}]},
		{"n": "황금 비", "m": "float", "snd": [["sk_pour", 0.0, 0.9], ["sk_gold", 0.55]], "fx": [
			{"op": "burst", "at": "tgt", "y": 2.0, "c": ["#ffc94d", "#ffe08a", "#fff3c4"], "n": 20, "sh": "coin", "sz": 0.06, "sp": 1.6, "up": 0.2, "g": 5.0, "d": 0.3},
			{"op": "ring", "at": "tgt", "y": 0.1, "r": 1.6, "c": "#ffc94d", "d": 0.6},
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": "#ffe08a", "n": 10, "spread": 1.2, "d": 0.65}]},
	],
	"forge_master": [
		{"n": "조폐 망치", "m": "slam", "snd": [["sk_anvil", 0.38, 1.1], ["sk_mint", 0.45]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 1.3, "d": 0.42},
			{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#ffe08a", "#ffb347", "#ffffff"], "n": 18, "sz": 0.04, "sp": 2.6, "up": 1.8, "g": 6.0, "d": 0.42},
			{"op": "burst", "at": "tgt", "y": 0.7, "c": ["#ffd35c", "#ffe9a0"], "n": 5, "sh": "coin", "sz": 0.08, "up": 2.4, "g": 7.0, "d": 0.45},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.5}]},
		{"n": "화로 바람 내려치기", "m": "swing", "snd": [["sk_bellows", 0.0, 1.2], ["sk_hammer", 0.3, 0.8], ["sk_mint", 0.35]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff6a3a", "r": 0.6, "h": 1.3, "d": 0.0},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.8, "w": 1.8, "c": "#ffb347", "d": 0.3},
			{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#ffd35c", "#ffe9a0"], "n": 6, "sh": "coin", "sz": 0.08, "up": 2.2, "g": 7.0, "d": 0.35},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.4}]},
		{"n": "세 번 두드려 찍기", "m": "drum", "snd": [["sk_hammer", 0.1, 1.0], ["sk_hammer", 0.3, 1.05], ["sk_mint", 0.55]], "fx": [
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ffe08a", "#ffffff"], "n": 6, "sz": 0.035, "up": 1.4, "g": 5.0, "d": 0.1},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ffe08a", "#ffffff"], "n": 6, "sz": 0.035, "up": 1.4, "g": 5.0, "d": 0.3},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 1.2, "d": 0.55},
			{"op": "burst", "at": "tgt", "y": 0.7, "c": ["#ffd35c", "#ffe9a0"], "n": 6, "sh": "coin", "sz": 0.09, "up": 2.6, "g": 7.0, "d": 0.55},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.6}]},
	],
}

## 스킨 장식: 시즌 스킨은 화려하게(소리·이모지·파편 + 다니는 동안 은은한 주변 효과), 일반 스킨은 이모지 + 반짝이
## ── 스킨 전용 스킬 ── 스킨을 입으면 기본 스킬 대신 이 연출 (모션·이펙트·소리 전부 교체)
const SKIN_STYLES := {
	# 일반 스킨
	"goblin_festival": {"n": "꽃잎 축제 콕콕", "m": "jab3", "snd": [["sk_poke", 0.1, 1.25], ["sk_poke", 0.35, 1.35], ["ss_skin", 0.6]], "fx": [
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff8fb8", "r": 0.5, "h": 1.2, "life": 0.8},
		{"op": "slash", "at": "tgt", "y": 0.45, "r": 0.45, "w": 1.0, "c": "#ff8fb8", "d": 0.1},
		{"op": "slash", "at": "tgt", "y": 0.65, "r": 0.45, "w": 1.0, "c": "#ffd1dc", "d": 0.35},
		{"op": "slash", "at": "tgt", "y": 0.55, "r": 0.6, "w": 1.4, "c": "#ff8fb8", "d": 0.6},
		{"op": "burst", "at": "tgt", "y": 0.7, "c": ["#ff8fb8", "#ffd1dc", "#ffffff"], "n": 12, "sh": "petal", "sz": 0.07, "up": 1.6, "sp": 1.6, "g": 1.4, "life": 1.3, "d": 0.62}]},
	"mummy_sundial": {"n": "해시계 정오의 빛", "m": "float", "snd": [["sk_riddle", 0.0, 1.2], ["sk_crystal", 0.4, 1.1]], "fx": [
		{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#ffd35c", "n": 12, "r": 0.95, "h": 0.25, "life": 1.1, "d": 0.1},
		{"op": "skybeam", "at": "tgt", "y": 0.0, "c": "#fff3a0", "w": 0.3, "d": 0.4},
		{"op": "rings", "at": "tgt", "y": 0.05, "n": 3, "gap": 0.12, "r": 1.0, "c": "#4a7fd1", "d": 0.45},
		{"op": "sparkles", "at": "tgt", "y": 0.3, "c": "#ffe9a0", "n": 12, "spread": 0.7, "up": 1.4, "d": 0.5}]},
	"orc_kid_drummer": {"n": "축제 북 연타", "m": "drum", "snd": [["sk_drum", 0.0, 1.15], ["sk_drum", 0.3, 1.3]], "fx": [
		{"op": "rings", "at": "self", "y": 0.2, "n": 3, "gap": 0.1, "r": 1.3, "c": "#ffb627"},
		{"op": "rings", "at": "self", "y": 0.2, "n": 3, "gap": 0.1, "r": 1.3, "c": "#ff5f6d", "d": 0.3},
		{"op": "burst", "at": "self", "y": 1.0, "c": ["#ff5f6d", "#ffb627", "#ffffff", "#5ac8e0"], "n": 16, "sh": "cube", "sz": 0.05, "up": 3.0, "g": 4.0, "life": 1.3, "d": 0.3},
		{"op": "shock", "at": "tgt", "y": 0.05, "r": 0.8, "d": 0.35}]},
	"bat_crystal": {"n": "수정 초음파", "m": "flap", "snd": [["sk_echo", 0.05, 1.2], ["sk_crystal", 0.35]], "fx": [
		{"op": "rings", "at": "mid", "y": 0.8, "n": 3, "gap": 0.1, "r": 0.5, "c": "#a0e0ff"},
		{"op": "burst", "at": "self", "y": 0.8, "c": ["#a0e0ff", "#ffffff", "#8f9fe0"], "n": 6, "sh": "gem", "sz": 0.09, "toward": true, "sp": 3.4, "up": 0.4, "g": 0.0, "life": 0.55},
		{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#a0e0ff", "n": 6, "r": 0.6, "h": 0.7, "life": 0.9, "d": 0.35},
		{"op": "sparkles", "at": "tgt", "y": 0.4, "c": "#a0e0ff", "n": 10, "spread": 0.6, "up": 1.2, "d": 0.45}]},
	"turtle_lotus": {"n": "연꽃 피우기", "m": "curl", "snd": [["sk_shell", 0.1], ["sk_heal", 0.4, 1.2]], "fx": [
		{"op": "burst", "at": "self", "y": 0.1, "c": ["#ff9ec4", "#ffd1dc"], "n": 10, "sh": "petal", "sz": 0.14, "up": 0.7, "sp": 0.7, "g": 0.6, "life": 1.3},
		{"op": "dome", "at": "self", "y": 0.3, "r": 1.0, "c": "#ff9ec4", "d": 0.2},
		{"op": "ring", "at": "self", "y": 0.05, "r": 1.1, "c": "#8cc8a0", "d": 0.2},
		{"op": "sparkles", "at": "self", "y": 0.4, "c": "#ffd1dc", "n": 10, "spread": 0.6, "up": 1.2, "d": 0.5}]},
	"wild_joker": {"n": "조커의 카드 쇼", "m": "spin2", "snd": [["card_flick", 0.0], ["card_flick", 0.2, 1.2], ["sk_glitch", 0.45, 1.3]], "fx": [
		{"op": "burst", "at": "self", "y": 1.0, "c": ["#ffffff", "#ffffff", "#7f5aa8", "#ff5f6d"], "n": 8, "sh": "card", "sz": 0.16, "toward": true, "sp": 3.2, "up": 1.0, "g": 1.0, "life": 0.8},
		{"op": "proj", "at": "tgt", "y": 0.8, "n": 3, "c": "#7f5aa8", "sz": 0.09, "d": 0.1},
		{"op": "poof", "at": "tgt", "y": 0.5, "c": "#b48cff", "d": 0.45},
		{"op": "rings", "at": "tgt", "y": 0.1, "n": 2, "gap": 0.12, "r": 0.8, "c": "#7f5aa8", "d": 0.45}]},
	"slime_berry": {"n": "딸기 퐁당", "m": "bounce", "snd": [["sk_boing", 0.0, 1.1], ["sk_splash", 0.45]], "fx": [
		{"op": "toss", "at": "tgt", "y": 0.3, "k": "berry", "c": "#ff4f6e", "s": 0.17, "life": 0.45},
		{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#ff6f8e", "#ffd1dc", "#ffe066"], "n": 14, "sz": 0.05, "up": 2.0, "sp": 1.6, "d": 0.45},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.8, "c": "#ff6f8e", "d": 0.45}]},
	"golden_goblin_midnight": {"n": "한밤의 별 동전", "m": "spin2", "snd": [["sk_gold", 0.0, 0.85], ["sk_crystal", 0.3, 1.2]], "fx": [
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#8a78d8", "r": 0.55, "h": 1.4},
		{"op": "burst", "at": "self", "y": 0.8, "c": ["#c8d2ff", "#e8eeff"], "n": 12, "sh": "coin", "sz": 0.09, "up": 3.0, "sp": 1.2, "g": 7.0, "life": 1.1},
		{"op": "burst", "at": "self", "y": 1.2, "c": ["#fff3a0", "#c8d2ff"], "n": 3, "sh": "star", "sz": 0.1, "up": 1.6, "sp": 0.8, "g": 1.0, "life": 1.3, "d": 0.25}]},
	"sphinx_starry": {"n": "별자리 수수께끼", "m": "float", "snd": [["sk_riddle", 0.0], ["sk_crystal", 0.5, 0.9]], "fx": [
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#8f9cf0", "r": 0.6, "h": 1.6, "life": 1.0},
		{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#fff3a0", "n": 5, "r": 0.8, "h": 0.9, "life": 0.9, "sh": "cyl", "d": 0.3},
		{"op": "skybeam", "at": "tgt", "y": 0.0, "c": "#fff3a0", "w": 0.22, "d": 0.45},
		{"op": "burst", "at": "tgt", "y": 1.1, "c": ["#fff3a0", "#ffffff"], "n": 4, "sh": "star", "sz": 0.1, "up": 1.4, "g": 1.5, "life": 1.2, "d": 0.5}]},
	"goblin_lord_gold": {"n": "황금 왕의 행차", "m": "slam", "snd": [["sk_royal", 0.0], ["sk_gold", 0.45], ["crit", 0.45]], "fx": [
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#ffe066", "r": 0.6, "h": 1.6, "life": 0.6},
		{"op": "slash", "at": "tgt", "y": 0.6, "r": 1.1, "w": 2.4, "c": "#ffe066", "d": 0.45},
		{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.3, "d": 0.45},
		{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#ffd35c", "#ffe9a0"], "n": 16, "sh": "coin", "sz": 0.09, "up": 3.0, "sp": 1.6, "g": 7.0, "life": 1.1, "d": 0.45},
		{"op": "rings", "at": "tgt", "y": 0.1, "n": 2, "gap": 0.12, "r": 1.3, "c": "#8a5ad8", "d": 0.5}]},
	"hobgoblin_knight": {"n": "황금 기사 돌격", "m": "dash", "snd": [["sk_gallop", 0.0, 1.1], ["sk_clang", 0.35]], "fx": [
		{"op": "dome", "at": "self", "y": 0.4, "r": 0.8, "c": "#ffd35c"},
		{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.9, "w": 2.0, "c": "#ffd35c", "d": 0.3},
		{"op": "slash", "at": "tgt", "y": 0.8, "r": 0.7, "w": 1.6, "c": "#ffffff", "d": 0.4},
		{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.0, "d": 0.35},
		{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ffd35c", "#ffffff"], "n": 10, "sh": "cube", "sz": 0.05, "toward": true, "sp": 2.5, "d": 0.35}]},
	"troll_snow": {"n": "눈덩이 쿵", "m": "throw", "snd": [["sk_pound", 0.5, 0.9], ["sk_crystal", 0.55, 1.3]], "fx": [
		{"op": "toss", "at": "tgt", "y": 0.3, "k": "snowball", "c": "#ffffff", "s": 0.3, "life": 0.45, "d": 0.05},
		{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#ffffff", "#e4eefa"], "n": 16, "sz": 0.07, "up": 2.2, "sp": 1.8, "d": 0.5},
		{"op": "burst", "at": "tgt", "y": 0.7, "c": ["#ffffff", "#cfe6ff"], "n": 5, "sh": "snowflake", "sz": 0.09, "up": 1.0, "g": 0.6, "life": 1.4, "d": 0.55},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.9, "c": "#8fb8e0", "d": 0.5}]},
	"wolf_rider_arctic": {"n": "눈보라 돌진", "m": "dash", "snd": [["sk_gallop", 0.0], ["sk_howl", 0.1, 1.15], ["sk_firefrost", 0.35]], "fx": [
		{"op": "cone", "at": "self", "y": 0.6, "c": ["#ffffff", "#bfe8ff", "#5ac8e0"], "n": 22, "spread": 0.6, "d": 0.1},
		{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.9, "w": 2.2, "c": "#bfe8ff", "d": 0.35},
		{"op": "pillars", "at": "tgt", "y": 0.0, "c": "#bfe8ff", "n": 6, "r": 0.7, "h": 0.55, "life": 0.9, "d": 0.4},
		{"op": "burst", "at": "tgt", "y": 0.8, "c": ["#ffffff", "#bfe8ff"], "n": 5, "sh": "snowflake", "sz": 0.08, "up": 1.0, "g": 0.6, "life": 1.3, "d": 0.4}]},
	# 시즌 스킨
	"goblin_archer_rudolph": {"n": "루돌프 빨간 코 화살", "m": "aim", "snd": [["sk_feather", 0.25], ["ss_jingle", 0.3]], "fx": [
		{"op": "sparkles", "at": "self", "y": 0.9, "c": "#ff3b3b", "n": 6, "spread": 0.2, "up": 0.6},
		{"op": "proj", "at": "tgt", "y": 0.7, "n": 3, "c": "#ff3b3b", "sz": 0.09, "d": 0.25},
		{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#ff3b3b", "#3fa65a", "#ffffff"], "n": 12, "sh": "cube", "sz": 0.05, "up": 2.0, "d": 0.5},
		{"op": "burst", "at": "tgt", "y": 0.9, "c": ["#ffffff"], "n": 3, "sh": "snowflake", "sz": 0.08, "up": 0.8, "g": 0.5, "life": 1.3, "d": 0.55},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.8, "c": "#3fa65a", "d": 0.5}]},
	"sand_golem_tree": {"n": "트리 점등", "m": "stomp", "snd": [["sk_stone", 0.0, 0.9], ["ss_jingle", 0.25]], "fx": [
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff5f6d", "r": 0.65, "h": 1.9, "life": 0.9},
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#ffe066", "r": 0.6, "h": 1.9, "life": 0.9, "d": 0.1},
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#5ac8e0", "r": 0.55, "h": 1.9, "life": 0.9, "d": 0.2},
		{"op": "skybeam", "at": "tgt", "y": 0.0, "c": "#ffe066", "w": 0.25, "d": 0.45},
		{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#e0404a", "#3fa65a", "#ffe066", "#ffffff"], "n": 14, "sz": 0.06, "up": 2.5, "d": 0.5},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 1.0, "c": "#3fa65a", "d": 0.5}]},
	"cave_bear_santa": {"n": "선물 보따리 쿵", "m": "leap", "snd": [["ss_jingle", 0.0], ["sk_pound", 0.6, 0.9], ["sk_hug", 0.65]], "fx": [
		{"op": "drop", "at": "tgt", "y": 0.0, "k": "gift", "c": "#e0404a", "s": 0.35, "h": 2.6, "life": 0.85, "d": 0.15},
		{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.1, "d": 0.6},
		{"op": "burst", "at": "tgt", "y": 0.9, "c": ["#ffffff"], "n": 6, "sh": "snowflake", "sz": 0.08, "up": 1.2, "g": 0.6, "life": 1.3, "d": 0.75},
		{"op": "stars", "at": "tgt", "y": 1.3, "d": 0.7}]},
	"mummy_franken": {"n": "번개 충전 펀치", "m": "roar", "snd": [["sk_bolt", 0.0, 0.9], ["sk_bolt", 0.4, 1.1], ["sk_bonk", 0.45]], "fx": [
		{"op": "skybeam", "at": "self", "y": 0.0, "c": "#d8ff6a", "w": 0.18},
		{"op": "sparkles", "at": "self", "y": 0.8, "c": "#d8ff6a", "n": 10, "spread": 0.4, "up": 0.8, "d": 0.1},
		{"op": "beam", "at": "mid", "y": 0.75, "c": "#d8ff6a", "w": 0.07, "d": 0.4},
		{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#d8ff6a", "#ffffff"], "n": 12, "sh": "cube", "sz": 0.04, "sp": 3.0, "up": 1.0, "d": 0.42},
		{"op": "stars", "at": "tgt", "y": 1.2, "d": 0.5}]},
	"bat_vampire": {"n": "흡혈 박쥐 떼", "m": "flap", "snd": [["ss_spooky", 0.0], ["sk_bite", 0.4]], "fx": [
		{"op": "burst", "at": "self", "y": 1.0, "c": ["#3a2a4a", "#5a3a6a"], "n": 4, "sh": "bat", "sz": 0.16, "toward": true, "sp": 3.0, "up": 0.8, "g": 0.5, "life": 0.6},
		{"op": "jaws", "at": "tgt", "y": 0.7, "c": "#d0304a", "d": 0.35},
		{"op": "beam", "at": "mid", "y": 0.9, "c": "#d0304a", "w": 0.06, "d": 0.55},
		{"op": "sparkles", "at": "self", "y": 0.5, "c": "#d0304a", "n": 8, "spread": 0.5, "up": 1.0, "d": 0.7}]},
	"wraith_wisp": {"n": "도깨비불 춤", "m": "float", "snd": [["ss_spooky", 0.0, 1.1], ["sk_shadow", 0.35]], "fx": [
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#b48cff", "r": 0.7, "h": 1.4, "life": 1.0},
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff9f1c", "r": 0.5, "h": 1.4, "life": 1.0, "d": 0.1},
		{"op": "proj", "at": "tgt", "y": 0.9, "n": 3, "c": "#b48cff", "sz": 0.12, "d": 0.35},
		{"op": "poof", "at": "tgt", "y": 0.5, "c": "#b48cff", "d": 0.62},
		{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#ff9f1c", "#b48cff"], "n": 10, "sz": 0.05, "up": 1.5, "g": -0.8, "life": 1.1, "d": 0.62}]},
	"slime_choco_berry": {"n": "초코 퐁듀 퐁당", "m": "bounce", "snd": [["sk_boing", 0.0], ["sk_splash", 0.45, 0.9], ["ss_heart", 0.55]], "fx": [
		{"op": "toss", "at": "tgt", "y": 0.3, "k": "berry", "c": "#ff4f6e", "s": 0.16, "life": 0.45},
		{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#6a3a2a", "#8a4a32", "#ffb3cf"], "n": 16, "sz": 0.06, "up": 2.0, "sp": 1.6, "d": 0.45},
		{"op": "burst", "at": "tgt", "y": 0.8, "c": ["#ff8fb8"], "n": 1, "sh": "heart", "sz": 0.13, "up": 1.2, "sp": 0.2, "g": -0.4, "life": 1.2, "d": 0.5},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.8, "c": "#ffb3cf", "d": 0.45}]},
	"vulture_cupid": {"n": "사랑의 화살", "m": "aim", "snd": [["sk_feather", 0.0, 1.2], ["sk_javelin", 0.25, 1.25], ["ss_heart", 0.55]], "fx": [
		{"op": "spear", "at": "tgt", "y": 0.45, "shaft": "#fff0f6", "tip": "#ff5fa2", "len": 0.55, "life": 0.9, "d": 0.2},
		{"op": "burst", "at": "tgt", "y": 0.8, "c": ["#ff8fb8", "#ff5fa2"], "n": 2, "sh": "heart", "sz": 0.12, "up": 1.4, "sp": 0.5, "g": -0.3, "life": 1.3, "d": 0.5},
		{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#ffffff", "#ffd1dc"], "n": 8, "sh": "petal", "sz": 0.05, "up": 1.2, "g": 1.0, "life": 1.2, "d": 0.5},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.7, "c": "#ffb3d1", "d": 0.5}]},
	"slann_heart_king": {"n": "하트 왕의 축복", "m": "float", "snd": [["sk_meditate", 0.0, 1.1], ["ss_heart", 0.4]], "fx": [
		{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff8fb8", "r": 0.7, "h": 1.6, "life": 1.0},
		{"op": "dome", "at": "self", "y": 0.4, "r": 1.2, "c": "#ffb3d1", "d": 0.2},
		{"op": "skybeam", "at": "tgt", "y": 0.0, "c": "#ff8fb8", "w": 0.25, "d": 0.4},
		{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff8fb8", "#ff5fa2", "#ffd1dc"], "n": 3, "sh": "heart", "sz": 0.12, "up": 1.6, "sp": 0.8, "g": -0.3, "life": 1.3, "d": 0.45},
		{"op": "rings", "at": "tgt", "y": 0.1, "n": 2, "gap": 0.12, "r": 0.9, "c": "#ff8fb8", "d": 0.45}]},
	"wild_macaron": {"n": "마카롱 탑 쌓기", "m": "spin2", "snd": [["sk_boing", 0.0, 1.3], ["ss_candy", 0.3]], "fx": [
		{"op": "burst", "at": "self", "y": 1.1, "c": ["#ffd6e6", "#b8e8d0", "#c8d2ff"], "n": 3, "sh": "macaron", "sz": 0.13, "up": 2.4, "sp": 0.8, "g": 5.0, "life": 1.1},
		{"op": "toss", "at": "tgt", "y": 0.3, "k": "macaron", "c": "#b8e8d0", "s": 0.18, "life": 0.45, "d": 0.2},
		{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#fff0f6", "#b8e8d0", "#ffd6e6"], "n": 12, "sh": "cube", "sz": 0.04, "up": 2.0, "d": 0.65},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.8, "c": "#b8e8d0", "d": 0.65}]},
	"sand_snake_marshmallow": {"n": "말랑 마시멜로 휘감기", "m": "coil", "snd": [["sk_hiss", 0.0, 1.3], ["sk_wrap", 0.3], ["ss_candy", 0.5]], "fx": [
		{"op": "rings", "at": "tgt", "y": 0.3, "n": 3, "gap": 0.12, "r": 0.6, "c": "#fff8f0", "d": 0.25},
		{"op": "rings", "at": "tgt", "y": 0.6, "n": 3, "gap": 0.12, "r": 0.5, "c": "#ffd6e6", "d": 0.35},
		{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#fff8f0", "#ffd6e6"], "n": 6, "sh": "marsh", "sz": 0.07, "up": 1.5, "d": 0.55},
		{"op": "sparkles", "at": "tgt", "y": 0.4, "c": "#ffd6e6", "n": 8, "spread": 0.5, "up": 1.0, "d": 0.6}]},
	"skink_lollipop": {"n": "막대사탕 휙", "m": "throw", "snd": [["sk_javelin", 0.25, 1.3], ["ss_candy", 0.5]], "fx": [
		{"op": "toss", "at": "tgt", "y": 0.35, "k": "lollipop", "c": "#ff8fb8", "s": 0.24, "life": 0.45, "hide": true, "d": 0.25},
		{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#ff8fb8", "#ffffff", "#b8e8d0"], "n": 14, "sh": "cube", "sz": 0.045, "up": 2.2, "d": 0.7},
		{"op": "ring", "at": "tgt", "y": 0.05, "r": 0.8, "c": "#ff8fb8", "d": 0.7},
		{"op": "sparkles", "at": "tgt", "y": 0.4, "c": "#ffffff", "n": 8, "spread": 0.5, "up": 1.0, "d": 0.75}]},
}

## ── 스킨 상시 효과 ── mote: 몸 주변에 은은히 떠다니는 작은 알갱이 색 / fall: 위에서 내림(눈) /
## prop: 가끔(4~7초에 하나) 떠오르는 작은 소품 (시즌 스킨만) / floor: 발밑에 은은한 빛 / kill: 이 스킨이 처치했을 때
const SKIN_LOOK := {
	"goblin_festival": {"mote": ["#ff8fb8", "#ffd1dc"], "floor": "#ff8fb8", "kill": "petal"},
	"mummy_sundial": {"mote": ["#ffe9a0", "#ffd35c"], "floor": "#ffd35c", "kill": "gold"},
	"orc_kid_drummer": {"mote": ["#ffb627", "#ff5f6d"], "floor": "#ffb627", "kill": "confetti"},
	"bat_crystal": {"mote": ["#a0e0ff", "#ffffff"], "floor": "#a0e0ff", "kill": "gem"},
	"turtle_lotus": {"mote": ["#ff9ec4", "#ffd1dc"], "floor": "#ff9ec4", "kill": "petal"},
	"wild_joker": {"mote": ["#b48cff", "#ff5f6d"], "floor": "#7f5aa8", "kill": "card"},
	"slime_berry": {"mote": ["#ff6f8e", "#ffe066"], "floor": "#ff6f8e", "kill": "berry"},
	"golden_goblin_midnight": {"mote": ["#c8d2ff", "#fff3a0"], "floor": "#8a78d8", "kill": "star"},
	"sphinx_starry": {"mote": ["#fff3a0", "#c8d2ff"], "floor": "#8f9cf0", "kill": "star"},
	"goblin_lord_gold": {"mote": ["#ffe066", "#ffe9a0"], "floor": "#ffe066", "kill": "gold"},
	"hobgoblin_knight": {"mote": ["#ffd35c", "#ffffff"], "floor": "#ffd35c", "kill": "gold"},
	"troll_snow": {"mote": ["#ffffff", "#e4eefa"], "fall": true, "floor": "#bfe0ff", "kill": "snow"},
	"wolf_rider_arctic": {"mote": ["#ffffff", "#bfe8ff"], "fall": true, "floor": "#5ac8e0", "kill": "snow"},
	"goblin_archer_rudolph": {"mote": ["#ffffff", "#e8f4ff"], "fall": true, "prop": "snowflake", "floor": "#e0404a", "kill": "xmas"},
	"sand_golem_tree": {"mote": ["#ffffff", "#e8f4ff"], "fall": true, "prop": "snowflake", "floor": "#ffe066", "kill": "xmas"},
	"cave_bear_santa": {"mote": ["#ffffff", "#e8f4ff"], "fall": true, "prop": "snowflake", "floor": "#e0404a", "kill": "xmas"},
	"mummy_franken": {"mote": ["#b48cff", "#d8ff6a"], "prop": "pumpkin", "floor": "#b48cff", "kill": "spooky"},
	"bat_vampire": {"mote": ["#b48cff", "#d0304a"], "prop": "bat", "floor": "#b48cff", "kill": "bats"},
	"wraith_wisp": {"mote": ["#b48cff", "#ff9f1c"], "prop": "pumpkin", "floor": "#b48cff", "kill": "spooky"},
	"slime_choco_berry": {"mote": ["#ff8fb8", "#ffd1dc"], "prop": "heart", "floor": "#ff8fb8", "kill": "heart"},
	"vulture_cupid": {"mote": ["#ff8fb8", "#ffffff"], "prop": "heart", "floor": "#ffb3d1", "kill": "heart"},
	"slann_heart_king": {"mote": ["#ff8fb8", "#ffd1dc"], "prop": "heart", "floor": "#ff5fa2", "kill": "heart"},
	"wild_macaron": {"mote": ["#b8e8d0", "#ffd6e6", "#c8d2ff"], "prop": "candy", "floor": "#b8e8d0", "kill": "candy"},
	"sand_snake_marshmallow": {"mote": ["#fff8f0", "#ffd6e6"], "prop": "candy", "floor": "#ffd6e6", "kill": "candy"},
	"skink_lollipop": {"mote": ["#ff8fb8", "#b8e8d0"], "prop": "candy", "floor": "#ff8fb8", "kill": "candy"},
}

## 처치 연출: 쓰러진 자리에서 스킨 테마로 펑 (소품은 많아야 하나)
const KILL_FX := {
	"petal": [{"op": "burst", "c": ["#ff8fb8", "#ffd1dc", "#ffffff"], "n": 14, "sh": "petal", "sz": 0.07, "up": 1.6, "g": 1.2, "life": 1.4}],
	"gold": [{"op": "burst", "c": ["#ffd35c", "#ffe9a0"], "n": 12, "sh": "coin", "sz": 0.08, "up": 2.8, "g": 7.0, "life": 1.1}, {"op": "sparkles", "c": "#ffe066", "n": 8}],
	"confetti": [{"op": "burst", "c": ["#ff5f6d", "#ffb627", "#ffffff", "#5ac8e0"], "n": 18, "sh": "cube", "sz": 0.045, "up": 3.0, "g": 4.0, "life": 1.3}],
	"gem": [{"op": "burst", "c": ["#a0e0ff", "#ffffff"], "n": 6, "sh": "gem", "sz": 0.07, "up": 2.4, "g": 6.0, "life": 1.0}, {"op": "sparkles", "c": "#a0e0ff", "n": 8}],
	"card": [{"op": "burst", "c": ["#ffffff", "#ffffff", "#7f5aa8"], "n": 6, "sh": "card", "sz": 0.14, "up": 2.2, "g": 2.0, "life": 1.0}],
	"berry": [{"op": "burst", "c": ["#ff6f8e", "#ffd1dc", "#ffe066"], "n": 14, "sz": 0.05, "up": 2.0}, {"op": "burst", "c": ["#ff4f6e"], "n": 1, "sh": "berry", "sz": 0.12, "up": 2.4, "sp": 0.3, "g": 6.0, "life": 1.0}],
	"star": [{"op": "burst", "c": ["#fff3a0", "#c8d2ff"], "n": 3, "sh": "star", "sz": 0.09, "up": 1.6, "g": 0.8, "life": 1.3}, {"op": "sparkles", "c": "#fff3a0", "n": 8}],
	"snow": [{"op": "burst", "c": ["#ffffff", "#e4eefa"], "n": 12, "sz": 0.06, "up": 2.0}, {"op": "burst", "c": ["#ffffff"], "n": 3, "sh": "snowflake", "sz": 0.08, "up": 1.0, "g": 0.5, "life": 1.4}],
	"xmas": [{"op": "burst", "c": ["#e0404a", "#3fa65a", "#ffe066", "#ffffff"], "n": 16, "sh": "cube", "sz": 0.045, "up": 2.8, "g": 4.5, "life": 1.2}, {"op": "burst", "c": ["#ffffff"], "n": 2, "sh": "snowflake", "sz": 0.08, "up": 1.0, "g": 0.5, "life": 1.4}],
	"spooky": [{"op": "poof", "c": "#b48cff"}, {"op": "burst", "c": ["#ff9f1c"], "n": 1, "sh": "pumpkin", "sz": 0.13, "up": 2.4, "sp": 0.2, "g": 6.0, "life": 1.1}, {"op": "burst", "c": ["#ff9f1c", "#b48cff"], "n": 8, "sz": 0.04, "up": 1.2, "g": -0.8, "life": 1.1}],
	"bats": [{"op": "poof", "c": "#7f3fd0"}, {"op": "burst", "c": ["#3a2a4a"], "n": 3, "sh": "bat", "sz": 0.12, "up": 1.6, "sp": 1.6, "g": -1.5, "life": 1.1}],
	"heart": [{"op": "burst", "c": ["#ff8fb8", "#ff5fa2"], "n": 2, "sh": "heart", "sz": 0.11, "up": 1.5, "sp": 0.6, "g": -0.3, "life": 1.3}, {"op": "burst", "c": ["#ffd1dc", "#ffffff"], "n": 10, "sz": 0.04, "up": 1.8}],
	"candy": [{"op": "burst", "c": ["#b8e8d0", "#ffd6e6", "#c8d2ff", "#ffffff"], "n": 14, "sh": "cube", "sz": 0.04, "up": 2.4}, {"op": "burst", "c": ["#ff8fb8"], "n": 1, "sh": "candy", "sz": 0.11, "up": 2.4, "sp": 0.3, "g": 6.0, "life": 1.0}],
}

static func look(skin_id: String) -> Dictionary:
	return SKIN_LOOK.get(skin_id, {})

## 스킨 입은 유닛이 처치했을 때 쓰러진 자리 연출. 연출했으면 true
static func kill_fx(fx_node: Fx, at: Vector3, skin_id: String) -> bool:
	var k: String = look(skin_id).get("kill", "")
	if k == "" or not KILL_FX.has(k) or not is_instance_valid(fx_node):
		return false
	for s in KILL_FX[k]:
		var ss: Dictionary = (s as Dictionary).duplicate()
		ss["at"] = "self"
		ss["y"] = 0.4
		_step(fx_node, ss, at, at + Vector3(0, 0, 1))
	Audio.sfx("ss_skin", randf_range(0.95, 1.1), -4.0, 60)
	return true

static func variants(def_id: String) -> Array:
	return STYLES.get(def_id, [])

static func style(def_id: String) -> Dictionary:
	var v := variants(def_id)
	if v.is_empty():
		return {}
	var i: int = force_variant if force_variant >= 0 else int(PICK.get(def_id, 0))
	return v[clampi(i, 0, v.size() - 1)]

static func season_of(skin_id: String) -> String:
	if skin_id == "":
		return ""
	return str(Cosmetics.skin(skin_id).get("src", {}).get("season", ""))

## 스킬 연출 재생. fx_node: 이펙트 노드, view: 시전자 모습(없어도 됨), a/b: 시전자·대상 바닥 위치(b 없으면 앞쪽)
## mimic: 조커가 따라 한 유닛 id → 그 유닛 연출 + 🃏
static func play(fx_node: Fx, view: UnitView, a: Vector3, b, def_id: String, skin_id := "", mimic := "", with_sound := true) -> bool:
	var st: Dictionary = style(mimic) if mimic != "" else (SKIN_STYLES[skin_id] if SKIN_STYLES.has(skin_id) else style(def_id))
	if st.is_empty():
		return false
	var fwd := Vector3(0, 0, 1)
	if view:
		fwd = Vector3(sin(view.facing), 0, cos(view.facing))
	var bp: Vector3 = b if b != null else a + fwd * 1.6
	if view:
		view.cast(str(st.get("m", "")))
	var tree := fx_node.get_tree()
	var steps: Array = (st.get("fx", []) as Array).duplicate()
	var snds: Array = (st.get("snd", []) as Array).duplicate()
	if mimic != "":
		steps.append({"op": "burst", "at": "self", "y": 1.2, "c": ["#ffffff", "#ffffff", "#ff5f6d"], "n": 5, "sh": "card", "sz": 0.15, "g": 2.0, "up": 2.0, "sp": 0.9, "life": 0.9})
	var pitch := 1.0
	if view:
		pitch = clampf(sqrt(Audio.voice_pitch(def_id)), 0.85, 1.2)
	for sd in snds if with_sound else []:
		_later(tree, float(sd[1]) if sd.size() > 1 else 0.0, func(): Audio.sfx(str(sd[0]), pitch * (float(sd[2]) if sd.size() > 2 else 1.0), 0.0, 40))
	for s in steps:
		_later(tree, float(s.get("d", 0.0)), func(): _step(fx_node, s, a, bp, view))
	return true

static func _later(tree: SceneTree, d: float, f: Callable) -> void:
	if d <= 0.0:
		f.call()
	else:
		tree.create_timer(d, false).timeout.connect(f)

static func _step(fx: Fx, s: Dictionary, a: Vector3, b: Vector3, view: UnitView = null) -> void:
	if not is_instance_valid(fx):
		return
	var at_s: String = s.get("at", "self")
	var base: Vector3 = a if at_s == "self" else (b if at_s == "tgt" else (a + b) / 2.0)
	var y: float = s.get("y", 0.5)
	var p := base + Vector3(0, y, 0)
	var dir := (b - a)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, 1)
	var c: String = str(s.get("c", "#ffffff")) if not (s.get("c") is Array) else "#ffffff"
	var n: int = s.get("n", 1)
	match str(s.op):
		"burst":
			var cols: Array = s.c if s.get("c") is Array else [c]
			fx.burst(p, cols, n if s.has("n") else 10, float(s.get("sp", 1.6)), float(s.get("up", 1.8)), float(s.get("g", 5.0)), float(s.get("sz", 0.07)), float(s.get("life", 0.9)), str(s.get("sh", "ball")), dir if s.get("toward", false) else Vector3.ZERO)
		"ring":
			fx.ring(p, float(s.get("r", 1.0)), c)
		"rings":
			for i in n:
				var r: float = float(s.get("r", 1.0)) * (0.7 + 0.3 * i)
				fx.get_tree().create_timer(float(s.get("gap", 0.15)) * i + 0.001, false).timeout.connect(func():
					if is_instance_valid(fx): fx.ring(p, r, c))
		"slash":
			var from_self := at_s == "self"
			fx.slash(p, dir if from_self else -dir, c, float(s.get("r", 0.7)), float(s.get("w", 1.6)), 1.7)
		"beam":
			fx.beam(a + Vector3(0, y, 0), b + Vector3(0, y, 0), c, float(s.get("w", 0.08)))
		"proj":
			var side := dir.cross(Vector3.UP).normalized()
			var from := a + Vector3(0, y, 0)
			for i in n:
				var spread := (i - (n - 1) / 2.0) * 0.45
				var to := b + Vector3(0, y, 0) + side * spread
				fx.projectile(from, to, c, 0.26, float(s.get("sz", 0.1)))
		"spiral":
			fx.spiral(p, c, float(s.get("r", 0.5)), float(s.get("h", 1.2)), float(s.get("life", 0.9)), int(s.get("n", 14)), float(s.get("sz", 0.06)))
		"pillars":
			fx.pillars(p, c, n if s.has("n") else 6, float(s.get("r", 0.7)), float(s.get("h", 0.6)), float(s.get("life", 1.0)), str(s.get("sh", "cube")))
		"cone":
			var cols: Array = s.c if s.get("c") is Array else [c]
			fx.cone(p, b + Vector3(0, 0.5, 0), cols, n if s.has("n") else 18, float(s.get("spread", 0.5)))
		"dome":
			fx.dome(p, float(s.get("r", 1.0)), c)
		"shock":
			fx.shock(p, float(s.get("r", 1.0)))
		"web":
			fx.web(p, float(s.get("r", 0.7)))
		"jaws":
			fx.jaws(p, -dir, c, float(s.get("s", 0.5)))
		"stars":
			fx.stars(p, 1.0)
		"sparkles":
			fx.sparkles(p, c, n if s.has("n") else 8, float(s.get("spread", 0.5)), 0.8, float(s.get("up", 1.1)))
		"poof":
			fx.poof(p, c)
		"spear": # 손에 든 창을 진짜로 던짐: 손의 무기를 숨기고 창이 날아가 꽂힘
			var from := a + Vector3(0, 0.8, 0)
			var life: float = s.get("life", 0.95)
			if view and is_instance_valid(view):
				from = view.hand_pos()
				view.hide_weapon(life * 0.9)
			fx.spear(from, p, life, str(s.get("shaft", "#a8783a")), str(s.get("tip", "#e8eef8")), float(s.get("len", 0.75)))
		"toss": # 소품을 던져 대상에서 톡 (hide: 손에 든 무기를 던진 것처럼 숨김)
			var from := a + Vector3(0, 0.8, 0) + dir * 0.2
			if view and is_instance_valid(view):
				from = view.hand_pos()
				if s.get("hide", false):
					view.hide_weapon(0.9)
			fx.toss(from, p, str(s.get("k", "snowball")), c, float(s.get("s", 0.2)), float(s.get("life", 0.45)))
		"drop":
			fx.drop(p, str(s.get("k", "gift")), c, float(s.get("s", 0.35)), float(s.get("h", 2.6)), float(s.get("life", 0.8)))
		"bubble":
			var fwd: float = s.get("fwd", 0.3)
			fx.bubble(p + dir * fwd, c, float(s.get("s", 0.22)), float(s.get("life", 1.1)))
		"lips":
			fx.lips(p)
		"skybeam": # 하늘에서 대상에게 내리꽂는 빛기둥
			fx.beam(p + Vector3(0, 4.5, 0), p, c, float(s.get("w", 0.25)), 0.5)
			fx.ring(p + Vector3(0, 0.05, 0), 0.9, c)
