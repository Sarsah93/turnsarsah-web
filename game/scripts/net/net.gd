# 온라인 대전 연결 (오토로드: Net). 같은 스크립트가 서버와 클라이언트 양쪽에서 돈다.
# - 클라이언트: 서버에 웹소켓으로 붙어 방에 들어가고, 받은 상태를 Game 에 넘긴다(Game.net_*).
# - 서버(scenes/server.tscn, --headless): 방들을 만들고 각 방의 판(ServerGame)을 돌린다.
# 주고받는 함수 이름: c_* = 클라이언트 → 서버, s_* = 서버 → 클라이언트.
extends Node

signal status_changed            # 연결·대기실이 바뀜 → 온라인 화면 다시 그리기
signal emote_received(pidx: int, e: String)

const PROTO := 1                 # 주고받는 약속 버전 (서버와 다르면 접속 거절)
const DEFAULT_PORT := 8910
const DEFAULT_URL := ""          # 배포 서버 주소가 정해지면 여기에 (예: wss://gapday.example.com)
const LOCAL_URL := "ws://127.0.0.1:8910"
const EMOTES := ["👍", "❤️", "😮", "😢", "😂", "🙏"]
var QUICK_WAIT := 20.0           # 빠른 대전: 첫 사람이 들어오고 이만큼 기다렸다가 빈자리는 봇으로
const MAX_ROOMS := 200
const BUF := 1 << 21

var role := ""                   # "" | client | server
var status := "offline"          # offline | connecting | online | error
var error_key := ""
var lobby := {}                  # 대기실: {code, private, host, players:[{name}], countdown, started}
var url := ""

# 서버 쪽
var rooms := {}                  # code → Room
var peer_room := {}              # peer → code
var peer_info := {}              # peer → {name, skins, ok}
var _rate := {}                  # peer → [창 시작 ms, 횟수]
const Room := preload("res://scripts/net/room.gd")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)
	multiplayer.peer_disconnected.connect(_on_peer_gone)

func is_client() -> bool:
	return role == "client" and status == "online"

## 서버 주소: 설정 > 웹 주소창 ?server= > 기본값 > 내 컴퓨터
func server_url() -> String:
	var u: String = Settings.get_v("server_url")
	if u == "" and OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('server') || ''", true)
		u = str(q) if q != null else ""
	if u == "":
		u = DEFAULT_URL
	if u == "":
		u = LOCAL_URL
	return u

func nickname() -> String:
	var n: String = Settings.get_v("nickname")
	if n.strip_edges() == "":
		n = "Player%d" % (randi() % 9000 + 1000)
		Settings.set_v("nickname", n)
	return n.strip_edges().left(14)

# ───────────────────────── 클라이언트 ─────────────────────────
func connect_client(p_url := "") -> void:
	if role == "client" and status in ["connecting", "online"]:
		return
	url = p_url if p_url != "" else server_url()
	var peer := WebSocketMultiplayerPeer.new()
	peer.outbound_buffer_size = BUF
	peer.inbound_buffer_size = BUF
	peer.max_queued_packets = 4096
	var err := peer.create_client(url)
	if err != OK:
		_set_status("error", "NET_ERR_CONNECT")
		return
	multiplayer.multiplayer_peer = peer
	role = "client"
	lobby = {}
	_set_status("connecting")

func disconnect_client() -> void:
	if role == "client":
		multiplayer.multiplayer_peer = null
	role = ""
	lobby = {}
	_set_status("offline")

func _on_connected() -> void:
	if role != "client":
		return
	c_hello.rpc_id(1, PROTO, nickname(), Cosmetics.loadout())

func _on_failed() -> void:
	if role == "client":
		multiplayer.multiplayer_peer = null
		_set_status("error", "NET_ERR_CONNECT")

func _on_server_gone() -> void:
	if role != "client":
		return
	multiplayer.multiplayer_peer = null
	lobby = {}
	_set_status("error", "NET_ERR_LOST")
	if Game.is_online() and Game.screen == "game":
		Game.net_leave()

func _set_status(s: String, err := "") -> void:
	status = s
	error_key = err
	status_changed.emit()

func quick_match() -> void:
	if is_client(): c_quick.rpc_id(1)

func create_room() -> void:
	if is_client(): c_create.rpc_id(1)

func join_room(code: String) -> void:
	if is_client(): c_join.rpc_id(1, code.strip_edges().to_upper())

func start_room() -> void:
	if is_client(): c_start.rpc_id(1)

func leave_room() -> void:
	if is_client(): c_leave.rpc_id(1)
	lobby = {}
	status_changed.emit()

func act(action: String, args: Array) -> void:
	if is_client(): c_act.rpc_id(1, action, args)

func send_ready() -> void:
	if is_client(): c_ready.rpc_id(1)

func combat_done() -> void:
	if is_client(): c_done.rpc_id(1)

func emote(e: String) -> void:
	if is_client() and e in EMOTES: c_emote.rpc_id(1, e)

# ── 서버 → 클라이언트 ──
@rpc("authority", "call_remote", "reliable")
func s_welcome(_info: Dictionary) -> void:
	_set_status("online")

@rpc("authority", "call_remote", "reliable")
func s_error(key: String) -> void:
	error_key = key
	if key == "NET_ERR_VERSION":
		status = "error"
	status_changed.emit()

@rpc("authority", "call_remote", "reliable")
func s_lobby(info: Dictionary) -> void:
	lobby = info
	error_key = ""
	status_changed.emit()

@rpc("authority", "call_remote", "reliable")
func s_start(seat: int) -> void:
	lobby["started"] = true
	Game.net_begin(seat)

