# 서버 실행: godot --headless --path game res://scenes/server.tscn -- --port=8910
extends Node

func _ready() -> void:
	Engine.max_fps = 30
	var port := Net.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.substr(7))
		if a.begins_with("--quick-wait="): # 시험용: 빠른 대전 대기 시간
			Net.QUICK_WAIT = float(a.substr(13))
	var env := OS.get_environment("PORT") # 호스팅 서비스가 정해 주는 포트
	if env.is_valid_int():
		port = int(env)
	var err := Net.start_server(port)
	if err != OK:
		push_error("server failed to listen on %d (%d)" % [port, err])
		get_tree().quit(1)
