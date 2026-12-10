# 시즌 3 용암 지대(Cinder Forge) 주민 8마리 조형 시안 — 아직 게임 데이터에는 없음 (scenes/lava_sheet.tscn 에서만 봄)
# 땅의 표식: ① 몸 어딘가의 주황빛 '불씨 금'(빛나는 갈라짐) ② 대장간 도구(망치·풀무·모루·도가니) ③ 문양이 찍힌 갓 주조한 칩
# 팔레트 v: 0 = A 불씨(따뜻한 주황·빨강), 1 = B 흑요석(검은 몸 + 빛나는 주황)
# 기획: tactics/docs/lore/12_cinder_forge.md
class_name LavaModels
extends RefCounted

const INK := "#1d1630"
const GLOW := "#ffb347"
const GLOW2 := "#ffe08a"

var b: Chibi
var _root: Chibi.P
var v := 0

static func sculpt(chibi: Chibi, parent: Chibi.P, id: String, variant := 0) -> float:
	var m := LavaModels.new()
	m.b = chibi
	m._root = parent
	m.v = variant
	match id:
		"ember_newt": return m._newt()
		"soot_puff": return m._soot()
		"bellows_toad": return m._toad()
		"magma_crab": return m._crab()
		"anvil_tortoise": return m._tortoise()
		"cinder_fox": return m._fox()
		"crucible": return m._crucible()
		"forge_master": return m._master()
	return 1.0

# ───────── 공통 도구 ─────────
func _p(kind: String, col: String, pos: Vector3, scale, o := {}) -> void:
	var d := {"pos": pos, "scale": scale}
	d.merge(o)
	b.part(_root, kind, col, d)

## 팔레트 고르기: [A, B]. B(흑요석)는 게임 조명에서 새까맣게 뭉개지지 않게 한 톤 밝혀 쓴다
const B_LIFT := 0.3
func c(pair: Array) -> String:
	if v == 1:
		return Color(pair[1]).lightened(B_LIFT).to_html(false)
	return pair[v]

## 동글동글 까만 눈 + 흰 반짝이
func eye(pos: Vector3, s: float, col := INK) -> void:
	_p("sphere:10", col, pos, Vector3(s, s * 1.15, s * 0.6), {"outline": false})
	_p("sphere:6", "#ffffff", pos + Vector3(s * 0.3, s * 0.4, s * 0.45), s * 0.38, {"outline": false, "emissive": true})

## 빛나는 눈 (숯뭉치처럼 몸이 까만 아이)
func glow_eye(pos: Vector3, s: float) -> void:
	_p("sphere:10", GLOW, pos, Vector3(s, s * 1.2, s * 0.5), {"outline": false, "emissive": true})
	_p("sphere:6", "#fff6d8", pos + Vector3(s * 0.25, s * 0.35, s * 0.35), s * 0.4, {"outline": false, "emissive": true})

func blush(y: float, x: float, z: float, s := 0.05) -> void:
	for sx in [-1.0, 1.0]:
		_p("sphere:8", "#ff9bb5", Vector3(sx * x, y, z), Vector3(s, s * 0.55, s * 0.3), {"outline": false})

## 불씨 금: 짧은 빛 선을 지그재그로
func crack(pts: Array, w := 0.018) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var e: Vector3 = pts[i + 1]
		var mid := (a + e) * 0.5
		var d := e - a
		var rot := Vector3(0, -atan2(d.z, d.x), atan2(d.y, Vector2(d.x, d.z).length()))
		_p("box", GLOW, mid, Vector3(d.length(), w, w), {"rot": rot, "outline": false, "emissive": true})

