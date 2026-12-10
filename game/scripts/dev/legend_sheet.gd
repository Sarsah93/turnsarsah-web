# 개발용: 시즌 2 시안 — 이레귤러 '이레' + 전설 4마리(쉬쉬 ♠J · 미라주 ♦Q · 모아 ♣K · 하나 ♥A)
# 위: 앞모습 / 아래: 뒷모습. 게임 데이터는 건드리지 않는 조형 시안이다 (tactics/docs/lore/10_seasons.md).
# 공통 표식: ① 무지갯빛 '접힌 자국'(점선) ② 이레의 구멍과 같은 모양의 문양 보석 ③ 눈 하이라이트가 속 빈 고리
extends Control

const CELL := 320
const RAINBOW := ["#ff8fc8", "#ffd65c", "#7fe8ff", "#b79bff"]
const INK := "#1d1630"

const CAST := [
	{"id": "irry", "name": "이레", "en": "Irry", "card": "✦ 두 번째 조커", "col": "#a35cff", "line": "…여기 있어도 돼?"},
	{"id": "shushu", "name": "쉬쉬", "en": "Shushu", "card": "♠J · 겨울의 시종 · 흰담비", "col": "#3b4a6b", "line": "안 보이면, 안 사라져."},
	{"id": "mirage", "name": "미라주", "en": "Mirage", "card": "♦Q · 여름의 여왕 · 아기 공작", "col": "#ff8a3d", "line": "날 보지 말고, 거울을 봐."},
	{"id": "moa", "name": "모아", "en": "Stash", "card": "♣K · 가을의 왕 · 다람쥐", "col": "#2f9e6e", "line": "다 모아 두면, 겨울이 와도 괜찮아."},
	{"id": "hana", "name": "하나", "en": "Hana", "card": "♥A · 봄의 첫 주 · 아기 새", "col": "#e2475f", "line": "넘어지면, 처음부터 다시."},
]

var b: Chibi

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#fff6fb")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(20, 12)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	v.add_child(Style.label("시즌 2 시안 — 이레귤러 '이레'와 전설 4마리  ·  공통 표식: 무지갯빛 접힌 자국 · 문양 보석 · 속 빈 고리 눈빛", 22, Style.INK))
	var grid := GridContainer.new()
	grid.columns = CAST.size() + 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	grid.add_child(Control.new())
	for c in CAST:
		var hv := VBoxContainer.new()
		hv.custom_minimum_size = Vector2(CELL, 0)
		hv.add_theme_constant_override("separation", -2)
		var n := Style.label("%s  %s" % [c.name, c.en], 28, Color(c.col))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hv.add_child(n)
		var cd := Style.label(c.card, 16, Style.INK_SOFT)
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hv.add_child(cd)
		grid.add_child(hv)
	for r in 2:
		var l := Style.label(["앞", "뒤"][r], 24, Style.INK_SOFT)
		l.custom_minimum_size = Vector2(40, CELL)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(l)
		for c in CAST:
			grid.add_child(_cell(_build(c.id), r))
	grid.add_child(Control.new())
	for c in CAST:
		var q := Style.label("“%s”" % c.line, 17, Style.INK)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.custom_minimum_size = Vector2(CELL, 0)
		grid.add_child(q)

func _cell(m: Node3D, r: int) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Style.box(Color.WHITE if r == 0 else Color("#f6eef6"), Color("#e6d6ea"), 18, 2, 0))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(CELL - 8, CELL - 8)
	box.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.45
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25 if r == 0 else 205, 0)
	sun.light_energy = 0.85
	vp.add_child(sun)
	m.rotation.y = 0.35 if r == 0 else PI + 0.45
	vp.add_child(m)
	var h: float = m.get_meta("height")
	var cam := Camera3D.new()
	cam.fov = 30
	cam.look_at_from_position(Vector3(0, h * 0.6, h * 2.2 + 0.5), Vector3(0, h * 0.47, 0))
	vp.add_child(cam)
	return box

