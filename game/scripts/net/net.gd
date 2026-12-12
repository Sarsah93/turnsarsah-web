# 온라인 대전 연결 (오토로드: Net). 같은 스크립트가 서버와 클라이언트 양쪽에서 돈다.
# - 클라이언트: 서버에 웹소켓으로 붙어 방에 들어가고, 받은 상태를 Game 에 넘긴다(Game.net_*).
# - 서버(scenes/server.tscn, --headless): 방들을 만들고 각 방의 판(ServerGame)을 돌린다.
# 주고받는 함수 이름: c_* = 클라이언트 → 서버, s_* = 서버 → 클라이언트.
extends Node

signal status_changed            # 연결·대기실이 바뀜 → 온라인 화면 다시 그리기
signal emote_received(pidx: int, e: String)

const PROTO := 3                 # 주고받는 약속 버전 (서버와 다르면 접속 거절)
const DEFAULT_PORT := 8910
const DEFAULT_URL := ""          # 배포 서버 주소가 정해지면 여기에 (예: wss://gapday.example.com)
const LOCAL_URL := "ws://127.0.0.1:8910"
# 이모트는 얼굴 그림이 아니라 그린 효과 아이콘(GameIcon 이름): 좋아요 · 하트 · 놀람(!) · 눈물 · 신남(음표) · 고마움(꽃)
const EMOTES := ["thumb", "heart", "exclaim", "tears", "note", "flower"]
var QUICK_WAIT := 20.0           # 빠른 대전: 첫 사람이 들어오고 이만큼 기다렸다가 빈자리는 봇으로
const MAX_ROOMS := 200
const BUF := 1 << 21             # 클라이언트 받는 쪽(판 전체 상태가 큼)
const SRV_IN_BUF := 1 << 16      # 서버 받는 쪽: 클라이언트가 보내는 건 아주 작다 → 큰 꾸러미로 메모리 채우기 방지
const MAX_PEERS := 400           # 서버 전체 동시 접속
const MAX_PER_ADDR := 6          # 한 주소에서 동시 접속 (터널·프록시 뒤라 주소가 하나로 보이면 적용 안 함)
const HELLO_TIMEOUT := 10.0      # 접속하고 이 안에 인사(버전·이름) 안 하면 끊음
const RATE_MAX := 40             # 1초에 요청 수
const STRIKES_MAX := 5           # 요청 폭주를 이만큼 되풀이하면 끊음
const JOIN_FAILS_MAX := 6        # 1분에 틀린 방 코드 → 넘으면 잠깐 막음(코드 맞히기 방지)
const NAME_MAX := 12
const NET_EXTRA_POLLS := 4
const REJOIN_SECS := 60.0        # 판 중에 끊기면 이 안에 같은 자리로 돌아올 수 있다(그동안은 봇이 대신 둔다)
const REJOIN_GAP_MS := 2000      # 다시 붙어 보는 간격

var role := ""                   # "" | client | server
var status := "offline"          # offline | connecting | online | error
var error_key := ""
var lobby := {}                  # 대기실: {code, private, host, players:[{name}], countdown, started}
var url := ""
var rejoin := {}                 # 클라이언트: 지금 판의 자리 열쇠 {code, token}
var _retry_until := 0            # 클라이언트: >0 = 끊겨서 다시 붙는 중(이 시각까지, ms)
var _retry_next := 0
var _retry_banner := -1

# 서버 쪽
var rooms := {}                  # code → Room
var peer_room := {}              # peer → code
var peer_info := {}              # peer → {name, skins, ok}
var _rate := {}                  # peer → [창 시작 ms, 횟수]
var _strikes := {}               # peer → 폭주 횟수
var _joined := {}                # peer → 접속 시각(ms) (인사 전)
var _join_fail := {}             # peer → [창 시작 ms, 틀린 횟수]
const Room := preload("res://scripts/net/room.gd")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.peer_connected.connect(_on_peer_new)
	_harden()