## 갓 주조한 칩: 동그란 금화 + 문양
func coin(pos: Vector3, s: float, suit: String, rot := Vector3(PI / 2, 0, 0)) -> void:
	var sp := Chibi.P.new(_root.g, _root.xf * Transform3D(Chibi._euler(rot), pos))
	b.part(sp, "cyl:16", "#ffc94d", {"scale": Vector3(s, s * 0.18, s)})
	b.part(sp, "torus", "#e09a20", {"pos": Vector3(0, s * 0.1, 0), "scale": Vector3(s * 0.82, s * 0.5, s * 0.82), "rot": Vector3(0, 0, 0), "outline": false})
	var col: String = {"S": "#3b4a6b", "H": "#e2475f", "D": "#ff8a3d", "C": "#2f9e6e"}[suit]
	var mp := Chibi.P.new(_root.g, sp.xf * Transform3D(Chibi._euler(Vector3(-PI / 2, 0, 0)), Vector3(0, s * 0.11, 0)))
	match suit:
		"H":
			b.heart(mp, Vector3.ZERO, s * 0.9, col)
		"S":
			b.heart(mp, Vector3(0, s * 0.07, 0), s * 0.85, col, false, Vector3(0, 0, PI))
			b.part(mp, "cone:6", col, {"pos": Vector3(0, -s * 0.42, 0), "scale": Vector3(s * 0.24, s * 0.3, s * 0.1), "outline": false})
		"D":
			b.part(mp, "octa", col, {"scale": Vector3(s * 0.42, s * 0.62, s * 0.12), "outline": false})
		"C":
			for q in [Vector3(0, s * 0.26, 0), Vector3(-s * 0.26, -s * 0.05, 0), Vector3(s * 0.26, -s * 0.05, 0)]:
				b.part(mp, "sphere:10", col, {"pos": q, "scale": Vector3(s * 0.26, s * 0.26, s * 0.12), "outline": false})
			b.part(mp, "cone:6", col, {"pos": Vector3(0, -s * 0.36, 0), "scale": Vector3(s * 0.16, s * 0.32, s * 0.1), "outline": false})

## 작은 불꽃 (원뿔 셋)
func flame(pos: Vector3, s: float) -> void:
	_p("cone:8", "#ff7a2f", pos, Vector3(s * 0.55, s, s * 0.55), {"outline": false, "emissive": true})
	_p("cone:8", GLOW, pos + Vector3(0, -s * 0.1, s * 0.05), Vector3(s * 0.38, s * 0.75, s * 0.38), {"outline": false, "emissive": true})
	_p("cone:8", GLOW2, pos + Vector3(0, -s * 0.2, s * 0.1), Vector3(s * 0.2, s * 0.45, s * 0.2), {"outline": false, "emissive": true})

## 망치 (손잡이 + 머리). at = 손 위치, tilt = 기울기
func hammer(at: Vector3, s: float, tilt: float, head_col := "#7d8296", hot := false) -> void:
	var up := Vector3(sin(-tilt), cos(tilt), 0)
	_p("cyl:8", "#a0703f", at + up * s * 0.35, Vector3(s * 0.06, s * 0.45, s * 0.06), {"rot": Vector3(0, 0, tilt)})
	var hp := at + up * s * 0.82
	_p("box", head_col, hp, Vector3(s * 0.42, s * 0.2, s * 0.22), {"rot": Vector3(0, 0, tilt)})
	if hot:
		_p("box", GLOW, hp + Vector3(0, 0, s * 0.115), Vector3(s * 0.3, s * 0.08, s * 0.01), {"rot": Vector3(0, 0, tilt), "outline": false, "emissive": true})