# ───────── 공통 도구 ─────────
func _p(kind: String, col: String, pos: Vector3, scale, o := {}) -> void:
	var d := {"pos": pos, "scale": scale}
	d.merge(o)
	b.part(_root, kind, col, d)

var _root: Chibi.P

## 무지갯빛 접힌 자국: 점들을 이어 그린 선
func seam(pts: Array, n := 7, s := 0.018) -> void:
	for i in n:
		var t := float(i) / float(n - 1)
		var k := t * (pts.size() - 1)
		var a: Vector3 = pts[mini(int(k), pts.size() - 1)]
		var c: Vector3 = pts[mini(int(k) + 1, pts.size() - 1)]
		_p("sphere:6", RAINBOW[i % RAINBOW.size()], a.lerp(c, k - int(k)), s, {"outline": false, "emissive": true})

## 문양 보석 (앞을 보는 납작한 모양). rot 로 표면을 따라 기울인다
func suit(kind: String, pos: Vector3, s: float, col: String, emissive := true, rot := Vector3.ZERO) -> void:
	var sp := Chibi.P.new(_root.g, _root.xf * Transform3D(Chibi._euler(rot), pos))
	match kind:
		"H":
			b.heart(sp, Vector3.ZERO, s, col, emissive)
		"S":
			b.heart(sp, Vector3(0, s * 0.08, 0), s, col, emissive, Vector3(0, 0, PI))
			b.part(sp, "cone:6", col, {"pos": Vector3(0, -s * 0.5, 0), "scale": Vector3(s * 0.28, s * 0.38, s * 0.16), "emissive": emissive})
		"D":
			b.part(sp, "octa", col, {"scale": Vector3(s * 0.5, s * 0.75, s * 0.22), "emissive": emissive})
		"C":
			for q in [Vector3(0, s * 0.3, 0), Vector3(-s * 0.3, -s * 0.06, 0), Vector3(s * 0.3, -s * 0.06, 0)]:
				b.part(sp, "sphere:10", col, {"pos": q, "scale": Vector3(s * 0.3, s * 0.3, s * 0.2), "emissive": emissive})
			b.part(sp, "cone:6", col, {"pos": Vector3(0, -s * 0.42, 0), "scale": Vector3(s * 0.2, s * 0.4, s * 0.14), "emissive": emissive})

## 전설들의 눈: 까만 눈 + 속 빈 고리 하이라이트 (이레의 빈 눈을 닮은 흔적)
func eye(pos: Vector3, s: float) -> void:
	_p("sphere:10", INK, pos, Vector3(s, s * 1.2, s * 0.6), {"outline": false})
	_p("torus", "#ffffff", pos + Vector3(s * 0.25, s * 0.35, s * 0.5), s * 0.42, {"outline": false, "emissive": true})

## 타원체 표면 위의 점과 그 점에서 바깥을 보는 회전
func on_body(c: Vector3, r: Vector3, x: float, y: float, lift := 0.006) -> Array:
	var dx := x / r.x
	var dy := (y - c.y) / r.y
	var z := r.z * sqrt(maxf(0.0, 1.0 - dx * dx - dy * dy))
	var n := Vector3(x / (r.x * r.x), (y - c.y) / (r.y * r.y), z / (r.z * r.z)).normalized()
	return [Vector3(x, y, c.z + z) + n * lift, Vector3(-atan2(n.y, n.z), atan2(n.x, n.z), 0)]

func blush(y: float, x: float, z: float, s := 0.05) -> void:
	for sx in [-1.0, 1.0]:
		_p("sphere:8", "#ff9bb5", Vector3(sx * x, y, z), Vector3(s, s * 0.55, s * 0.3), {"outline": false})

