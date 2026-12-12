# 개발용: 온라인 재접속 시험. 방을 만들어 판을 시작하고, 몇 초 뒤 연결을 끊었다가 같은 자리로 돌아오는지 본다.
# godot --headless --path game res://scenes/server.tscn -- --port=8931 &
# godot --headless --path game res://scenes/rejoin_test.tscn -- --url=ws://127.0.0.1:8931
extends Node

var _t := 0.0
var _seat := -1
var _dropped := false
var _back := false
var _bad_sent := false
var _asked := false

func _ready() -> void:
	Settings.values["nickname"] = "Rejoin"
	var url := "ws://127.0.0.1:8931"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--url="):
			url = a.substr(6)
	Net.status_changed.connect(_on_status)
	Net.connect_client(url)

func _on_status() -> void:
	if Net.status == "online" and not _asked:
		_asked = true
		Net.create_room()
	if not Net.lobby.is_empty() and not Net.lobby.get("started", false) and Net.lobby.get("host", false):
		Net.start_room()

func _process(dt: float) -> void:
	_t += dt
	if _t > 45.0:
		print("REJOIN FAIL timeout seat=", _seat, " status=", Net.status, " err=", Net.error_key)
		get_tree().quit(1)
		return
	if not Game.is_online() or Game.players.is_empty():
		if _dropped and not Game.is_online():
			print("REJOIN FAIL left the game: ", Net.error_key)
			get_tree().quit(1)
		return
	if not _dropped and _t > 4.0:
		_seat = Game.me_idx
		_dropped = true
		print("[test] dropping connection at seat ", _seat, " stage ", Game.stage, "-", Game.round)
		Net.multiplayer.multiplayer_peer.close()
		Net._on_server_gone()
		return
	if _dropped and not _back and Net._retry_until == 0 and Net.status == "online" and Game.players.size() == 8 and Game.me().get("human", false):
		_back = true
		print("[test] back at seat ", Game.me_idx, " (was ", _seat, ") human=", Game.me().human, " t=", snappedf(_t, 0.1))
		if Game.me_idx != _seat:
			print("REJOIN FAIL wrong seat")
			get_tree().quit(1)
			return
		Net.c_rejoin.rpc_id(1, String(Net.rejoin.code), "0".repeat(32)) # 틀린 열쇠는 거절돼야 한다
		_bad_sent = true
		return
	if _bad_sent and Net.error_key == "NET_ERR_REJOIN":
		print("REJOIN OK (bad token refused)")
		get_tree().quit(0)