# ───────── ♣3 깜부기 (불씨 도롱뇽 견습생) ─────────
func _newt() -> float:
	var skin := c(["#ff7a45", "#6e6080"])
	var belly := c(["#ffd9a0", "#9a8aa0"])
	var spot := c(["#ffd35c", GLOW])
	_p("sphere:16", skin, Vector3(0, 0.28, 0), Vector3(0.19, 0.19, 0.17))
	_p("sphere:12", belly, Vector3(0, 0.25, 0.08), Vector3(0.13, 0.14, 0.1), {"outline": false})
	# 넓적한 도롱뇽 머리 + 아홀로틀 같은 아가미 술
	_p("sphere:18", skin, Vector3(0, 0.58, 0.02), Vector3(0.24, 0.18, 0.19))
	for sx in [-1.0, 1.0]:
		for k in 3:
			var a := -0.5 + k * 0.5
			_p("cone:6", c(["#ff9bb5", "#ff7a2f"]), Vector3(sx * (0.23 + k * 0.004), 0.6 + a * 0.08, -0.04 - k * 0.02), Vector3(0.035, 0.1, 0.035), {"rot": Vector3(0, 0, sx * (-1.2 + a * 0.6)), "emissive": v == 1})
		eye(Vector3(sx * 0.09, 0.62, 0.17), 0.034)
	_p("torus", "#5a2a3a", Vector3(0, 0.55, 0.19), Vector3(0.05, 0.02, 0.02), {"rot": Vector3(PI / 2, 0, 0), "outline": false})
	blush(0.56, 0.15, 0.16, 0.035)
	# 등 점무늬 (B 는 빛나는 불씨)
	for q in [Vector3(-0.08, 0.38, -0.12), Vector3(0.09, 0.3, -0.14), Vector3(0.0, 0.2, -0.15), Vector3(0.12, 0.66, -0.12), Vector3(-0.1, 0.7, -0.1)]:
		_p("sphere:8", spot, q, 0.03, {"outline": false, "emissive": v == 1})
	# 가죽 앞치마 + ♣ 칩
	_p("box", "#8a5a3a", Vector3(0, 0.25, 0.165), Vector3(0.18, 0.2, 0.02), {"rot": Vector3(-0.12, 0, 0)})
	coin(Vector3(0, 0.27, 0.18), 0.045, "C")
	# 팔·발 + 꼬마 망치
	for sx in [-1.0, 1.0]:
		_p("capsule", skin, Vector3(sx * 0.18, 0.3, 0.04), Vector3(0.035, 0.035, 0.035), {"rot": Vector3(0, 0, sx * 0.5)})
		_p("sphere:10", skin, Vector3(sx * 0.09, 0.05, 0.05), Vector3(0.06, 0.04, 0.08))
	hammer(Vector3(0.22, 0.24, 0.06), 0.36, -0.35)
	# 꼬리 끝 불씨
	var tail := [Vector3(0, 0.16, -0.16), Vector3(0.04, 0.12, -0.28), Vector3(0.1, 0.14, -0.38)]
	for i in tail.size():
		_p("sphere:10", skin, tail[i], 0.07 - i * 0.015)
	flame(Vector3(0.13, 0.2, -0.43), 0.09)
	return 0.8

# ───────── ♦4 숯뭉치 (숯 덩어리 털뭉치) ─────────
func _soot() -> float:
	var fur := c(["#5e5868", "#9a8ea0"])
	var cc := Vector3(0, 0.32, 0)
	_p("sphere:20", fur, cc, Vector3(0.3, 0.28, 0.28))
	# 복슬복슬한 가장자리
	for i in 14:
		var a := i * TAU / 14.0
		_p("sphere:8", fur, cc + Vector3(cos(a) * 0.28, sin(a) * 0.26, -0.02), 0.07, {"outline": false})
	# 몸에 박힌 불씨 금
	crack([Vector3(-0.2, 0.2, 0.17), Vector3(-0.14, 0.15, 0.21), Vector3(-0.08, 0.17, 0.23)])
	crack([Vector3(0.17, 0.46, 0.16), Vector3(0.22, 0.4, 0.15), Vector3(0.24, 0.33, 0.13)])
	for sx in [-1.0, 1.0]:
		glow_eye(Vector3(sx * 0.1, 0.37, 0.25), 0.05)
		_p("sphere:8", "#ff7a2f", Vector3(sx * 0.19, 0.29, 0.22), Vector3(0.04, 0.025, 0.02), {"outline": false, "emissive": true})
		_p("sphere:10", fur, Vector3(sx * 0.1, 0.04, 0.05), Vector3(0.06, 0.04, 0.07))
	_p("torus", GLOW, Vector3(0, 0.29, 0.275), Vector3(0.03, 0.015, 0.015), {"rot": Vector3(PI / 2, 0, 0), "outline": false, "emissive": true})
	# 머리 위 불꽃 한 줄기
	flame(Vector3(0, 0.66, 0), 0.13)
	flame(Vector3(-0.08, 0.62, -0.02), 0.08)
	coin(Vector3(0.0, 0.16, 0.25), 0.05, "D", Vector3(PI / 2 - 0.4, 0, 0))
	return 0.8

