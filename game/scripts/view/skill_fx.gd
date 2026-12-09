# 유닛별 스킬 연출: 몸동작(UnitView.cast) + 이펙트(Fx) + 소리를 한 묶음으로.
# 유닛마다 시안 A/B/C 를 두고 게임은 PICK(없으면 A)을 쓴다. 시안 비교는 scenes/skill_sheet.tscn.
# 스킨을 입었으면 그 위에 스킨 장식(시즌이면 더 화려하게: 눈송이·박쥐·하트·사탕 + 시즌 소리)을 덧입힌다.
#
# 이펙트 한 단계 = {"op": 종류, "at": "self"|"tgt"|"mid", "y": 높이, "d": 지연(초), ...}
#   emoji t 글자 · s 크기 · n 개수 · rise · life      burst c 색들 · n · sp · up · g · sz · sh(ball/cube/flake/coin) · toward
#   ring r c · rings n gap r c · slash r w c · beam c w · proj c n sz t(이모지) · spiral c r h · pillars c n r h sh
#   cone c n spread · dome r c · shock r · web r · jaws c s · stars · sparkles c n spread up · poof c
class_name SkillFx
extends RefCounted

## 게임에서 쓸 시안 (유닛 id → 0/1/2). 없으면 0(A)
static var PICK := {}
## 시안 비교 화면에서 강제로 고를 때 (-1 = PICK 따름)
static var force_variant := -1

const GREEN := "#6fe08a"
const EMOJI_SCALE := 1.35
const GOLD := "#ffd35c"