## 높은 수준 RPC 안전 설정: 서버가 클라이언트끼리 메시지를 대신 전해 주지 않게(남의 화면 조작 방지),
## 객체(코드가 들어 있을 수 있는 자료)는 풀지 않게.
func _harden() -> void:
	var sm := multiplayer as SceneMultiplayer
	if sm:
		sm.server_relay = false
		sm.allow_object_decoding = false

## 닉네임 다듬기: 글자·숫자·공백·_-. 와 한글·가나·한자 중 게임 글꼴로 그릴 수 있는 것만, 최대 12자.
## (제어 문자·서식 기호·보이지 않는 글자·[ ] 같은 꾸밈 코드를 막아 화면 깨짐·사칭을 줄임)
static func clean_name(s: String) -> String:
	s = s.left(NAME_MAX * 4) # 아주 긴 이름(최대 64KB)을 글자마다 이어 붙이면 서버가 멈춤 → 먼저 자른다
	var out := ""
	var font: Font = null
	for i in s.length():
		var c := s.unicode_at(i)
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 32 or c == 95 or c == 45 or c == 46
		if not ok and ((c >= 0xAC00 and c <= 0xD7A3) or (c >= 0x3041 and c <= 0x30FF) or (c >= 0x4E00 and c <= 0x9FFF)):
			if font == null:
				font = Style.font()
			ok = font.has_char(c)
		if ok:
			out += String.chr(c)
	out = out.strip_edges()
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.left(NAME_MAX).strip_edges()

## 서버 주소 검사: 남의 컴퓨터로는 암호화된 wss:// 만. ws:// 는 내 컴퓨터·집 안 네트워크(시험용)만 허용.
static func url_ok(u: String) -> bool:
	if u.begins_with("wss://"):
		return true
	if not u.begins_with("ws://"):
		return false
	var host := u.substr(5).split("/")[0].split(":")[0]
	return host in ["127.0.0.1", "localhost"] or host.begins_with("192.168.") or host.begins_with("10.") \
		or (host.begins_with("172.") and int(host.split(".")[1] if host.split(".").size() > 1 else "0") in range(16, 32))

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
	n = clean_name(n)
	if NameFilter.bad(n): # 이전 판에서 저장된 이름도 걸러 둔다
		n = "Player%d" % (randi() % 9000 + 1000)
		Settings.set_v("nickname", n)
	return n if n != "" else "Player"

# ───────────────────────── 클라이언트 ─────────────────────────
func connect_client(p_url := "") -> void:
	if role == "client" and status in ["connecting", "online"]:
		return
	url = p_url if p_url != "" else server_url()
	if not url_ok(url):
		_set_status("error", "NET_ERR_INSECURE")
		return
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
	rejoin = {}
	_retry_until = 0
	lobby = {}
	_restore_seasons()
	_set_status("offline")

func _on_connected() -> void:
	if role != "client":
		return
	c_hello.rpc_id(1, PROTO, nickname(), Cosmetics.loadout())

func _on_failed() -> void:
	if role == "client":
		multiplayer.multiplayer_peer = null
		_set_status("reconnecting" if _retry_until > 0 else "error", "NET_ERR_CONNECT")

func _on_server_gone() -> void:
	if role != "client":
		return
	multiplayer.multiplayer_peer = null
	lobby = {}
	# 판 중에 끊김(앱을 내렸다 올림, 와이파이 바뀜…): 화면은 그대로 두고 REJOIN_SECS 동안 같은 자리로 다시 붙어 본다
	if Game.is_online() and Game.screen == "game" and not rejoin.is_empty():
		if _retry_until == 0:
			_retry_until = Time.get_ticks_msec() + int(REJOIN_SECS * 1000.0)
			_retry_next = Time.get_ticks_msec() + 500
		_set_status("reconnecting", "NET_RECONNECTING")
		return
	_retry_until = 0
	_set_status("error", "NET_ERR_LOST")
	if Game.is_online() and Game.screen == "game":
		Game.net_leave()
	_restore_seasons()

func _set_status(s: String, err := "") -> void:
	status = s
	error_key = err
	status_changed.emit()

var variant := "classic"         # 빠른 대전 / 방 만들기에 쓸 그랜드 테이블 모드

