# 개발용: 캐릭터 개성 시안 시트 — 열: 대표 유닛 8종, 행: A 지금 / B 표정 / C 표정 + 개성 표식
# 칸마다 얼굴 위주 클로즈업으로 찍는다. 실제 게임 데이터는 바꾸지 않는다(비교용 덮어쓰기만).
extends Control

const CAST := [
	["goblin", "장난꾸러기", "Prankster",
		{"eyes": "wink", "mouth": "fang"}, {"eyes": "wink", "mouth": "fang", "marks": ["bandaid", "freckles"]}],
	["goblin_shaman", "졸린 현자", "Sleepy sage",
		{"eyes": "half", "mouth": "o"}, {"eyes": "half", "mouth": "o", "brows": "elder"}],
	["orc_kid", "수줍은 꼬마", "Shy kid",
		{"eyes": "teary", "mouth": "o", "brows": "worried"}, {"eyes": "teary", "mouth": "o", "brows": "worried", "marks": ["blush", "sweat"]}],
	["orc_savage", "허세 전사", "Show-off",
		{"eyes": "big", "mouth": "grin", "brows": "bold"}, {"eyes": "big", "mouth": "grin", "brows": "bold", "marks": ["scar"]}],
	["slime", "해맑음", "Sunny",
		{"eyes": "happy", "mouth": "open"}, {"eyes": "happy", "mouth": "tongue", "marks": ["blush"]}],
	["skink", "호기심", "Curious",
		{"eyes": "sparkle", "mouth": "cat"}, {"eyes": "sparkle", "mouth": "cat", "brows": "up", "marks": ["freckles"]}],
	["vulture", "시큰둥", "Unimpressed",
		{"eyes": "half", "mouth": "flat"}, {"eyes": "half", "mouth": "flat", "marks": ["patch"]}],
	["golden_goblin", "자신만만", "Cocky",
		{"eyes": "big", "mouth": "fang", "brows": "bold"}, {"eyes": "wink", "mouth": "fang", "brows": "bold", "marks": ["blush"]}],
]
const CELL := 232

func _ready() -> void:
	var ko := "--lang=en" not in OS.get_cmdline_user_args()
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#fff3fa")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var grid := GridContainer.new()
	grid.columns = CAST.size() + 1
	grid.position = Vector2(16, 12)
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	add_child(grid)
	grid.add_child(Control.new())
	for row in CAST:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		for t in [[Defs.unit_name(row[0]), 24, Style.INK], [row[1] if ko else row[2], 24, Style.PINK]]:
			var l := Style.label(t[0], t[1], t[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		v.custom_minimum_size = Vector2(CELL, 64)
		grid.add_child(v)
	var rows_ko := ["A\n지금", "B\n표정", "C\n표정\n+표식"]
	var rows_en := ["A\nnow", "B\nfaces", "C\nfaces\n+marks"]
	for r in 3:
		var l := Style.label(rows_ko[r] if ko else rows_en[r], 24, Style.INK_SOFT)
		l.custom_minimum_size = Vector2(90, CELL)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(l)
		for row in CAST:
			var spec: Dictionary = Defs.unit(row[0]).model.duplicate(true)
			if r > 0:
				spec.merge(row[2 + r], true)
			grid.add_child(_cell(spec, r))

func _cell(spec: Dictionary, r: int) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Style.box(Color.WHITE if r > 0 else Color("#f6eef6"), Color("#e6d6ea"), 18, 2, 0))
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
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 0.85
	vp.add_child(sun)
	var m := Chibi.build(spec)
	m.rotation.y = 0.12
	vp.add_child(m)
	var h: float = m.get_meta("height")
	var cam := Camera3D.new()
	cam.fov = 28
	cam.look_at_from_position(Vector3(0, h * 0.78, h * 1.55 + 0.55), Vector3(0, h * 0.64, 0))
	vp.add_child(cam)
	return box
