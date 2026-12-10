# 개발용: 시즌 3 시안 — 용암 지대(Cinder Forge) 주민 8마리. 위: A 불씨 / 아래: B 흑요석 팔레트
# 게임 데이터는 건드리지 않는 조형 시안이다 (tactics/docs/lore/12_cinder_forge.md).
extends Control

const CELL := 218

const CAST := [
	{"id": "ember_newt", "name": "깜부기", "en": "Ember Newt", "card": "♣3 · 1코 · 전사", "col": "#2f9e6e", "line": "망치 콩! (+화상)"},
	{"id": "soot_puff", "name": "숯뭉치", "en": "Soot Puff", "card": "♦4 · 1코 · 원거리", "col": "#ff8a3d", "line": "불씨 튕기기"},
	{"id": "bellows_toad", "name": "풀무 두꺼비", "en": "Bellows Toad", "card": "♥6 · 2코 · 탱커", "col": "#e2475f", "line": "따뜻한 풀무질 (회복)"},
	{"id": "magma_crab", "name": "용암 게", "en": "Magma Crab", "card": "♠7 · 2코 · 암살자", "col": "#3b4a6b", "line": "흑요석 집게 기습"},
	{"id": "anvil_tortoise", "name": "모루 거북", "en": "Anvil Tortoise", "card": "♥8 · 3코 · 탱커", "col": "#e2475f", "line": "모루 울림 (주변 기절)"},
	{"id": "cinder_fox", "name": "불꼬리 여우", "en": "Cinder Fox", "card": "♠9 · 3코 · 전사", "col": "#3b4a6b", "line": "불꼬리 회오리"},
	{"id": "crucible", "name": "도가니", "en": "Crucible", "card": "♣Q · 4코 · 마법사", "col": "#2f9e6e", "line": "녹인 금 붓기"},
	{"id": "forge_master", "name": "화로장 살라", "en": "Forgemaster Sala", "card": "♦A · 5코 · 우두머리", "col": "#ff8a3d", "line": "조폐 망치 (기절 + 칩)"},
]

var _variant := 0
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
	v.add_child(Style.label("시즌 3 시안 — 용암 지대 Cinder Forge 8마리  ·  땅의 표식: 빛나는 불씨 금 · 대장간 도구 · 문양 찍힌 갓 주조 칩", 22, Style.INK))
	var grid := GridContainer.new()
	grid.columns = CAST.size() + 1
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	grid.add_child(Control.new())
	for c in CAST:
		var hv := VBoxContainer.new()
		hv.custom_minimum_size = Vector2(CELL, 0)
		hv.add_theme_constant_override("separation", -2)
		var n := Style.label(c.name, 24, Color(c.col))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hv.add_child(n)
		var cd := Style.label("%s\n%s" % [c.en, c.card], 14, Style.INK_SOFT)
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hv.add_child(cd)
		grid.add_child(hv)
	for r in 2:
		var l := Style.label(["A", "B"][r], 24, Style.INK_SOFT)
		l.custom_minimum_size = Vector2(40, CELL)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(l)
		for c in CAST:
			grid.add_child(_cell(_build(c.id, r), 0))
	grid.add_child(Control.new())
	for c in CAST:
		var q := Style.label(c.line, 15, Style.INK)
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
	e.ambient_light_energy = 0.8
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25 if r == 0 else 205, 0)
	sun.light_energy = 1.05
	vp.add_child(sun)
	m.rotation.y = 0.35 if r == 0 else PI + 0.45
	vp.add_child(m)
	var h: float = m.get_meta("height")
	var cam := Camera3D.new()
	cam.fov = 30
	var hd := maxf(h, 0.9)
	cam.look_at_from_position(Vector3(0, hd * 0.6, hd * 2.2 + 0.5), Vector3(0, h * 0.47, 0))
	vp.add_child(cam)
	return box

func _build(id: String, variant: int) -> Node3D:
	var b := Chibi.new()
	var root := b.begin(id)
	var h := LavaModels.sculpt(b, root, id, variant)
	var n := b.finish(0.018, false)
	n.set_meta("height", h)
	return n