# ───────── ♥6 풀무 두꺼비 (목주머니가 풀무) ─────────
func _toad() -> float:
	var skin := c(["#9a8a7e", "#7a6c80"])
	var belly := c(["#ffb07a", "#ff8a3d"])
	_p("sphere:20", skin, Vector3(0, 0.27, 0), Vector3(0.34, 0.24, 0.29))
	# 눈두덩 + 졸린 듯 순한 눈
	for sx in [-1.0, 1.0]:
		_p("sphere:12", skin, Vector3(sx * 0.15, 0.46, 0.1), Vector3(0.1, 0.09, 0.09))
		eye(Vector3(sx * 0.15, 0.48, 0.18), 0.035)
	blush(0.37, 0.22, 0.22, 0.045)
	_p("torus", "#5a2a3a", Vector3(0, 0.36, 0.27), Vector3(0.09, 0.02, 0.02), {"rot": Vector3(PI / 2, 0, 0), "outline": false})
	# 풀무 목주머니: 주름 진 배
	_p("sphere:16", belly, Vector3(0, 0.2, 0.2), Vector3(0.21, 0.15, 0.12))
	for k in 3:
		_p("torus", c(["#e07a4a", "#c25a2a"]), Vector3(0, 0.13 + k * 0.06, 0.23 + (1 - abs(k - 1)) * 0.02), Vector3(0.17 - abs(k - 1) * 0.03, 0.05, 0.08), {"rot": Vector3(PI / 2 - 0.3, 0, 0), "outline": false})
	b.heart(Chibi.P.new(_root.g, _root.xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0.335))), Vector3.ZERO, 0.06, "#e2475f")
	# 등에 꽂힌 풀무 손잡이 두 개 (나무)
	for sx in [-1.0, 1.0]:
		_p("box", "#a0703f", Vector3(sx * 0.1, 0.45, -0.24), Vector3(0.05, 0.22, 0.04), {"rot": Vector3(-0.7, 0, sx * 0.3)})
	crack([Vector3(-0.2, 0.4, -0.12), Vector3(-0.12, 0.47, -0.14), Vector3(-0.04, 0.44, -0.18)])
	# 다리
	for sx in [-1.0, 1.0]:
		_p("sphere:10", skin, Vector3(sx * 0.2, 0.06, 0.16), Vector3(0.08, 0.05, 0.1))
		_p("sphere:12", skin, Vector3(sx * 0.27, 0.1, -0.1), Vector3(0.11, 0.08, 0.13))
	return 0.62