func _build(id: String) -> Node3D:
	b = Chibi.new()
	_root = b.begin(id)
	var h := 1.0
	match id:
		"irry": h = _irry()
		"shushu": h = _shushu()
		"mirage": h = _mirage()
		"moa": h = _moa()
		"hana": h = _hana()
	var n := b.finish(0.018, false)
	n.set_meta("height", h)
	return n

# ───────── 이레: 접힌 카드 종이 몸, 가슴의 문양 구멍 넷, 속 빈 눈 ─────────
func _irry() -> float:
	var c := Vector3(0, 0.42, 0)
	var r := Vector3(0.4, 0.38, 0.36)
	var paper := "#fbf6ea"
	_p("sphere:22", paper, c, r)
	# 귀 = 접힌 카드 모서리 (각진 삼각뿔 + 안쪽 연보라 면)
	for sx in [-1.0, 1.0]:
		_p("cone:4", paper, Vector3(sx * 0.2, 0.78, -0.02), Vector3(0.11, 0.22, 0.06), {"rot": Vector3(0, PI / 4, sx * -0.45)})
		_p("cone:4", "#e6dcf6", Vector3(sx * 0.195, 0.765, 0.02), Vector3(0.07, 0.15, 0.03), {"rot": Vector3(0, PI / 4, sx * -0.45), "outline": false})
	# 오른쪽 위 접혀 넘어간 귀퉁이
	_p("cone:3", "#e6dcf6", Vector3(0.31, 0.6, 0.14), Vector3(0.08, 0.12, 0.025), {"rot": Vector3(0.3, -0.4, -0.9)})
	# 몸 둘레를 도는 접힌 자국
	var ring: Array = []
	for i in 17:
		var a := i * TAU / 16.0
		ring.append(Vector3(cos(a) * r.x * 1.005, 0.42 + sin(a) * 0.1, sin(a) * r.z * 1.005))
	seam(ring, 16, 0.016)
	# 속 빈 눈 (빈 핍)
	for sx in [-1.0, 1.0]:
		var e := on_body(c, r, sx * 0.13, 0.52, 0.004)
		_p("torus", "#3a2d4f", e[0], Vector3(0.06, 0.07, 0.05), {"rot": e[1], "outline": false})
	var m := on_body(c, r, 0.0, 0.44, 0.004)
	_p("sphere:8", "#5a2a3a", m[0], Vector3(0.022, 0.026, 0.01), {"rot": m[1], "outline": false})
	blush(0.45, 0.25, 0.27, 0.045)
	# 가슴의 문양 구멍 넷 (힘을 나눠 숨긴 자리) — 마름모로 배치
	var holes := [["S", -0.075, 0.31], ["H", 0.075, 0.31], ["D", -0.075, 0.19], ["C", 0.075, 0.19]]
	for hh in holes:
		var q := on_body(c, r, hh[1], hh[2], 0.002)
		suit(hh[0], q[0], 0.07, "#6f5c99", false, q[1])
	# 작은 팔(종이 날개)과 발
	for sx in [-1.0, 1.0]:
		_p("cone:4", paper, Vector3(sx * 0.41, 0.36, 0.02), Vector3(0.07, 0.13, 0.03), {"rot": Vector3(0, 0, sx * -1.9)})
		_p("sphere:10", paper, Vector3(sx * 0.14, 0.04, 0.06), Vector3(0.08, 0.05, 0.1))
	return 0.9

