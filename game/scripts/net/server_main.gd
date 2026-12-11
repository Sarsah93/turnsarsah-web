# 서버 실행: godot --headless --path game res://scenes/server.tscn -- --port=8910
extends Node

func _ready() -> void:
	Engine.max_fps = 30
	var port := Net.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.substr(7))
		if a.begins_with("--fps="): # 시험용: 서버 프레임 수
			Engine.max_fps = int(a.substr(6))
		if a.begins_with("--quick-wait="): # 시험용: 빠른 대전 대기 시간
			Net.QUICK_WAIT = float(a.substr(13))
	var env := OS.get_environment("PORT") # 호스팅 서비스가 정해 주는 포트
	if env.is_valid_int():
		port = int(env)
	if "--stats" in OS.get_cmdline_user_args(): # 5초마다 접속·방·메모리·프레임 (부하 시험·운영 점검용)
		_stats = true
	var err := Net.start_server(port)
	if err != OK:
		push_error("server failed to listen on %d (%d)" % [port, err])
		get_tree().quit(1)

var _stats := false
var _t := 0.0
var _worst := 0.0

func _process(dt: float) -> void:
	if not _stats:
		return
	_worst = maxf(_worst, dt)
	_t += dt
	if _t < 5.0:
		return
	_t = 0.0
	var lobby := 0
	var games := 0
	for code in Net.rooms:
		var r = Net.rooms[code]
		if r.state == "lobby":
			lobby += 1
		elif r.state == "game":
			games += 1
	print("[stats] peers=%d hello=%d rooms=%d lobby=%d games=%d fps=%d worst_frame=%.0fms static=%.1fMB peak=%.1fMB objs=%d" % [
		multiplayer.get_peers().size(), Net.peer_info.size(), Net.rooms.size(), lobby, games, Engine.get_frames_per_second(), _worst * 1000.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT)])
	_worst = 0.0