func quick_match() -> void:
	if is_client(): c_quick.rpc_id(1, variant)

func create_room() -> void:
	if is_client(): c_create.rpc_id(1, variant)

static func _variant_ok(v: String) -> String:
	return v if v in Defs.ONLINE_VARIANTS else "classic"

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
func s_welcome(info: Dictionary) -> void:
	_adopt_seasons(info)
	_set_status("online")
	if _retry_until > 0 and not rejoin.is_empty():
		c_rejoin.rpc_id(1, String(rejoin.code), String(rejoin.token))

## 온라인 동안은 서버의 시즌 설정을 따른다 (서버가 보내는 유닛을 클라이언트도 알아야 한다). 나가면 원래대로
var _local_seasons = null # [season2, season3] 온라인에 들어오기 전 값

func _adopt_seasons(info: Dictionary) -> void:
	if not info.has("s2"):
		return
	if _local_seasons == null:
		_local_seasons = [Defs.season2, Defs.season3]
	Defs.set_season2(bool(info.s2))
	Defs.set_season3(bool(info.get("s3", false)))

func _restore_seasons() -> void:
	if _local_seasons == null:
		return
	Defs.set_season2(_local_seasons[0])
	Defs.set_season3(_local_seasons[1])
	_local_seasons = null

@rpc("authority", "call_remote", "reliable")
func s_error(key: String) -> void:
	if _retry_until > 0 and key == "NET_ERR_REJOIN": # 자리가 이미 사라짐(판이 끝났거나 시간 초과)
		_give_up_rejoin()
		return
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
func s_start(seat: int, token := "", code := "") -> void:
	lobby["started"] = true
	if token != "":
		rejoin = {"code": code, "token": token}
	if _retry_until > 0:
		_retry_until = 0
		Game.show_banner(tr("NET_REJOINED"), "", "#3fbf7f", "info", 1.6)
	Game.net_begin(seat)

## 클라이언트: 끊긴 판에 다시 붙기(2초마다), 시간이 다 되면 포기
func _client_tick() -> void:
	if _retry_until <= 0:
		return
	var now := Time.get_ticks_msec()
	if now >= _retry_until or not Game.is_online():
		_give_up_rejoin()
		return
	var left := ceili((_retry_until - now) / 1000.0)
	if left != _retry_banner:
		_retry_banner = left
		Game.show_banner(tr("NET_RECONNECTING") % left, tr("NET_RECONNECTING_SUB"), "#ffb21e", "info", 1.2)
	if status == "reconnecting" and now >= _retry_next:
		_retry_next = now + REJOIN_GAP_MS
		connect_client(url)

