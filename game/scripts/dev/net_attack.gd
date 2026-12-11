# 개발용: 서버 방어 시험(나쁜 클라이언트 흉내). 서버를 띄운 뒤:
# godot --headless --path game res://scenes/net_bot.tscn -- --attack --url=ws://127.0.0.1:8910
extends Node

var _step := 0
var _t := 0.0
var _log: Array = []

func _ready() -> void:
	Net.status_changed.connect(func(): if Net.error_key != "": _log.append(Net.error_key))
	multiplayer.server_disconnected.connect(func(): print("[attack] disconnected by server at step ", _step))
	# 1) 인사 전에 행동부터 (무시돼야 함)
	var peer := WebSocketMultiplayerPeer.new()
	peer.create_client(OS.get_environment("ATTACK_URL") if OS.get_environment("ATTACK_URL") != "" else "ws://127.0.0.1:8910")
	multiplayer.multiplayer_peer = peer
	Net.role = "attack" # Net 의 정상 인사를 막고 직접 보냄
	multiplayer.connected_to_server.connect(_go)

func _go() -> void:
	Net.c_act.rpc_id(1, "buy", [0])
	Net.c_join.rpc_id(1, "ABCD")
	# 2) 이상한 이름·거대한 꾸미기 목록
	var big := {}
	for i in 500:
		big["k%d" % i] = "v".repeat(40)
	Net.c_hello.rpc_id(1, Net.PROTO, "[color=red]ADMIN[/color]" + String.chr(0x202e) + String.chr(7) + "x".repeat(200), big)
	Net.c_hello.rpc_id(1, Net.PROTO, "Second", {}) # 두 번째 인사는 무시
	_step = 1

func _process(dt: float) -> void:
	_t += dt
	match _step:
		1:
			if _t > 1.0:
				# 3) 방 코드 맞히기
				for i in 10:
					Net.c_join.rpc_id(1, "Z%03d" % i)
				_step = 2
				_t = 0.0
		2:
			if _t > 1.0:
				print("[attack] errors after guessing: ", _log.slice(-3))
				# 4) 나쁜 인자 + 다른 사람에게 가짜 상태 보내기 시도
				Net.c_create.rpc_id(1, "classic")
				Net.c_act.rpc_id(1, "move", [[1, [2, [3]]], {"kind": "board", "hex": Vector2i(99, 99)}])
				Net.c_act.rpc_id(1, "give_gold", [999])
				Net.s_state.rpc_id(1, {"phase": "over"})
				_step = 3
				_t = 0.0
		3:
			if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
				_step = 4
			elif _t > 0.5:
				# 5) 요청 폭주 → 끊겨야 함
				for i in 400:
					Net.c_ready.rpc_id(1)
				_t = 0.0
				if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED or _step_age() > 8.0:
					_step = 4
		4:
			print("[attack] done; connected=", multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED)
			get_tree().quit(0)

var _s3 := -1.0
func _step_age() -> float:
	if _s3 < 0.0:
		_s3 = Time.get_ticks_msec() / 1000.0
	return Time.get_ticks_msec() / 1000.0 - _s3
