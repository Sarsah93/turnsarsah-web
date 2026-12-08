# 모델 갤러리: 전 유닛을 격자로 세워 촬영 (개발용)
extends Node3D

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#fff3fa")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#ffffff")
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var only: String = OS.get_environment("ONLY")
	var ids: Array = []
	for d in Defs.all_units:
		if only == "" or d.id in only.split(","):
			ids.append(d.id)
	var cols := 9
	for i in ids.size():
		var n := Chibi.build_unit(ids[i])
		n.position = Vector3((i % cols - (cols - 1) / 2.0) * 1.25, 0, (i / cols) * 1.35)
		add_child(n)
		var lab := Label3D.new()
		lab.text = Defs.unit_name(ids[i])
		lab.font_size = 28
		lab.pixel_size = 0.004
		lab.position = n.position + Vector3(0, -0.12, 0.45)
		lab.rotation_degrees = Vector3(-50, 0, 0)
		lab.modulate = Color("#3a2d4f")
		add_child(lab)
	var cam := Camera3D.new()
	var rows := ceili(ids.size() / float(cols))
	cam.fov = 40
	cam.position = Vector3(0, 6.2 + rows * 0.6, (rows - 1) * 0.67 + 7.0 + rows * 0.3)
	add_child(cam)
	cam.look_at(Vector3(0, 0.4, (rows - 1) * 0.67))