# ───────── ♠7 용암 게 (흑요석 집게) ─────────
func _crab() -> float:
	var shell := c(["#6a5e78", "#e0583e"])
	var claw := c(["#54486a", "#b8402c"])
	_p("sphere:20", shell, Vector3(0, 0.24, 0), Vector3(0.3, 0.16, 0.23))
	crack([Vector3(-0.18, 0.33, -0.05), Vector3(-0.08, 0.38, 0.0), Vector3(0.02, 0.36, -0.08), Vector3(0.14, 0.38, -0.02)], 0.014)
	crack([Vector3(-0.06, 0.37, -0.14), Vector3(0.04, 0.33, -0.18)], 0.012)
	# 눈자루 눈
	for sx in [-1.0, 1.0]:
		_p("cyl:8", shell, Vector3(sx * 0.08, 0.42, 0.12), Vector3(0.025, 0.08, 0.025))
		_p("sphere:12", "#ffffff", Vector3(sx * 0.08, 0.5, 0.13), 0.05)
		eye(Vector3(sx * 0.08, 0.5, 0.17), 0.026)
	blush(0.3, 0.17, 0.2, 0.04)
	_p("torus", "#5a2a3a", Vector3(0, 0.29, 0.225), Vector3(0.05, 0.02, 0.02), {"rot": Vector3(PI / 2, 0, 0), "outline": false})
	# 큰 집게 둘
	for sx in [-1.0, 1.0]:
		_p("capsule", shell, Vector3(sx * 0.26, 0.27, 0.15), Vector3(0.04, 0.06, 0.04), {"rot": Vector3(0.6, 0, sx * 0.7)})
		var cp := Vector3(sx * 0.31, 0.34, 0.24)
		_p("sphere:14", claw, cp, Vector3(0.1, 0.09, 0.08))
		_p("cone:8", claw, cp + Vector3(sx * 0.02, 0.09, 0.03), Vector3(0.05, 0.1, 0.04), {"rot": Vector3(0.2, 0, sx * -0.3)})
		_p("cone:8", claw, cp + Vector3(sx * 0.05, 0.06, 0.07), Vector3(0.035, 0.08, 0.03), {"rot": Vector3(0.8, 0, sx * -0.4)})
		_p("box", GLOW, cp + Vector3(0, 0.01, 0.075), Vector3(0.06, 0.012, 0.012), {"outline": false, "emissive": true})
		for k in 3:
			_p("capsule", claw, Vector3(sx * (0.26 + k * 0.01), 0.1, 0.04 - k * 0.1), Vector3(0.025, 0.07, 0.025), {"rot": Vector3(0, 0, sx * 1.0)})
	coin(Vector3(0, 0.38, -0.12), 0.05, "S", Vector3(0.3, 0, 0))
	return 0.6

# ───────── ♥8 모루 거북 (등딱지가 모루) ─────────
func _tortoise() -> float:
	var skin := c(["#e8a874", "#c25a3a"])
	var iron := c(["#7d8296", "#5e5870"])
	_p("sphere:18", c(["#8a6a4a", "#6a5e78"]), Vector3(0, 0.25, -0.02), Vector3(0.3, 0.18, 0.27))
	# 모루: 넓적한 받침 + 윗면 + 앞뿔
	_p("box", iron, Vector3(0, 0.38, -0.02), Vector3(0.36, 0.08, 0.26))
	_p("box", iron, Vector3(0, 0.46, -0.02), Vector3(0.5, 0.08, 0.3))
	_p("cone:10", iron, Vector3(0.36, 0.46, -0.02), Vector3(0.09, 0.2, 0.09), {"rot": Vector3(0, 0, -PI / 2)})
	# 갓 두드린 빨간 쇠
	_p("box", "#ff7a2f", Vector3(-0.04, 0.51, -0.02), Vector3(0.18, 0.025, 0.08), {"outline": false, "emissive": true})
	_p("box", GLOW2, Vector3(-0.04, 0.523, -0.02), Vector3(0.12, 0.01, 0.05), {"outline": false, "emissive": true})
	# 머리 (꾸벅꾸벅)
	_p("sphere:16", skin, Vector3(0, 0.3, 0.27), Vector3(0.16, 0.14, 0.14))
	for sx in [-1.0, 1.0]:
		_p("box", INK, Vector3(sx * 0.06, 0.33, 0.405), Vector3(0.045, 0.01, 0.01), {"rot": Vector3(0, 0, sx * 0.15), "outline": false})
	blush(0.29, 0.1, 0.39, 0.032)
	_p("torus", "#5a2a3a", Vector3(0, 0.265, 0.41), Vector3(0.03, 0.015, 0.015), {"rot": Vector3(PI / 2, 0, 0), "outline": false})
	b.heart(Chibi.P.new(_root.g, _root.xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0.135))), Vector3.ZERO, 0.06, "#e2475f")
	for q in [Vector3(-0.18, 0.08, 0.14), Vector3(0.18, 0.08, 0.14), Vector3(-0.18, 0.08, -0.16), Vector3(0.18, 0.08, -0.16)]:
		_p("cyl:10", skin, q, Vector3(0.07, 0.09, 0.07))
	_p("cone:6", skin, Vector3(0, 0.18, -0.3), Vector3(0.04, 0.08, 0.04), {"rot": Vector3(-1.6, 0, 0)})
	return 0.62