func _give_up_rejoin() -> void:
	_retry_until = 0
	rejoin = {}
	multiplayer.multiplayer_peer = null
	_set_status("error", "NET_ERR_LOST")
	if Game.is_online() and Game.screen == "game":
		Game.net_leave()
	_restore_seasons()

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
	peer.inbound_buffer_size = SRV_IN_BUF
	peer.max_queued_packets = 512
	peer.handshake_timeout = 5.0
	var err := peer.create_server(port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	_harden()
	role = "server"
	print("[server] listening on ", port)
	return OK

func _process(dt: float) -> void:
	if role == "client":
		_client_tick()
	if role != "server":
		return
	# 서버는 30프레임으로 돈다. 접속 받기·인사(핸드셰이크)는 한 번 돌 때 조금씩만 진행돼서, 한꺼번에 몰리면(서버 재시작 직후 등)
	# 초당 40명 넘게 들어올 때 일부가 시간 초과로 실패했다 → 통신만 한 프레임에 몇 번 더 돌린다(게임 진행은 그대로 30프레임)
	var mp := multiplayer.multiplayer_peer
	if mp:
		for i in NET_EXTRA_POLLS:
			mp.poll()
	# 인사 안 하고 자리만 차지하는 접속 끊기
	var now := Time.get_ticks_msec()
	for id in _joined.keys():
		if now - int(_joined[id]) > HELLO_TIMEOUT * 1000.0:
			_kick(id, "no hello")
	for code in rooms.keys():
		var r = rooms[code]
		r.tick(dt)
		if r.closed:
			rooms.erase(code)

func _on_peer_gone(id: int) -> void:
	if role != "server":
		return
	_leave(id)
	for code in rooms: # 안전망: 방 연결 기록이 어긋났어도 그 사람이 남아 있는 방에서 빼낸다(유령 자리 방지)
		var r = rooms[code]
		if r.has_peer(id):
			r.remove(id)
	peer_info.erase(id)
	_rate.erase(id)
	_strikes.erase(id)
	_joined.erase(id)
	_join_fail.erase(id)

func _on_peer_new(id: int) -> void:
	if role != "server":
		return
	var ws := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if multiplayer.get_peers().size() > MAX_PEERS:
		_kick(id, "server full")
		return
	if ws:
		var addr := ws.get_peer_address(id)
		if addr not in ["127.0.0.1", "::1", ""]: # 터널(cloudflared)·프록시 뒤면 모두 이 주소라 세지 않음
			var n := 0
			for other in multiplayer.get_peers():
				if ws.get_peer_address(other) == addr:
					n += 1
			if n > MAX_PER_ADDR:
				_kick(id, "too many from " + addr)
				return
	_joined[id] = Time.get_ticks_msec()

func _kick(id: int, why: String) -> void:
	print("[server] kick ", id, " (", why, ")")
	_joined.erase(id)
	var ws := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if ws and id in multiplayer.get_peers():
		ws.disconnect_peer(id)

func _sender() -> int:
	return multiplayer.get_remote_sender_id()

## 아직 열려 있는 연결인지 (여러 명이 한꺼번에 끊길 때, 닫히는 중인 소켓에 보내면 엔진이 오류를 찍는다)
func can_send(id: int) -> bool:
	var ws := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if ws == null:
		return true
	if not id in multiplayer.get_peers():
		return false
	var p := ws.get_peer(id)
	return p != null and p.get_ready_state() == WebSocketPeer.STATE_OPEN

## 한 사람이 1초에 보낼 수 있는 요청 수 제한 (실수·장난 방지)
func _allow(id: int) -> bool:
	var now := Time.get_ticks_msec()
	var w: Array = _rate.get(id, [now, 0])
	if now - int(w[0]) > 1000:
		w = [now, 0]
	w[1] = int(w[1]) + 1
	_rate[id] = w
	if int(w[1]) == RATE_MAX + 1: # 이 1초 창에서 처음 넘었을 때 한 번만 경고 누적
		_strikes[id] = int(_strikes.get(id, 0)) + 1
		if int(_strikes[id]) >= STRIKES_MAX:
			_kick.call_deferred(id, "flood")
	return int(w[1]) <= RATE_MAX

func _ok(id: int) -> bool:
	return peer_info.has(id) and peer_info[id].get("ok", false) and _allow(id)

@rpc("any_peer", "call_remote", "reliable")
func c_hello(proto: int, name: String, skins: Dictionary) -> void:
	if role != "server":
		return
	var id := _sender()
	if peer_info.has(id) or not _allow(id): # 인사는 한 번만
		return
	if proto != PROTO:
		s_error.rpc_id(id, "NET_ERR_VERSION")
		return
	var n := clean_name(name)
	if n == "" or NameFilter.bad(n):
		n = "Player%d" % (randi() % 9000 + 1000)
	# 꾸미기 목록: 크기 제한 + 문자열만 (실제 스킨인지는 판을 만들 때 다시 거른다)
	var sk := {}
	if skins.size() <= 64:
		for k in skins:
			if k is String and skins[k] is String and k.length() <= 32 and skins[k].length() <= 48:
				sk[k] = skins[k]
	_joined.erase(id)
	peer_info[id] = {"name": n, "skins": sk, "ok": true}
	print("[server] hello ", id, " name=", n, " skins=", sk.size())
	s_welcome.rpc_id(id, {"proto": PROTO, "rooms": rooms.size(), "s2": Defs.season2, "s3": Defs.season3})

@rpc("any_peer", "call_remote", "reliable")
func c_quick(v: String) -> void:
	var id := _sender()
	if role != "server" or not _ok(id):
		return
	v = _variant_ok(v)
	_leave(id)
	for code in rooms:
		var r = rooms[code]
		if not r.private and r.state == "lobby" and r.members.size() < 8 and r.variant == v:
			r.add(id, peer_info[id])
			peer_room[id] = code
			return
	var r = _new_room(false, id)
	if r != null:
		r.variant = v
		r.add(id, peer_info[id])
		peer_room[id] = r.code

@rpc("any_peer", "call_remote", "reliable")
func c_create(v: String) -> void:
	var id := _sender()
	if role != "server" or not _ok(id):
		return
	_leave(id)
	var r = _new_room(true, id)
	if r != null:
		r.variant = _variant_ok(v)
		r.add(id, peer_info[id])
		peer_room[id] = r.code

@rpc("any_peer", "call_remote", "reliable")
func c_join(code: String) -> void:
	var id := _sender()
	if role != "server" or not _ok(id):
		return
	var now := Time.get_ticks_msec()
	var jf: Array = _join_fail.get(id, [now, 0])
	if now - int(jf[0]) > 60000:
		jf = [now, 0]
	if int(jf[1]) >= JOIN_FAILS_MAX:
		s_error.rpc_id(id, "NET_ERR_SLOW")
		return
	code = code.left(8)
	var r = rooms.get(code)
	if r == null or r.state != "lobby":
		jf[1] = int(jf[1]) + 1
		_join_fail[id] = jf
		s_error.rpc_id(id, "NET_ERR_NO_ROOM")
		return
	if r.members.size() >= 8:
		s_error.rpc_id(id, "NET_ERR_FULL")
		return
	_leave(id)
	r.add(id, peer_info[id])
	peer_room[id] = code

## 끊겼던 사람이 같은 판의 자리로 돌아오기: 방 코드 + 그 자리 열쇠(판 시작 때 그 사람에게만 보낸 것)
@rpc("any_peer", "call_remote", "reliable")
func c_rejoin(code: String, token: String) -> void:
	var id := _sender()
	if role != "server" or not _ok(id):
		return
	var now := Time.get_ticks_msec()
	var jf: Array = _join_fail.get(id, [now, 0])
	if now - int(jf[0]) > 60000:
		jf = [now, 0]
	if int(jf[1]) >= JOIN_FAILS_MAX:
		s_error.rpc_id(id, "NET_ERR_SLOW")
		return
	code = code.left(8)
	var r = rooms.get(code)
	if r == null or token.length() != 32 or not r.rejoin(id, token, peer_info[id]):
		jf[1] = int(jf[1]) + 1
		_join_fail[id] = jf
		s_error.rpc_id(id, "NET_ERR_REJOIN")
		return
	_leave(id)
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
	if r != null and _allow(id) and action in ACTIONS and _args_ok(args):
		r.act(id, action, args)

const ACTIONS := ["buy", "reroll", "buy_xp", "lock", "sell", "move", "equip", "augment", "aug_reroll", "draft", "joker"]

## 행동 인자: 개수·크기·자료형 제한 (자세한 규칙 검사는 ServerGame.act)
static func _args_ok(args: Array) -> bool:
	if args.size() > 3:
		return false
	for a in args:
		match typeof(a):
			TYPE_INT, TYPE_BOOL, TYPE_VECTOR2I:
				pass
			TYPE_STRING:
				if (a as String).length() > 48:
					return false
			TYPE_DICTIONARY:
				if (a as Dictionary).size() > 4:
					return false
				for k in a:
					if not (k is String) or typeof(a[k]) not in [TYPE_INT, TYPE_STRING, TYPE_VECTOR2I]:
						return false
					if a[k] is String and (a[k] as String).length() > 16:
						return false
			_:
				return false
	return true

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
	var crypto := Crypto.new() # 예측할 수 없는 난수로 방 코드
	while code == "" or rooms.has(code):
		code = ""
		for b in crypto.generate_random_bytes(4):
			code += A[b % A.length()]
	var r = Room.new(self, code, private, host)
	rooms[code] = r
	return r