# ───────── 쉬쉬 ♠J: 흰담비, 남색 목도리(시종), 은빛 ♠ 브로치, 끝만 까만 꼬리 ─────────
func _shushu() -> float:
	var fur := "#fbfbff"
	_p("capsule", fur, Vector3(0, 0.36, 0), Vector3(0.15, 0.13, 0.14))
	_p("sphere:12", "#eef1ff", Vector3(0, 0.33, 0.09), Vector3(0.1, 0.15, 0.06), {"outline": false})
	# 머리
	_p("sphere:18", fur, Vector3(0, 0.7, 0.02), Vector3(0.19, 0.17, 0.18))
	_p("sphere:12", fur, Vector3(0, 0.655, 0.16), Vector3(0.09, 0.065, 0.08))
	_p("sphere:8", INK, Vector3(0, 0.675, 0.24), 0.022, {"outline": false})
	for sx in [-1.0, 1.0]:
		_p("sphere:10", fur, Vector3(sx * 0.13, 0.83, -0.02), Vector3(0.06, 0.06, 0.03))
		_p("sphere:8", "#ffc4d6", Vector3(sx * 0.13, 0.83, 0.0), Vector3(0.035, 0.035, 0.02), {"outline": false})
		eye(Vector3(sx * 0.08, 0.72, 0.16), 0.032)
		# 수염 + 끝에 맺힌 서리
		for k in 2:
			var wy := 0.655 - k * 0.025
			_p("box", "#c8cde0", Vector3(sx * 0.15, wy, 0.17), Vector3(0.11, 0.006, 0.006), {"rot": Vector3(0, 0, sx * (0.12 - k * 0.2)), "outline": false})
			_p("sphere:6", "#dff4ff", Vector3(sx * 0.205, wy + sx * 0.0 + (0.006 - k * 0.012), 0.17), 0.011, {"outline": false, "emissive": true})
	blush(0.65, 0.12, 0.15, 0.035)
	# 시종의 남색 목도리 + 늘어진 끝 + 은빛 ♠ 브로치 (이레의 ♠ 구멍과 같은 모양)
	_p("cyl:16", "#3b4a6b", Vector3(0, 0.555, 0.0), Vector3(0.165, 0.055, 0.155))
	_p("box", "#3b4a6b", Vector3(0.1, 0.42, 0.13), Vector3(0.07, 0.22, 0.025), {"rot": Vector3(0.15, 0, 0.18)})
	_p("box", "#e9edf7", Vector3(0.115, 0.31, 0.145), Vector3(0.07, 0.02, 0.026), {"rot": Vector3(0.15, 0, 0.18), "outline": false})
	suit("S", Vector3(-0.03, 0.555, 0.165), 0.085, "#cfe0ff")
	# 팔·발
	for sx in [-1.0, 1.0]:
		_p("capsule", fur, Vector3(sx * 0.15, 0.4, 0.05), Vector3(0.035, 0.035, 0.035), {"rot": Vector3(0, 0, sx * 0.4)})
		_p("sphere:10", fur, Vector3(sx * 0.07, 0.04, 0.05), Vector3(0.05, 0.04, 0.07))
	# 꼬리: 하얗게 위로 말려 올라가다 끝만 까맣다 (잉크로 찍은 ♠ 끝)
	var tail := [Vector3(0, 0.18, -0.15), Vector3(0, 0.3, -0.29), Vector3(0, 0.48, -0.35), Vector3(0, 0.64, -0.32)]
	for i in tail.size():
		_p("sphere:12", fur, tail[i], 0.075 - i * 0.004)
	_p("sphere:12", INK, Vector3(0, 0.75, -0.27), Vector3(0.065, 0.08, 0.065))
	# 등줄기를 따라 난 접힌 자국
	seam([Vector3(0, 0.6, -0.148), Vector3(0, 0.4, -0.152), Vector3(0, 0.22, -0.145)], 7)
	return 0.95