# ───────── ♠9 불꼬리 여우 ─────────
func _fox() -> float:
	var fur := c(["#ff9a4a", "#7a6a80"])
	var cream := c(["#fff2dc", "#a8969e"])
	var paw := c(["#3b3540", "#1d1630"])
	_p("capsule", fur, Vector3(0, 0.3, -0.02), Vector3(0.14, 0.13, 0.13))
	_p("sphere:12", cream, Vector3(0, 0.28, 0.08), Vector3(0.09, 0.12, 0.06), {"outline": false})
	_p("sphere:18", fur, Vector3(0, 0.62, 0.02), Vector3(0.2, 0.17, 0.17))
	_p("sphere:12", cream, Vector3(0, 0.57, 0.14), Vector3(0.11, 0.07, 0.08))
	_p("sphere:8", INK, Vector3(0, 0.59, 0.22), 0.02, {"outline": false})
	for sx in [-1.0, 1.0]:
		_p("cone:6", fur, Vector3(sx * 0.12, 0.8, -0.01), Vector3(0.07, 0.13, 0.04), {"rot": Vector3(0, 0, sx * -0.3)})
		_p("cone:6", c(["#3b3540", GLOW]), Vector3(sx * 0.13, 0.86, 0.0), Vector3(0.035, 0.06, 0.02), {"rot": Vector3(0, 0, sx * -0.3), "outline": false, "emissive": v == 1})
		eye(Vector3(sx * 0.075, 0.645, 0.15), 0.03)
		_p("capsule", fur, Vector3(sx * 0.14, 0.33, 0.04), Vector3(0.03, 0.03, 0.03), {"rot": Vector3(0, 0, sx * 0.35)})
		_p("sphere:10", paw, Vector3(sx * 0.07, 0.05, 0.05), Vector3(0.05, 0.04, 0.07))
	blush(0.58, 0.12, 0.14, 0.032)
	# 볼에 묻은 그을음
	_p("sphere:8", "#3b3540", Vector3(-0.15, 0.6, 0.11), Vector3(0.025, 0.015, 0.01), {"outline": false})
	# 목걸이 ♠ 칩
	_p("torus", "#7d8296", Vector3(0, 0.47, 0.0), Vector3(0.13, 0.04, 0.12), {"outline": false})
	coin(Vector3(0, 0.43, 0.12), 0.04, "S", Vector3(PI / 2 - 0.2, 0, 0))
	# 큰 꼬리 + 불꽃 끝
	var tail := [Vector3(0, 0.22, -0.16), Vector3(0.04, 0.32, -0.3), Vector3(0.06, 0.48, -0.36)]
	for i in tail.size():
		_p("sphere:12", fur, tail[i], 0.08 + i * 0.012)
	_p("sphere:12", cream, Vector3(0.06, 0.58, -0.36), 0.075, {"outline": false})
	flame(Vector3(0.06, 0.7, -0.36), 0.12)
	return 0.9

