# 개발용: 유닛 1체 초상 렌더 (UNIT 환경변수). 벽화풍 시안의 원본으로 사용.
extends Node3D

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(OS.get_environment("BG")) if OS.get_environment("BG") != "" else Color("#ffffff")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.42
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 0.85
	add_child(sun)
	var id := OS.get_environment("UNIT")
	if not Defs.unit_map.has(id): # 시즌 유닛: 깃발 켜고 다시 찾기
		Defs.set_season2(true)
		Defs.set_season3(true)
	var n := Chibi.build_unit(id)
	n.rotation.y = float(OS.get_environment("ROT")) if OS.get_environment("ROT") != "" else 0.45
	add_child(n)
	var h: float = n.get_meta("height")
	var cam := Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(0, h * 0.7, h * 2.9 + 0.5)
	add_child(cam)
	cam.look_at(Vector3(0, h * 0.48, 0))
	if OS.get_environment("SNAP_OUT") != "": # 한 장 저장하고 끝
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SNAP_OUT"))
		get_tree().quit()