# ───────── 미라주 ♦Q: 아기 공작, 거울 깃털 부채, 금관과 ♦ 보석, 아지랑이 반짝 ─────────
func _mirage() -> float:
	var teal := "#2fa6c8"
	var c := Vector3(0, 0.34, 0)
	_p("sphere:18", teal, c, Vector3(0.26, 0.27, 0.25))
	_p("sphere:12", "#a8e6f0", Vector3(0, 0.3, 0.15), Vector3(0.15, 0.17, 0.1), {"outline": false})
	_p("sphere:18", teal, Vector3(0, 0.68, 0.03), Vector3(0.19, 0.18, 0.18))
	_p("cone:6", "#ffc94a", Vector3(0, 0.64, 0.21), Vector3(0.04, 0.08, 0.035), {"rot": Vector3(PI / 2, 0, 0)})
	for sx in [-1.0, 1.0]:
		eye(Vector3(sx * 0.08, 0.7, 0.15), 0.032)
		# 눈가 흰 무늬 (공작 얼굴)
		_p("sphere:8", "#ffffff", Vector3(sx * 0.1, 0.665, 0.145), Vector3(0.045, 0.012, 0.01), {"outline": false})
		_p("sphere:10", "#2b8fb0", Vector3(sx * 0.24, 0.36, 0.0), Vector3(0.06, 0.13, 0.1), {"rot": Vector3(0, 0, sx * -0.25)})
		_p("cone:4", "#ffc94a", Vector3(sx * 0.08, 0.06, 0.05), Vector3(0.03, 0.08, 0.03), {"rot": Vector3(PI, 0, 0)})
	blush(0.63, 0.12, 0.15, 0.035)
	# 볏 세 가닥 + 작은 금관 + 주황 ♦ 보석
	for k in 3:
		var a := (k - 1) * 0.35
		_p("cyl:6", "#2b8fb0", Vector3(sin(a) * 0.08, 0.92, -0.02), Vector3(0.008, 0.12, 0.008), {"rot": Vector3(0, 0, -a), "outline": false})
		_p("sphere:8", "#3fbf9f", Vector3(sin(a) * 0.15, 0.99, -0.02), 0.025)
	_p("cyl:10", "#ffc94a", Vector3(0, 0.84, 0.0), Vector3(0.09, 0.035, 0.09))
	for k in 5:
		var a := k * TAU / 5.0
		_p("cone:4", "#ffc94a", Vector3(cos(a) * 0.08, 0.875, sin(a) * 0.08), Vector3(0.022, 0.05, 0.022))
	suit("D", Vector3(0, 0.84, 0.095), 0.08, "#ff8a3d")
	# 꼬리 부채: 깃털 끝의 '눈알'이 전부 작은 거울
	var fc := Vector3(0, 0.42, -0.2)
	for k in 7:
		var a := (k - 3) * 0.36
		var tip := fc + Vector3(sin(a) * 0.5, cos(a) * 0.5, -0.04)
		_p("sphere:12", "#3fbf9f", fc + Vector3(sin(a) * 0.27, cos(a) * 0.27, -0.03), Vector3(0.07, 0.25, 0.02), {"rot": Vector3(0, 0, -a)})
		_p("cyl:16", "#eaf8ff", tip, Vector3(0.065, 0.012, 0.065), {"rot": Vector3(PI / 2, 0, 0), "emissive": true})
		_p("torus", "#ffc94a", tip + Vector3(0, 0, 0.004), Vector3(0.068, 0.068, 0.05), {"outline": false})
		_p("torus", "#ffc94a", tip + Vector3(0, 0, -0.012), Vector3(0.068, 0.068, 0.05), {"outline": false})
		if k == 1: # 깃털 하나에 난 접힌 자국
			seam([fc + Vector3(sin(a) * 0.08, cos(a) * 0.08, -0.06), fc + Vector3(sin(a) * 0.42, cos(a) * 0.42, -0.06)], 6, 0.016)
	# 아지랑이 반짝
	for q in [Vector3(-0.34, 0.75, 0.1), Vector3(0.36, 0.62, 0.08), Vector3(-0.3, 0.2, 0.15), Vector3(0.28, 0.95, -0.05)]:
		_p("octa", "#fff3a8", q, Vector3(0.02, 0.04, 0.01), {"outline": false, "emissive": true})
	return 1.05