@rpc("authority", "call_remote", "reliable")
func s_state(snap: Dictionary) -> void:
	Game.net_state(snap)

@rpc("authority", "call_remote", "reliable")
func s_me(p: Dictionary) -> void:
	Game.net_me(p)

@rpc("authority", "call_remote", "reliable")
func s_combat(m: Dictionary) -> void:
	Game.net_combat(m)

@rpc("authority", "call_remote", "reliable")
func s_emote(pidx: int, e: String) -> void:
	emote_received.emit(pidx, e)

# ───────────────────────── 서버 ─────────────────────────
func start_server(port := DEFAULT_PORT) -> int:
	var peer := WebSocketMultiplayerPeer.new()
	peer.outbound_buffer_size = BUF
	peer.inbound_buffer_size = BUF
	peer.max_queued_packets = 4096
	var err := peer.create_server(port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	role = "server"
	print("[server] listening on ", port)
	return OK

func _process(dt: float) -> void:
	if role != "server":
		return
	for code in rooms.keys():
		var r = rooms[code]
		r.tick(dt)
		if r.closed:
			rooms.erase(code)

func _on_peer_gone(id: int) -> void:
	if role != "server":
		return
	_leave(id)
	peer_info.erase(id)
	_rate.erase(id)

func _sender() -> int:
	return multiplayer.get_remote_sender_id()

## 한 사람이 1초에 보낼 수 있는 요청 수 제한 (실수·장난 방지)
func _allow(id: int) -> bool:
	var now := Time.get_ticks_msec()
	var w: Array = _rate.get(id, [now, 0])
	if now - int(w[0]) > 1000:
		w = [now, 0]
	w[1] = int(w[1]) + 1
	_rate[id] = w
	return int(w[1]) <= 40

func _ok(id: int) -> bool:
	return peer_info.has(id) and peer_info[id].get("ok", false) and _allow(id)

@rpc("any_peer", "call_remote", "reliable")
func c_hello(proto: int, name: String, skins: Dictionary) -> void:
	if role != "server":
		return
	var id := _sender()
	if proto != PROTO:
		s_error.rpc_id(id, "NET_ERR_VERSION")
		return
	var n := name.strip_edges().left(14)
	if n == "":
		n = "Player"
	peer_info[id] = {"name": n, "skins": skins, "ok": true}
	s_welcome.rpc_id(id, {"proto": PROTO, "rooms": rooms.size()})

@rpc("any_peer", "call_remote", "reliable")
func c_quick() -> void:
	var id := _sender()
	if role != "server" or not _ok(id):
		return
	_leave(id)
	for code in rooms:
		var r = rooms[code]
		if not r.private and r.state == "lobby" and r.members.size() < 8:
			r.add(id, peer_info[id])
			peer_room[id] = code
			return
	var r = _new_room(false, id)
	if r != null:
		r.add(id, peer_info[id])
		peer_room[id] = r.code

@rpc("any_peer", "call_remote", "reliable")
func c_create() -> void:
	var id := _sender()
	if role != "server" or not _ok(id):
		return
	_leave(id)
	var r = _new_room(true, id)
	if r != null:
		r.add(id, peer_info[id])
		peer_room[id] = r.code

@rpc("any_peer", "call_remote", "reliable")
func c_join(code: String) -> void:
	var id := _sender()
	if role != "server" or not _ok(id):
		return
	var r = rooms.get(code)
	if r == null or r.state != "lobby":
		s_error.rpc_id(id, "NET_ERR_NO_ROOM")
		return
	if r.members.size() >= 8:
		s_error.rpc_id(id, "NET_ERR_FULL")
		return
	_leave(id)
	r.add(id, peer_info[id])
	peer_room[id] = code

@rpc("any_peer", "call_remote", "reliable")
func c_start() -> void:
	var id := _sender()
	var r = _room_of(id)
	if r != null and r.private and r.host == id and r.state == "lobby" and _allow(id):
		r.start()

@rpc("any_peer", "call_remote", "reliable")
func c_leave() -> void:
	_leave(_sender())

@rpc("any_peer", "call_remote", "reliable")
func c_act(action: String, args: Array) -> void:
	var id := _sender()
	var r = _room_of(id)
	if r != null and _allow(id):
		r.act(id, action, args)

@rpc("any_peer", "call_remote", "reliable")
func c_ready() -> void:
	var id := _sender()
	var r = _room_of(id)
	if r != null and _allow(id):
		r.set_ready(id)

@rpc("any_peer", "call_remote", "reliable")
func c_done() -> void:
	var id := _sender()
	var r = _room_of(id)
	if r != null and _allow(id):
		r.done(id)

@rpc("any_peer", "call_remote", "reliable")
func c_emote(e: String) -> void:
	var id := _sender()
	var r = _room_of(id)
	if r != null and e in EMOTES and _allow(id):
		r.emote(id, e)

func _room_of(id: int):
	var code: String = peer_room.get(id, "")
	return rooms.get(code)

func _leave(id: int) -> void:
	var r = _room_of(id)
	if r != null:
		r.remove(id)
	peer_room.erase(id)

func _new_room(private: bool, host: int):
	if rooms.size() >= MAX_ROOMS:
		s_error.rpc_id(host, "NET_ERR_BUSY")
		return null
	var code := ""
	const A := "ABCDEFGHJKLMNPQRSTUVWXYZ"
	while code == "" or rooms.has(code):
		code = ""
		for i in 4:
			code += A[randi() % A.length()]
	var r = Room.new(self, code, private, host)
	rooms[code] = r
	return r