# ───────── ♣Q 도가니 (녹인 금을 품은 동그란 작은 솥, 세 발로 선다) ─────────
func _crucible() -> float:
	var pot := c(["#b8704e", "#6e6a7c"])
	var lip := c(["#8a4e36", "#4e4a5c"])
	var y0 := 0.08
	# 둥근 솥 몸 + 목 + 두툼한 테두리
	_p("sphere:22", pot, Vector3(0, y0 + 0.25, 0), Vector3(0.27, 0.25, 0.26))
	_p("cyl:20", pot, Vector3(0, y0 + 0.45, 0), Vector3(0.22, 0.05, 0.21))
	_p("torus", lip, Vector3(0, y0 + 0.5, 0), Vector3(0.235, 0.225, 0.4), {"rot": Vector3(PI / 2, 0, 0)})
	# 녹은 금 + 보글보글 + 테두리에 맺힌 한 방울
	_p("sphere:16", "#ffc94d", Vector3(0, y0 + 0.51, 0), Vector3(0.2, 0.085, 0.19), {"outline": false, "emissive": true})
	_p("sphere:8", GLOW2, Vector3(0.06, y0 + 0.585, 0.06), 0.035, {"outline": false, "emissive": true})
	_p("sphere:8", GLOW2, Vector3(-0.07, y0 + 0.58, 0.04), 0.026, {"outline": false, "emissive": true})
	_p("capsule", "#ffc94d", Vector3(0.13, y0 + 0.455, 0.175), Vector3(0.022, 0.045, 0.022), {"outline": false, "emissive": true})
	# 금에 꽂힌 국자
	_p("cyl:8", "#7d8296", Vector3(-0.12, y0 + 0.62, -0.03), Vector3(0.016, 0.13, 0.016), {"rot": Vector3(0, 0, 0.45)})
	_p("sphere:8", "#7d8296", Vector3(-0.18, y0 + 0.74, -0.03), 0.03)
	# 손잡이 = 동그란 귀
	for sx in [-1.0, 1.0]:
		_p("torus", lip, Vector3(sx * 0.29, y0 + 0.4, 0), Vector3(0.075, 0.075, 0.55), {"rot": Vector3(0, 0, sx * 0.35)})
	# 얼굴
	for sx in [-1.0, 1.0]:
		eye(Vector3(sx * 0.095, y0 + 0.29, 0.243), 0.036)
	blush(y0 + 0.23, 0.16, 0.225, 0.042)
	_p("sphere:8", "#5a2a3a", Vector3(0, y0 + 0.215, 0.255), Vector3(0.028, 0.022, 0.012), {"outline": false})
	# 불씨 금 + ♣ 칩
	crack([Vector3(-0.25, y0 + 0.34, 0.06), Vector3(-0.22, y0 + 0.27, 0.12), Vector3(-0.24, y0 + 0.2, 0.08)])
	coin(Vector3(0, y0 + 0.1, 0.22), 0.05, "C", Vector3(PI / 2 + 0.5, 0, 0))
	# 세 발
	for ang in [PI * 0.25, PI * 0.75, PI * 1.5]:
		var q := Vector3(cos(ang) * 0.14, 0.04, sin(ang) * 0.14)
		_p("cyl:8", lip, q + Vector3(0, 0.03, 0), Vector3(0.035, 0.05, 0.035))
		_p("sphere:8", lip, q, Vector3(0.05, 0.03, 0.06))
	# 둥둥 떠오르는 금 불씨
	for q in [Vector3(0.1, y0 + 0.66, 0.02), Vector3(0.02, y0 + 0.76, 0.06), Vector3(0.14, y0 + 0.84, -0.02)]:
		_p("sphere:6", GLOW, q, 0.02, {"outline": false, "emissive": true})
	return 0.8