# ───────── 모아 ♣K: 볼이 빵빵한 다람쥐, 도토리 깍정이 왕관 + ♣ 보석, 단풍잎 망토, 곳간 자루 ─────────
func _moa() -> float:
	var fur := "#dc8a48"
	# 크고 북슬한 꼬리 (뒤로 크게 말려 올라감)
	var tail := [Vector3(0, 0.16, -0.36), Vector3(0, 0.34, -0.5), Vector3(0, 0.55, -0.54), Vector3(0, 0.74, -0.48), Vector3(0, 0.86, -0.36)]
	for i in tail.size():
		_p("sphere:14", "#f0bd85" if i == tail.size() - 1 else "#c06a30", tail[i], 0.16 - i * 0.012)
	_p("sphere:18", fur, Vector3(0, 0.3, 0), Vector3(0.26, 0.27, 0.25))
	_p("sphere:12", "#f6e2c4", Vector3(0, 0.27, 0.15), Vector3(0.16, 0.18, 0.11), {"outline": false})
	var hc := Vector3(0, 0.68, 0.04)
	var hr := Vector3(0.24, 0.21, 0.21)
	_p("sphere:20", fur, hc, hr)
	for sx in [-1.0, 1.0]:
		# 도토리로 빵빵한 볼
		var ck := on_body(hc, hr, sx * 0.15, 0.6, -0.04)
		_p("sphere:14", "#f0b27a", ck[0], Vector3(0.1, 0.085, 0.08))
		var e := on_body(hc, hr, sx * 0.085, 0.71, 0.0)
		eye(e[0], 0.03)
		# 귀 + 털 뭉치
		_p("cone:6", fur, Vector3(sx * 0.14, 0.87, 0.0), Vector3(0.055, 0.1, 0.04), {"rot": Vector3(0, 0, sx * -0.3)})
		_p("cone:4", "#8a4a20", Vector3(sx * 0.17, 0.96, 0.0), Vector3(0.02, 0.05, 0.02), {"rot": Vector3(0, 0, sx * -0.5), "outline": false})
		_p("sphere:10", fur, Vector3(sx * 0.22, 0.33, 0.1), Vector3(0.06, 0.08, 0.06))
		_p("sphere:10", "#8a4a20", Vector3(sx * 0.1, 0.04, 0.06), Vector3(0.07, 0.04, 0.09))
	var ns := on_body(hc, hr, 0.0, 0.64, 0.0)
	_p("sphere:8", "#5a2a3a", ns[0], Vector3(0.025, 0.018, 0.012), {"outline": false})
	_p("smile", "#5a2a3a", ns[0] + Vector3(0, -0.035, -0.005), Vector3(0.025, 0.02, 0.01), {"rot": Vector3(0, 0, PI), "outline": false})
	# 도토리 깍정이 왕관 + 꼭지 + 초록 ♣ 보석
	_p("sphere:14", "#8a5a2b", Vector3(0, 0.88, 0.02), Vector3(0.14, 0.06, 0.14))
	for k in 10:
		var a := k * TAU / 10.0
		_p("sphere:6", "#6e4520", Vector3(cos(a) * 0.12, 0.885, 0.02 + sin(a) * 0.12), 0.022, {"outline": false})
	_p("cyl:6", "#6e4520", Vector3(0, 0.95, 0.02), Vector3(0.015, 0.05, 0.015))
	suit("C", Vector3(0, 0.88, 0.17), 0.07, "#2f9e6e")
	# 곳간 자루
	_p("sphere:12", "#d8c49a", Vector3(0.27, 0.2, 0.12), Vector3(0.1, 0.11, 0.09))
	_p("cyl:8", "#a8885a", Vector3(0.27, 0.31, 0.12), Vector3(0.04, 0.02, 0.04))
	_p("sphere:8", "#a0662c", Vector3(0.27, 0.36, 0.12), Vector3(0.035, 0.03, 0.03))
	# 단풍잎 망토 (다섯 갈래) + 잎맥 하나가 접힌 자국
	var lc := Vector3(0, 0.44, -0.25)
	for k in 5:
		var a := (k - 2) * 0.62
		_p("cone:4", "#e2552f", lc + Vector3(sin(a) * 0.1, cos(a) * 0.1, 0), Vector3(0.09, 0.22, 0.02), {"rot": Vector3(-0.15, 0, -a)})
	_p("sphere:10", "#e2552f", lc, Vector3(0.12, 0.1, 0.02))
	_p("cyl:6", "#9c3a1e", lc + Vector3(0, -0.16, 0), Vector3(0.012, 0.09, 0.012), {"outline": false})
	seam([lc + Vector3(0, -0.06, -0.03), lc + Vector3(0, 0.26, -0.05)], 6, 0.016)
	return 1.05