const STYLES := {
	# ───────── 초원 (고블린) ─────────
	"goblin": [
		{"n": "장난감 칼 내려베기", "m": "swing", "snd": [["sk_toy", 0.12]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.6, "w": 1.6, "c": "#ffe08a", "d": 0.22},
			{"op": "emoji", "at": "tgt", "y": 1.0, "t": "💥", "s": 0.5, "d": 0.22}]},
		{"n": "세 번 콕콕 찌르기", "m": "jab", "snd": [["sk_toy", 0.0], ["sk_toy", 0.27, 1.15]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.5, "r": 0.45, "w": 1.0, "c": "#ffe08a", "d": 0.12},
			{"op": "slash", "at": "tgt", "y": 0.7, "r": 0.45, "w": 1.0, "c": "#ffe08a", "d": 0.4},
			{"op": "burst", "at": "tgt", "y": 0.6, "c": ["#ff8a8a", "#ffffff"], "n": 6, "sz": 0.05, "d": 0.4}]},
		{"n": "빙글 칼춤", "m": "spin2", "snd": [["sk_toy", 0.05], ["sk_strike", 0.3]], "fx": [
			{"op": "slash", "at": "self", "y": 0.5, "r": 0.7, "w": 6.2, "c": "#ffe08a", "d": 0.1},
			{"op": "emoji", "at": "self", "y": 1.4, "t": "⚔", "s": 0.45, "d": 0.1}]},
	],
	"goblin_archer": [
		{"n": "솔방울 세 발", "m": "aim", "snd": [["sk_pinecone", 0.28]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.6, "t": "🌰", "n": 3, "sz": 0.35, "d": 0.28},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#a8652e", "#d9b48f"], "n": 10, "sh": "cube", "sz": 0.05, "d": 0.55}]},
		{"n": "하늘로 쏘아 솔방울 비", "m": "flap", "snd": [["sk_pinecone", 0.15], ["sk_pinecone", 0.5, 0.9]], "fx": [
			{"op": "emoji", "at": "tgt", "y": 2.2, "t": "🌰", "s": 0.4, "n": 4, "rise": -1.8, "life": 0.6, "d": 0.45},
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
			{"op": "emoji", "at": "tgt", "y": 1.0, "t": "💨", "s": 0.5, "d": 0.2},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.3}]},
		{"n": "아우~ 울부짖고 돌격", "m": "roar", "snd": [["sk_howl", 0.0], ["sk_pound", 0.7]], "fx": [
			{"op": "rings", "at": "self", "y": 1.0, "n": 3, "gap": 0.12, "r": 0.9, "c": "#e8d2b8"},
			{"op": "emoji", "at": "self", "y": 1.7, "t": "🐺", "s": 0.5},
			{"op": "shock", "at": "tgt", "y": 0.1, "r": 1.0, "d": 0.7}]},
	],
	"hobgoblin": [
		{"n": "냄비뚜껑 쾅 방어", "m": "curl", "snd": [["sk_clang", 0.3]], "fx": [
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#bfe8ff", "d": 0.3},
			{"op": "emoji", "at": "self", "y": 1.5, "t": "🛡", "s": 0.5, "d": 0.3},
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
			{"op": "emoji", "at": "tgt", "y": 0.3, "t": "🍄", "s": 0.45, "n": 3, "rise": 0.5, "d": 0.25},
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#b07cd8", "#9be36a"], "n": 12, "sz": 0.05, "up": 1.2, "g": 1.0, "d": 0.3}]},
		{"n": "보라 연기 나선", "m": "float", "snd": [["sk_mushroom", 0.1], ["sk_dot", 0.5]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.1, "c": "#b07cd8", "r": 0.55, "h": 1.5},
			{"op": "proj", "at": "tgt", "y": 0.6, "c": "#b07cd8", "sz": 0.16, "d": 0.5},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#b07cd8", "#9be36a"], "n": 10, "sz": 0.06, "g": 1.0, "d": 0.75}]},
		{"n": "주문 끄덕끄덕", "m": "nod", "snd": [["sk_riddle", 0.0, 1.3], ["sk_mushroom", 0.45]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.7, "c": "#b07cd8", "w": 0.07, "d": 0.35},
			{"op": "emoji", "at": "tgt", "y": 1.2, "t": "🍄", "s": 0.5, "d": 0.45}]},
	],
	"golden_goblin": [
		{"n": "동전 분수", "m": "bounce", "snd": [["sk_gold", 0.1], ["sk_gold", 0.45, 1.2]], "fx": [
			{"op": "burst", "at": "self", "y": 0.8, "c": ["#ffd35c", "#ffb627"], "n": 14, "sh": "coin", "sz": 0.09, "up": 3.2, "sp": 1.2, "g": 7.0, "life": 1.1},
			{"op": "emoji", "at": "self", "y": 1.5, "t": "🪙", "s": 0.5, "d": 0.1}]},
		{"n": "반짝 회전", "m": "spin2", "snd": [["sk_gold", 0.0]], "fx": [
			{"op": "sparkles", "at": "self", "y": 0.9, "c": GOLD, "n": 12, "spread": 0.7, "up": 1.2},
			{"op": "emoji", "at": "self", "y": 1.5, "t": "💰", "s": 0.5, "d": 0.2}]},
		{"n": "에헴 인사", "m": "nod", "snd": [["sk_gold", 0.2, 0.9]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.4, "t": "🪙", "s": 0.4, "n": 3, "rise": 0.8, "d": 0.2},
			{"op": "ring", "at": "self", "y": 0.2, "r": 1.0, "c": GOLD}]},
	],
	"troll": [
		{"n": "꾸벅 낮잠", "m": "nap", "snd": [["sk_snore", 0.15]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.5, "t": "💤", "s": 0.5, "n": 3, "rise": 0.9, "life": 1.3, "d": 0.15},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 10, "spread": 0.6, "up": 1.0, "d": 0.5}]},
		{"n": "기지개 쭉", "m": "roar", "snd": [["sk_snore", 0.0, 1.2], ["sk_heal", 0.5]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.6, "t": "😪", "s": 0.5},
			{"op": "spiral", "at": "self", "y": 0.1, "c": GREEN, "r": 0.6, "h": 1.3, "d": 0.4}]},
		{"n": "웅크려 쿨쿨", "m": "curl", "snd": [["sk_snore", 0.1, 0.85]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.2, "t": "💤", "s": 0.45, "d": 0.2},
			{"op": "dome", "at": "self", "y": 0.4, "r": 0.9, "c": "#a8f0b0", "d": 0.3}]},
	],
	"goblin_lord": [
		{"n": "왕의 두 바퀴 회전베기", "m": "spin2", "snd": [["sk_royal", 0.0], ["sk_cleave", 0.2]], "fx": [
			{"op": "slash", "at": "self", "y": 0.5, "r": 1.1, "w": 6.2, "c": GOLD, "d": 0.1},
			{"op": "slash", "at": "self", "y": 0.6, "r": 1.4, "w": 6.2, "c": "#d94f5c", "d": 0.3},
			{"op": "emoji", "at": "self", "y": 1.7, "t": "👑", "s": 0.5}]},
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
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#f2e6c9", "r": 0.7, "h": 1.0, "n": 14},
			{"op": "emoji", "at": "self", "y": 1.4, "t": "🩹", "s": 0.45, "d": 0.3}]},
		{"n": "움츠려 재생", "m": "curl", "snd": [["sk_heal", 0.25]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.3, "t": "🩹", "s": 0.45, "n": 2, "d": 0.2},
			{"op": "ring", "at": "self", "y": 0.2, "r": 0.9, "c": GREEN, "d": 0.3}]},
	],
	"sand_snake": [
		{"n": "똬리 틀고 앙", "m": "coil", "snd": [["sk_hiss", 0.0], ["sk_bite", 0.3]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.45, "d": 0.3},
			{"op": "burst", "at": "tgt", "y": 0.4, "c": ["#9be36a"], "n": 7, "sz": 0.05, "g": 0.5, "up": 0.8, "d": 0.4}]},
		{"n": "쉬익 돌진", "m": "dash", "snd": [["sk_hiss", 0.0, 1.2], ["sk_bite", 0.22]], "fx": [
			{"op": "emoji", "at": "tgt", "y": 1.0, "t": "😋", "s": 0.45, "d": 0.25},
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
			{"op": "emoji", "at": "tgt", "y": 1.1, "t": "💫", "s": 0.5, "d": 0.55},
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
			{"op": "emoji", "at": "self", "y": 1.7, "t": "🏰", "s": 0.55, "d": 0.3},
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
			{"op": "emoji", "at": "tgt", "y": 1.4, "t": "❓", "s": 0.6, "n": 3, "rise": 0.4, "life": 1.2, "d": 0.2},
			{"op": "beam", "at": "tgt", "y": 0.9, "c": "#4a7fd1", "w": 0.06, "d": 0.45},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.5}]},
		{"n": "둥실 신탁", "m": "float", "snd": [["sk_riddle", 0.0, 0.9]], "fx": [
			{"op": "rings", "at": "self", "y": 0.3, "n": 3, "gap": 0.18, "r": 1.0, "c": "#4a7fd1"},
			{"op": "emoji", "at": "tgt", "y": 1.4, "t": "❓", "s": 0.6, "d": 0.5}]},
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
			{"op": "emoji", "at": "tgt", "y": 1.1, "t": "💫", "s": 0.5, "d": 0.3},
			{"op": "shock", "at": "tgt", "y": 0.5, "r": 0.5, "d": 0.3},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.35}]},
		{"n": "통통 박치기", "m": "bounce", "snd": [["sk_bonk", 0.3], ["sk_bonk", 0.6, 1.2]], "fx": [
			{"op": "emoji", "at": "tgt", "y": 1.1, "t": "💢", "s": 0.45, "d": 0.3},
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
			{"op": "emoji", "at": "self", "y": 1.6, "t": "💪", "s": 0.5},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#9ab5e0", "d": 0.4}]},
		{"n": "쿵쿵 발 구르기", "m": "stomp", "snd": [["sk_pound", 0.25], ["sk_pound", 0.6, 1.1]], "fx": [
			{"op": "shock", "at": "self", "y": 0.05, "r": 0.8, "d": 0.25},
			{"op": "dome", "at": "self", "y": 0.4, "r": 1.0, "c": "#9ab5e0", "d": 0.6}]},
	],
	"orc_savage": [
		{"n": "투덜 도끼 내려찍기", "m": "swing", "snd": [["sk_axe", 0.2]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.6, "t": "💢", "s": 0.45},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.7, "w": 1.8, "c": "#ff5f6d", "d": 0.22},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#ff5f6d"], "n": 8, "sz": 0.05, "d": 0.25}]},
		{"n": "포효 후 도끼질", "m": "roar", "snd": [["sk_roar", 0.0, 1.2], ["sk_axe", 0.6]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.6, "t": "😤", "s": 0.5},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.7, "w": 1.8, "c": "#ff5f6d", "d": 0.6}]},
		{"n": "돌진 엑스베기", "m": "dash", "snd": [["sk_axe", 0.15], ["sk_axe", 0.3, 1.15]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.5, "r": 0.6, "w": 1.6, "c": "#ff5f6d", "d": 0.15},
			{"op": "slash", "at": "tgt", "y": 0.8, "r": 0.6, "w": 1.6, "c": "#ff5f6d", "d": 0.3}]},
	],
	"orc_shaman": [
		{"n": "전투의 북 둥둥", "m": "drum", "snd": [["sk_drum", 0.0]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.5, "t": "🥁", "s": 0.5},
			{"op": "rings", "at": "self", "y": 0.2, "n": 4, "gap": 0.18, "r": 1.6, "c": "#ffb21e"},
			{"op": "sparkles", "at": "self", "y": 0.2, "c": "#ffb21e", "n": 10, "spread": 0.9, "d": 0.5}]},
		{"n": "통통 흥겨운 북", "m": "bounce", "snd": [["sk_drum", 0.0, 1.15]], "fx": [
			{"op": "rings", "at": "self", "y": 0.2, "n": 3, "gap": 0.3, "r": 1.6, "c": "#ffb21e"},
			{"op": "emoji", "at": "self", "y": 1.5, "t": "🎵", "s": 0.45, "n": 3, "d": 0.2}]},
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
			{"op": "emoji", "at": "self", "y": 1.4, "t": "🌑", "s": 0.45},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.7, "w": 2.0, "c": "#c48aff", "d": 0.55}]},
	],
	"orc_chieftain": [
		{"n": "족장의 함성", "m": "roar", "snd": [["sk_roar", 0.0, 0.85], ["sk_shield", 0.45]], "fx": [
			{"op": "rings", "at": "self", "y": 1.1, "n": 4, "gap": 0.12, "r": 1.3, "c": "#d9a441"},
			{"op": "emoji", "at": "self", "y": 1.9, "t": "📢", "s": 0.55},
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
			{"op": "emoji", "at": "self", "y": 1.2, "t": "💧", "s": 0.45, "d": 0.45},
			{"op": "ring", "at": "self", "y": 0.05, "r": 1.0, "c": "#7cc8ff", "d": 0.45}]},
	],
	"bat": [
		{"n": "쪼옥 뽀뽀", "m": "kiss", "snd": [["sk_smooch", 0.25]], "fx": [
			{"op": "emoji", "at": "tgt", "y": 1.0, "t": "💋", "s": 0.5, "d": 0.25},
			{"op": "emoji", "at": "tgt", "y": 1.2, "t": "💕", "s": 0.35, "n": 2, "d": 0.4}]},
		{"n": "날아들어 쪽", "m": "flap", "snd": [["sk_feather", 0.0, 1.4], ["sk_smooch", 0.45]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.9, "t": "💋", "sz": 0.4, "d": 0.3},
			{"op": "burst", "at": "tgt", "y": 0.8, "c": ["#f29bb2", "#ffd1dc"], "n": 8, "sz": 0.05, "g": 1.0, "d": 0.6}]},
		{"n": "빙글 윙크", "m": "spin2", "snd": [["sk_smooch", 0.35, 1.2]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.2, "t": "😘", "s": 0.45},
			{"op": "emoji", "at": "tgt", "y": 1.0, "t": "💋", "s": 0.45, "d": 0.4}]},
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
			{"op": "rings", "at": "tgt", "y": 0.7, "n": 3, "gap": 0.15, "r": 0.8, "c": "#d8e6f5", "d": 0.35},
			{"op": "emoji", "at": "tgt", "y": 1.2, "t": "👻", "s": 0.5, "d": 0.35}]},
		{"n": "슈웅 유령 날리기", "m": "kiss", "snd": [["sk_echo", 0.0, 1.2]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.8, "t": "👻", "sz": 0.45, "d": 0.2},
			{"op": "poof", "at": "tgt", "y": 0.6, "c": "#d8e6f5", "d": 0.5}]},
		{"n": "흐물흐물 메아리", "m": "wiggle", "snd": [["sk_echo", 0.1, 0.85]], "fx": [
			{"op": "rings", "at": "self", "y": 0.7, "n": 3, "gap": 0.15, "r": 1.0, "c": "#a9b8d8"},
			{"op": "beam", "at": "tgt", "y": 0.7, "c": "#d8e6f5", "w": 0.08, "d": 0.4}]},
	],
	"cave_bear": [
		{"n": "꼬옥 곰 포옹", "m": "hug", "snd": [["sk_hug", 0.3]], "fx": [
			{"op": "emoji", "at": "tgt", "y": 1.2, "t": "🤗", "s": 0.5, "d": 0.3},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.5},
			{"op": "emoji", "at": "mid", "y": 1.0, "t": "💞", "s": 0.4, "d": 0.4}]},
		{"n": "으르렁 쿵", "m": "roar", "snd": [["sk_roar", 0.0, 0.75], ["sk_pound", 0.6]], "fx": [
			{"op": "rings", "at": "self", "y": 1.0, "n": 3, "gap": 0.12, "r": 1.1, "c": "#e8d2b8"},
			{"op": "stars", "at": "tgt", "y": 1.35, "d": 0.6}]},
		{"n": "덮치기 포옹", "m": "leap", "snd": [["sk_hug", 0.55]], "fx": [
			{"op": "shock", "at": "tgt", "y": 0.05, "r": 0.9, "d": 0.55},
			{"op": "emoji", "at": "tgt", "y": 1.2, "t": "🐻", "s": 0.5, "d": 0.55}]},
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
			{"op": "burst", "at": "tgt", "y": 0.5, "c": ["#9aa3b5", "#c8ccd8"], "n": 12, "sh": "cube", "sz": 0.06, "up": 1.0, "d": 0.5},
			{"op": "emoji", "at": "tgt", "y": 1.2, "t": "🗿", "s": 0.45, "d": 0.5}]},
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
		{"n": "휙 투창", "m": "throw", "snd": [["sk_javelin", 0.25]], "fx": [
			{"op": "proj", "at": "tgt", "y": 0.7, "c": "#f0a05a", "sz": 0.08, "d": 0.25},
			{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#5ac8e0", "#bfe8ff"], "n": 10, "sz": 0.06, "up": 2.0, "d": 0.5}]},
		{"n": "뛰어 던지기", "m": "leap", "snd": [["sk_javelin", 0.35]], "fx": [
			{"op": "proj", "at": "tgt", "y": 1.2, "c": "#f0a05a", "sz": 0.08, "d": 0.35},
			{"op": "burst", "at": "tgt", "y": 0.2, "c": ["#5ac8e0"], "n": 8, "sz": 0.06, "up": 2.0, "d": 0.6}]},
		{"n": "겨눠 쏘기", "m": "aim", "snd": [["sk_javelin", 0.3, 1.1]], "fx": [
			{"op": "beam", "at": "tgt", "y": 0.6, "c": "#f0a05a", "w": 0.04, "d": 0.3},
			{"op": "emoji", "at": "tgt", "y": 1.1, "t": "🐌", "s": 0.4, "d": 0.45}]},
	],
	"turtle": [
		{"n": "등껍질 쏙", "m": "curl", "snd": [["sk_shell", 0.2]], "fx": [
			{"op": "dome", "at": "self", "y": 0.3, "r": 1.0, "c": "#8cc8a0", "d": 0.25},
			{"op": "emoji", "at": "self", "y": 1.2, "t": "🐢", "s": 0.45, "d": 0.3}]},
		{"n": "껍질 빙글", "m": "spin2", "snd": [["sk_shell", 0.0], ["sk_sweep", 0.1, 0.8]], "fx": [
			{"op": "ring", "at": "self", "y": 0.1, "r": 1.0, "c": "#8cc8a0"},
			{"op": "dome", "at": "self", "y": 0.3, "r": 1.0, "c": "#8cc8a0", "d": 0.4}]},
		{"n": "꾸벅 졸며 방어", "m": "nap", "snd": [["sk_snore", 0.2, 1.3], ["sk_shell", 0.5]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.2, "t": "💤", "s": 0.4, "n": 2},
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
			{"op": "beam", "at": "tgt", "y": 0.6, "c": "#e0c060", "w": 0.04, "d": 0.15},
			{"op": "emoji", "at": "tgt", "y": 1.1, "t": "🐌", "s": 0.4, "d": 0.3}]},
	],
	"crocodile": [
		{"n": "앙! 크게 물기", "m": "coil", "snd": [["sk_chomp", 0.3]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.7, "d": 0.28},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 8, "d": 0.5}]},
		{"n": "돌진 앙", "m": "dash", "snd": [["sk_chomp", 0.2]], "fx": [
			{"op": "jaws", "at": "tgt", "y": 0.5, "c": "#ffffff", "s": 0.6, "d": 0.18},
			{"op": "burst", "at": "tgt", "y": 0.3, "c": ["#5ac8e0"], "n": 8, "sz": 0.06, "up": 1.5, "d": 0.2}]},
		{"n": "냠냠 끄덕", "m": "nod", "snd": [["sk_chomp", 0.15, 1.2], ["sk_chomp", 0.5, 1.1]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.2, "t": "😋", "s": 0.45, "d": 0.2},
			{"op": "sparkles", "at": "self", "y": 0.3, "c": GREEN, "n": 8, "d": 0.5}]},
	],
	"slann": [
		{"n": "명상 파동", "m": "float", "snd": [["sk_meditate", 0.0]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#c8a8ff", "r": 0.5, "h": 1.4},
			{"op": "rings", "at": "self", "y": 0.5, "n": 4, "gap": 0.15, "r": 2.2, "c": "#a070e0", "d": 0.3},
			{"op": "emoji", "at": "self", "y": 1.7, "t": "✨", "s": 0.45, "d": 0.4}]},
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
			{"op": "slash", "at": "self", "y": 0.3, "r": 1.2, "w": 6.2, "c": "#e0c060", "d": 0.35}]},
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
		{"n": "왕의 일격", "m": "slam", "snd": [["sk_royal", 0.0], ["crit", 0.45]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.8, "t": "👑", "s": 0.5},
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 1.0, "w": 2.2, "c": GOLD, "d": 0.45},
			{"op": "burst", "at": "tgt", "y": 0.5, "c": [GOLD, "#ffffff"], "n": 14, "sz": 0.06, "d": 0.45},
			{"op": "shock", "at": "tgt", "y": 0.05, "r": 1.0, "d": 0.45}]},
		{"n": "황금 내려베기", "m": "swing", "snd": [["sk_royal", 0.0], ["crit", 0.22]], "fx": [
			{"op": "slash", "at": "tgt", "y": 0.6, "r": 0.9, "w": 2.0, "c": GOLD, "d": 0.22},
			{"op": "sparkles", "at": "tgt", "y": 0.6, "c": GOLD, "n": 10, "d": 0.25}]},
		{"n": "포효 후 일격", "m": "roar", "snd": [["sk_roar", 0.0], ["crit", 0.7]], "fx": [
			{"op": "rings", "at": "self", "y": 1.0, "n": 3, "gap": 0.12, "r": 1.1, "c": GOLD},
			{"op": "beam", "at": "tgt", "y": 0.7, "c": GOLD, "w": 0.12, "d": 0.65}]},
	],
	"wild_bot": [
		{"n": "지직 흉내", "m": "glitch", "snd": [["sk_glitch", 0.0], ["sk_heal", 0.4]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.5, "t": "🃏", "s": 0.5},
			{"op": "burst", "at": "self", "y": 0.8, "c": ["#ff5fa2", "#5ac8e0", "#ffd35c", "#3fbf7f"], "n": 12, "sh": "flake", "sz": 0.07, "g": 1.5, "up": 1.5},
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": GREEN, "n": 8, "d": 0.4}]},
		{"n": "카드 회오리", "m": "spin2", "snd": [["card_flick", 0.0], ["card_flick", 0.15], ["sk_heal", 0.4]], "fx": [
			{"op": "spiral", "at": "self", "y": 0.05, "c": "#ff5fa2", "r": 0.6, "h": 1.3},
			{"op": "emoji", "at": "self", "y": 1.5, "t": "🃏", "s": 0.45, "n": 2, "d": 0.2}]},
		{"n": "통통 물음표", "m": "bounce", "snd": [["sk_glitch", 0.0, 1.2], ["sk_heal", 0.5]], "fx": [
			{"op": "emoji", "at": "self", "y": 1.5, "t": "❔", "s": 0.5},
			{"op": "sparkles", "at": "tgt", "y": 0.3, "c": GREEN, "n": 8, "d": 0.5}]},
	],
}

