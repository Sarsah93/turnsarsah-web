# 개발용: 시즌 2 시안 — 이레귤러 '이레' + 전설 4마리(쉬쉬 ♠J · 미라주 ♦Q · 모아 ♣K · 하나 ♥A)
# 위: 앞모습 / 아래: 뒷모습. 게임 데이터는 건드리지 않는 조형 시안이다 (tactics/docs/lore/10_seasons.md).
# 공통 표식: ① 무지갯빛 '접힌 자국'(점선) ② 이레의 구멍과 같은 모양의 문양 보석 ③ 눈 하이라이트가 속 빈 고리
extends Control

const CELL := 320

const CAST := [
	{"id": "irry", "name": "이레", "en": "Irry", "card": "✦ 두 번째 조커", "col": "#a35cff", "line": "…여기 있어도 돼?"},
	{"id": "shushu", "name": "쉬쉬", "en": "Shushu", "card": "♠J · 겨울의 시종 · 흰담비", "col": "#3b4a6b", "line": "안 보이면, 안 사라져."},
	{"id": "mirage", "name": "미라주", "en": "Mirage", "card": "♦Q · 여름의 여왕 · 아기 공작", "col": "#ff8a3d", "line": "날 보지 말고, 거울을 봐."},
	{"id": "moa", "name": "모아", "en": "Stash", "card": "♣K · 가을의 왕 · 다람쥐", "col": "#2f9e6e", "line": "다 모아 두면, 겨울이 와도 괜찮아."},
	{"id": "hana", "name": "하나", "en": "Hana", "card": "♥A · 봄의 첫 주 · 아기 새", "col": "#e2475f", "line": "넘어지면, 처음부터 다시."},
]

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

func _build(id: String) -> Node3D:
	var b := Chibi.new()
	var root := b.begin(id)
	var h := LegendModels.sculpt(b, root, id)
	var n := b.finish(0.018, false)
	n.set_meta("height", h)
	return n