# ───────── 하나 ♥A: 막 태어난 아기 새, 알껍데기 모자(금 = 접힌 자국), 빨간 ♥ 보석, 꽃잎 ─────────
func _hana() -> float:
	var c := Vector3(0, 0.34, 0)
	var r := Vector3(0.33, 0.31, 0.31)
	_p("sphere:22", "#ffd3df", c, r)
	# 알껍데기 모자 + 지그재그 테두리
	_p("sphere:18", "#fffaf0", Vector3(0, 0.56, 0.0), Vector3(0.3, 0.2, 0.3))
	for k in 12:
		var a := k * TAU / 12.0
		_p("cone:4", "#fffaf0", Vector3(cos(a) * 0.29, 0.47, sin(a) * 0.29), Vector3(0.05, 0.07, 0.03), {"rot": Vector3(PI, -a + PI / 2, 0)})
	# 껍데기의 금(접힌 자국) — 지그재그로 갈라진 선
	seam([Vector3(-0.2, 0.66, 0.15), Vector3(-0.1, 0.7, 0.2), Vector3(0.0, 0.66, 0.22), Vector3(0.1, 0.7, 0.2), Vector3(0.2, 0.66, 0.15)], 9, 0.016)
	suit("H", Vector3(0.0, 0.6, 0.27), 0.085, "#e2475f")
	# 얼굴
	for sx in [-1.0, 1.0]:
		var e := on_body(c, r, sx * 0.11, 0.4, 0.0)
		eye(e[0], 0.034)
		# 날개 + 발
		_p("sphere:10", "#ffbfd0", Vector3(sx * 0.32, 0.32, 0.0), Vector3(0.05, 0.12, 0.09), {"rot": Vector3(0, 0, sx * -0.4)})
		_p("cone:4", "#f6a040", Vector3(sx * 0.09, 0.03, 0.12), Vector3(0.04, 0.07, 0.03), {"rot": Vector3(PI / 2, 0, 0)})
	var bk := on_body(c, r, 0.0, 0.32, 0.0)
	_p("cone:6", "#f6a040", bk[0] + Vector3(0, 0, 0.02), Vector3(0.04, 0.07, 0.035), {"rot": Vector3(PI / 2, 0, 0)})
	blush(0.33, 0.19, 0.25, 0.045)
	# 털에 붙은 꽃잎
	for q in [Vector3(-0.22, 0.2, 0.2), Vector3(0.24, 0.42, 0.16), Vector3(0.1, 0.12, 0.27), Vector3(-0.28, 0.48, 0.05), Vector3(0.18, 0.05, 0.22)]:
		_p("sphere:8", "#ff9bc0", q, Vector3(0.035, 0.02, 0.012), {"rot": Vector3(0.4, 0.3, q.x * 3.0), "outline": false})
	for k in 3:
		_p("cone:6", "#ffbfd0", Vector3((k - 1) * 0.05, 0.3, -0.3), Vector3(0.035, 0.08, 0.03), {"rot": Vector3(-1.1, 0, (k - 1) * -0.4)})
	return 0.85