## 스킨 장식: 시즌 스킨은 화려하게(소리·이모지·파편 + 다니는 동안 은은한 주변 효과), 일반 스킨은 이모지 + 반짝이
const SEASON_FX := {
	"christmas": {"snd": [["ss_jingle", 0.05]], "aura": "snow", "fx": [
		{"op": "burst", "at": "self", "y": 1.2, "c": ["#ffffff", "#e8f4ff"], "n": 14, "sh": "flake", "sz": 0.07, "up": 1.2, "g": 0.9, "life": 1.4},
		{"op": "emoji", "at": "self", "y": 1.4, "t": "🎁", "s": 0.45, "rise": 0.7, "d": 0.1},
		{"op": "emoji", "at": "tgt", "y": 1.2, "t": "❄", "s": 0.4, "n": 2, "d": 0.4},
		{"op": "ring", "at": "self", "y": 0.1, "r": 1.0, "c": "#e0404a"}]},
	"halloween": {"snd": [["ss_spooky", 0.0]], "aura": "ember", "fx": [
		{"op": "emoji", "at": "self", "y": 1.1, "t": "🦇", "s": 0.4, "n": 3, "rise": 0.9, "life": 1.1},
		{"op": "burst", "at": "self", "y": 0.3, "c": ["#b48cff", "#7f3fd0", "#ff9f1c"], "n": 14, "sz": 0.06, "up": 2.0, "g": -0.5, "life": 1.0},
		{"op": "emoji", "at": "tgt", "y": 1.2, "t": "🎃", "s": 0.45, "d": 0.35}]},
	"valentine": {"snd": [["ss_heart", 0.05]], "aura": "heart", "fx": [
		{"op": "emoji", "at": "self", "y": 1.2, "t": "💖", "s": 0.4, "n": 4, "rise": 0.9, "life": 1.2},
		{"op": "burst", "at": "self", "y": 0.8, "c": ["#ff8fb8", "#ffd1dc", "#ff5fa2"], "n": 12, "sz": 0.06, "up": 1.6, "g": 1.2},
		{"op": "ring", "at": "self", "y": 0.1, "r": 1.1, "c": "#ff8fb8"},
		{"op": "emoji", "at": "tgt", "y": 1.2, "t": "💘", "s": 0.4, "d": 0.4}]},
	"whiteday": {"snd": [["ss_candy", 0.05]], "aura": "candy", "fx": [
		{"op": "emoji", "at": "self", "y": 1.3, "t": "🍬", "s": 0.4, "n": 2, "rise": 0.8},
		{"op": "emoji", "at": "self", "y": 1.3, "t": "🍭", "s": 0.4, "rise": 0.9, "d": 0.1},
		{"op": "burst", "at": "self", "y": 1.0, "c": ["#fff0f6", "#b8e8d0", "#ffd6e6", "#c8d2ff"], "n": 16, "sh": "flake", "sz": 0.06, "up": 2.2, "g": 3.0, "life": 1.2},
		{"op": "ring", "at": "self", "y": 0.1, "r": 1.0, "c": "#b8e8d0"}]},
}

