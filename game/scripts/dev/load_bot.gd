# 개발용: 부하 시험 봇 하나. 서버의 Net 과 RPC 이름·설정을 똑같이 맞춰 둔다(경로 "Net" 으로 맞물림).
# load_test.gd 가 봇마다 따로 SceneMultiplayer 를 붙인 하위 트리를 만들고 이 노드를 "Net" 이름으로 넣는다.
# 행동: 인사 → 빠른 대전 → 준비 단계에 가끔 새로고침·경험치 사기 후 준비 → 전투 받으면 2~6초 뒤 다 봤다고 알림
#       → 내가 탈락하면 다시 빠른 대전(끝없이 돌며 방이 계속 생기고 닫힘)
extends Node

var url := "ws://127.0.0.1:8910"
var variant := "classic"
var stats: Dictionary           # 모든 봇이 함께 쓰는 집계 (load_test.gd 가 넘김)
var idx := 0
var seat := -1
var _ready_key := ""
var _done_in := -1.0
var _sample := 0

func begin() -> void:
	var sm := SceneMultiplayer.new()
	sm.server_relay = false
	sm.allow_object_decoding = false
	get_tree().set_multiplayer(sm, get_parent().get_path())
	var peer := WebSocketMultiplayerPeer.new()
	peer.inbound_buffer_size = 1 << 20
	peer.outbound_buffer_size = 1 << 16
	peer.max_queued_packets = 1024
	if peer.create_client(url) != OK:
		stats.fail += 1
		return
	sm.multiplayer_peer = peer
	sm.connected_to_server.connect(func():
		stats.connected += 1
		c_hello.rpc_id(1, 2, "Bot%d" % idx, {}))
	sm.connection_failed.connect(func(): stats.fail += 1)
	sm.server_disconnected.connect(func():
		stats.dropped += 1
		stats.connected -= 1)

func _process(dt: float) -> void:
	if _done_in >= 0.0:
		_done_in -= dt
		if _done_in < 0.0:
			c_done.rpc_id(1)

func _count(msg: Variant) -> void:
	_sample += 1
	if _sample % 10 == 0: # 크기 재기는 10번에 한 번 (봇 쪽 CPU 아끼기)
		var n := var_to_bytes(msg).size()
		stats.bytes_sampled += n
		stats.msgs_sampled += 1
		stats.max_msg = maxi(stats.max_msg, n)

# ── 서버 → 봇 ──
@rpc("authority", "call_remote", "reliable")
func s_welcome(info: Dictionary) -> void:
	stats.welcomed += 1
	if info.has("s2"): # 서버가 시즌 유닛을 보내면 봇도 알아야 한다
		Defs.set_season2(bool(info.s2))
		Defs.set_season3(bool(info.get("s3", false)))
	c_quick.rpc_id(1, variant)

@rpc("authority", "call_remote", "reliable")
func s_error(key: String) -> void:
	stats.errors[key] = int(stats.errors.get(key, 0)) + 1

@rpc("authority", "call_remote", "reliable")
func s_lobby(_info: Dictionary) -> void:
	stats.lobby_msgs += 1

@rpc("authority", "call_remote", "reliable")
func s_start(p_seat: int, _token := "", _code := "") -> void:
	seat = p_seat
	stats.started += 1

@rpc("authority", "call_remote", "reliable")
func s_state(snap: Dictionary) -> void:
	stats.states += 1
	_count(snap)
	var ps: Array = snap.get("players", [])
	if seat >= 0 and seat < ps.size() and not ps[seat].get("alive", true):
		stats.finished += 1
		seat = -1
		c_quick.rpc_id(1, variant) # 탈락 → 다시 줄 서기
		return
	if snap.get("phase", "") == "planning":
		var key := "%s-%s" % [snap.get("stage", 0), snap.get("round", 0)]
		if key != _ready_key:
			_ready_key = key
			if randf() < 0.5:
				c_act.rpc_id(1, "reroll", [])
			if randf() < 0.3:
				c_act.rpc_id(1, "buy_xp", [])
			if randf() < 0.5:
				c_act.rpc_id(1, "buy", [randi() % 5])
			c_ready.rpc_id(1)

@rpc("authority", "call_remote", "reliable")
func s_me(p: Dictionary) -> void:
	stats.mes += 1
	_count(p)

@rpc("authority", "call_remote", "reliable")
func s_combat(m: Dictionary) -> void:
	stats.combats += 1
	_count(m)
	_done_in = randf_range(2.0, 6.0)

@rpc("authority", "call_remote", "reliable")
func s_emote(_pidx: int, _e: String) -> void:
	pass

# ── 봇 → 서버 (몸통은 서버 쪽 Net 에만 의미 있음) ──
@rpc("any_peer", "call_remote", "reliable")
func c_hello(_proto: int, _name: String, _skins: Dictionary) -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_quick(_v: String) -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_create(_v: String) -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_join(_code: String) -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_start() -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_leave() -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_act(_action: String, _args: Array) -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_ready() -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_done() -> void: pass
@rpc("any_peer", "call_remote", "reliable")
func c_emote(_e: String) -> void: pass