# ───────── ♦A 화로장 살라 (불도마뱀 대장장이, 진영 우두머리) ─────────
func _master() -> float:
	var skin := c(["#e8503a", "#6e6080"])
	var belly := c(["#ffd9a0", "#9a8aa0"])
	var spot := c(["#ffd35c", GLOW])
	_p("sphere:18", skin, Vector3(0, 0.36, 0), Vector3(0.26, 0.26, 0.22))
	_p("sphere:14", belly, Vector3(0, 0.33, 0.1), Vector3(0.17, 0.19, 0.12), {"outline": false})
	_p("sphere:20", skin, Vector3(0, 0.78, 0.02), Vector3(0.29, 0.21, 0.23))
	for sx in [-1.0, 1.0]:
		for k in 3:
			var a := -0.5 + k * 0.5
			_p("cone:6", skin, Vector3(sx * 0.28, 0.8 + a * 0.1, -0.05 - k * 0.02), Vector3(0.045, 0.13, 0.045), {"rot": Vector3(0, 0, sx * (-1.2 + a * 0.6))})
			_p("sphere:6", GLOW, Vector3(sx * (0.36 + abs(a) * 0.02), 0.81 + a * 0.16, -0.05 - k * 0.02), 0.022, {"outline": false, "emissive": true})
		eye(Vector3(sx * 0.11, 0.8, 0.2), 0.04)
	blush(0.74, 0.19, 0.19, 0.045)
	_p("torus", "#5a2a3a", Vector3(0, 0.71, 0.22), Vector3(0.07, 0.025, 0.025), {"rot": Vector3(PI / 2, 0, 0), "outline": false})
	# 이마 위로 올린 보안경
	for sx in [-1.0, 1.0]:
		_p("torus", "#7d8296", Vector3(sx * 0.09, 0.95, 0.12), Vector3(0.07, 0.1, 0.07), {"rot": Vector3(PI / 2 - 0.5, 0, 0)})
		_p("cyl:12", c(["#8fe0ff", "#ffb347"]), Vector3(sx * 0.09, 0.955, 0.125), Vector3(0.055, 0.01, 0.055), {"rot": Vector3(PI / 2 - 0.5, 0, 0), "outline": false, "emissive": true})
	_p("torus", "#5a3a2a", Vector3(0, 0.9, 0.0), Vector3(0.28, 0.05, 0.23), {"rot": Vector3(-0.35, 0, 0), "outline": false})
	for q in [Vector3(-0.12, 0.92, -0.16), Vector3(0.14, 0.62, -0.18), Vector3(-0.17, 0.42, -0.14), Vector3(0.08, 0.3, -0.2), Vector3(0.18, 0.86, -0.12)]:
		_p("sphere:8", spot, q, 0.035, {"outline": false, "emissive": v == 1})
	# 앞치마 + 커다란 ♦ 칩 훈장
	_p("box", "#8a5a3a", Vector3(0, 0.33, 0.2), Vector3(0.26, 0.3, 0.02), {"rot": Vector3(-0.15, 0, 0)})
	_p("torus", "#ffc94d", Vector3(0, 0.56, 0.12), Vector3(0.16, 0.03, 0.12), {"rot": Vector3(0.35, 0, 0), "outline": false})
	coin(Vector3(0, 0.42, 0.225), 0.085, "D", Vector3(PI / 2 - 0.15, 0, 0))
	# 팔 + 어깨에 멘 큰 망치 (머리가 달아올라 있다)
	for sx in [-1.0, 1.0]:
		_p("capsule", skin, Vector3(sx * 0.27, 0.42, 0.04), Vector3(0.05, 0.05, 0.05), {"rot": Vector3(0, 0, sx * 0.6)})
		_p("sphere:10", skin, Vector3(sx * 0.11, 0.05, 0.06), Vector3(0.08, 0.05, 0.1))
	hammer(Vector3(0.3, 0.32, 0.02), 0.7, -0.55, "#5a5f70", true)
	# 꼬리 + 불꽃
	var tail := [Vector3(0, 0.2, -0.2), Vector3(-0.06, 0.15, -0.34), Vector3(-0.14, 0.18, -0.46)]
	for i in tail.size():
		_p("sphere:12", skin, tail[i], 0.1 - i * 0.02)
	flame(Vector3(-0.18, 0.26, -0.52), 0.13)
	return 1.08