## 일반 스킨 장식 이모지 (스킨 id → 이모지, 색)
const SKIN_FX := {
	"goblin_festival": ["🌸", "#ff8fb8"], "mummy_sundial": ["☀", "#ffd35c"], "orc_kid_drummer": ["🥁", "#ffb627"],
	"bat_crystal": ["💎", "#a0e0ff"], "turtle_lotus": ["🌸", "#ff9ec4"], "wild_joker": ["🃏", "#7f5aa8"],
	"slime_berry": ["🍓", "#ff6f8e"], "golden_goblin_midnight": ["🌙", "#c8d2ff"], "sphinx_starry": ["⭐", "#fff3a0"],
	"goblin_lord_gold": ["👑", "#ffe066"], "hobgoblin_knight": ["🛡", "#ffd35c"], "troll_snow": ["❄", "#e4eefa"],
	"wolf_rider_arctic": ["❄", "#bfe8ff"],
}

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
	var st := style(mimic if mimic != "" else def_id)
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
		steps.append({"op": "emoji", "at": "self", "y": 1.6, "t": "🃏", "s": 0.4})
	# 스킨 장식
	var season := season_of(skin_id)
	if season != "" and SEASON_FX.has(season):
		var sf: Dictionary = SEASON_FX[season]
		steps += sf.fx
		snds += sf.snd
	elif SKIN_FX.has(skin_id):
		var e: Array = SKIN_FX[skin_id]
		steps.append({"op": "emoji", "at": "self", "y": 1.4, "t": e[0], "s": 0.4, "n": 2, "rise": 0.8, "d": 0.05})
		steps.append({"op": "sparkles", "at": "self", "y": 0.5, "c": e[1], "n": 10, "spread": 0.7, "up": 1.2})
		snds.append(["ss_skin", 0.05])
	var pitch := 1.0
	if view:
		pitch = clampf(sqrt(Audio.voice_pitch(def_id)), 0.85, 1.2)
	for sd in snds if with_sound else []:
		_later(tree, float(sd[1]) if sd.size() > 1 else 0.0, func(): Audio.sfx(str(sd[0]), pitch * (float(sd[2]) if sd.size() > 2 else 1.0), 0.0, 40))
	for s in steps:
		_later(tree, float(s.get("d", 0.0)), func(): _step(fx_node, s, a, bp))
	return true

