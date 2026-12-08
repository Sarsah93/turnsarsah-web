# 개발용: 앱 아이콘 원본 — 3D 와일디(봇 도우미)를 투명 배경에 비스듬히 렌더. 합성은 tools/make_icon.py
# 사용: tools/snap.sh res://scenes/icon_render.tscn out.png 1024 1024 1.0
extends Node3D

func _ready() -> void:
	get_viewport().transparent_bg = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#fff4fa")
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.light_energy = 0.62
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, -150, 0)
	rim.light_energy = 0.3
	rim.light_color = Color("#ffd0ec")
	add_child(rim)
	var bot := Chibi.build_avatar("#ff5fa2")
	bot.rotation.y = float(OS.get_environment("ROT")) if OS.get_environment("ROT") != "" else 0.42
	bot.rotation.x = 0.06
	add_child(bot)
	var cam := Camera3D.new()
	cam.fov = 24
	cam.position = Vector3(0.0, 1.55, 4.6)
	add_child(cam)
	cam.look_at(Vector3(0, 0.72, 0))
