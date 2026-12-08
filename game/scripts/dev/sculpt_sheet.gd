# 개발용: 캐릭터 조형 시안 — 위: 지금(도형 조립) / 아래: 조각형(도형을 녹여 붙인 한 덩어리)
extends Control

const CELL := 300

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#fff3fa")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var ids := ["goblin", "slime", "orc_kid", "skink"]
	var grid := GridContainer.new()
	grid.columns = ids.size() + 1
	grid.position = Vector2(16, 10)
	add_child(grid)
	grid.add_child(Control.new())
	for id in ids:
		var l := Style.label(Defs.unit_name(id), 24, Style.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(CELL, 36)
		grid.add_child(l)
	for r in 2:
		var l := Style.label(["A\n지금", "B\n조각형"][r], 24, Style.INK_SOFT)
		l.custom_minimum_size = Vector2(90, CELL)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(l)
		for id in ids:
			var m: Node3D = Chibi.build_unit(id) if r == 0 else SculptProto.build(id)
			grid.add_child(_cell(m, r))

func _cell(m: Node3D, r: int) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Style.box(Color("#f6eef6") if r == 0 else Color.WHITE, Color("#e6d6ea"), 18, 2, 0))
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
	m.rotation.y = 0.35
	vp.add_child(m)
	var h: float = m.get_meta("height")
	var cam := Camera3D.new()
	cam.fov = 30
	cam.look_at_from_position(Vector3(0, h * 0.62, h * 2.3 + 0.5), Vector3(0, h * 0.48, 0))
	vp.add_child(cam)
	return box