static func _later(tree: SceneTree, d: float, f: Callable) -> void:
	if d <= 0.0:
		f.call()
	else:
		tree.create_timer(d, false).timeout.connect(f)

static func _step(fx: Fx, s: Dictionary, a: Vector3, b: Vector3) -> void:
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
		"emoji":
			var sz: float = float(s.get("s", 0.5)) * EMOJI_SCALE
			for i in n:
				# 여러 개면 좌우로 벌려 차례로 (겹쳐 뭉치지 않게)
				var off := Vector3((i - (n - 1) / 2.0) * 0.38 + randf_range(-0.08, 0.08), randf_range(-0.05, 0.12), randf_range(-0.1, 0.1)) if n > 1 else Vector3.ZERO
				var drift := Vector3(off.x * 0.5, 0, 0)
				if i == 0:
					fx.emoji(p + off, str(s.t), sz, float(s.get("life", 1.0)), float(s.get("rise", 0.6)), drift)
				else:
					var ss := s.duplicate()
					fx.get_tree().create_timer(0.16 * i, false).timeout.connect(func():
						if is_instance_valid(fx): fx.emoji(p + off, str(ss.t), sz, float(ss.get("life", 1.0)), float(ss.get("rise", 0.6)), drift))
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
				if s.has("t"):
					fx.emoji(from, str(s.t), float(s.get("sz", 0.4)) * EMOJI_SCALE, 0.32, 0.0, to - from)
				else:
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
