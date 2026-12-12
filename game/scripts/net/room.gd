# 서버의 방 하나: 대기실 → 판 진행(ServerGame) → 끝. Net(서버)이 매 프레임 tick 한다.
extends RefCounted

const ServerGame := preload("res://scripts/net/server_game.gd")
const SEND_GAP := 0.1            # 상태 보내기 최소 간격(초)

var net: Node
var code := ""
var private := false
var variant := "classic"         # 그랜드 테이블 모드 (classic | long | crown)
var host := 0
var members: Array = []          # [{peer, name, skins}] 들어온 순서 = 자리 순서
var state := "lobby"             # lobby | game | done
var countdown := -1.0
var g = null                     # ServerGame
var seat := {}                   # peer → 자리
var closed := false
var _send_t := 0.0
var _lobby_t := 0.0
var _done_t := 0.0
var _combat_sent := false
var _life := 0.0
var tokens := {}                 # 자리 → 다시 들어오기 열쇠(판 시작 때 그 사람에게만 보냄)
var away := {}                   # 자리 → 끊긴 시각(_life). Net.REJOIN_SECS 안에 같은 열쇠로 오면 그 자리로 돌아온다

func _init(p_net: Node, p_code: String, p_private: bool, p_host: int) -> void:
	net = p_net
	code = p_code
	private = p_private
	host = p_host

func add(peer: int, info: Dictionary) -> void:
	if state != "lobby" or members.size() >= 8:
		return
	members.append({"peer": peer, "name": info.name, "skins": info.get("skins", {})})
	if not private and countdown < 0.0:
		countdown = Net.QUICK_WAIT
	_send_lobby()
	if members.size() >= 8:
		start()

func remove(peer: int) -> void:
	if state == "lobby":
		members = members.filter(func(m): return m.peer != peer)
		if members.is_empty():
			closed = true
			return
		if host == peer:
			host = members[0].peer
		_send_lobby()
	elif state == "game":
		if seat.has(peer):
			g.drop(seat[peer]) # 돌아올 때까지 봇이 대신 둔다
			away[seat[peer]] = _life
			seat.erase(peer)
		members = members.filter(func(m): return m.peer != peer)
		if seat.is_empty() and away.is_empty():
			_close()
	else: # 끝난 방(결과 보는 중): 나간 사람은 명단에서만 뺀다
		members = members.filter(func(m): return m.peer != peer)
		seat.erase(peer)

func has_peer(peer: int) -> bool:
	return members.any(func(m): return m.peer == peer)

func start() -> void:
	if state != "lobby" or members.is_empty():
		return
	state = "game"
	g = ServerGame.new()
	var humans: Array = []
	var crypto := Crypto.new()
	for i in members.size():
		seat[members[i].peer] = i
		tokens[i] = crypto.generate_random_bytes(16).hex_encode()
		humans.append({"name": members[i].name, "skins": members[i].skins})
	g.setup(humans, randi(), variant)
	print("[room %s] start %s with %d humans" % [code, variant, humans.size()])
	for m in members:
		net.s_start.rpc_id(m.peer, seat[m.peer], tokens[seat[m.peer]], code)
	_flush(true)

## 끊겼던 자리로 돌아오기. 열쇠가 맞고 시간 안이면 그 자리를 다시 사람이 맡는다.
func rejoin(peer: int, token: String, info: Dictionary) -> bool:
	if state != "game":
		return false
	for si in away.keys():
		if tokens.get(si, "") == token and _life - float(away[si]) <= Net.REJOIN_SECS:
			away.erase(si)
			seat[peer] = si
			members.append({"peer": peer, "name": info.name, "skins": info.get("skins", {})})
			g.undrop(si)
			print("[room %s] seat %d rejoined" % [code, si])
			net.s_start.rpc_id(peer, si, token, code)
			_flush(true)
			return true
	return false

func act(peer: int, action: String, args: Array) -> void:
	if state == "game" and seat.has(peer):
		g.act(seat[peer], action, args)

func set_ready(peer: int) -> void:
	if state == "game" and seat.has(peer):
		g.set_ready(seat[peer])

func done(peer: int) -> void:
	if state == "game" and seat.has(peer):
		g.set_done(seat[peer])

var _emote_ms := {}              # peer → 마지막 이모트 시각 (도배 방지)
func emote(peer: int, e: String) -> void:
	if state != "game" or not seat.has(peer):
		return
	var now := Time.get_ticks_msec()
	if now - int(_emote_ms.get(peer, -100000)) < 1500:
		return
	_emote_ms[peer] = now
	for m in members:
		net.s_emote.rpc_id(m.peer, seat[peer], e)

func tick(dt: float) -> void:
	_life += dt
	match state:
		"lobby":
			if not private and countdown >= 0.0:
				var before := ceili(countdown)
				countdown -= dt
				if countdown <= 0.0:
					start()
					return
				if ceili(countdown) != before:
					_send_lobby()
			elif private and _life > 1800.0: # 30분 동안 시작 안 한 방은 닫음
				_close()
		"game":
			for si in away.keys(): # 돌아오지 않은 자리는 이제 봇 자리
				if _life - float(away[si]) > Net.REJOIN_SECS:
					away.erase(si)
			if seat.is_empty() and away.is_empty():
				_close()
				return
			var phase0: String = g.phase
			g.tick(dt)
			_send_t -= dt
			if g.phase != phase0 or _send_t <= 0.0:
				_flush(g.phase != phase0)
			if g.over:
				_flush(true)
				state = "done"
				print("[room %s] over" % code)
		"done":
			_done_t += dt
			if _done_t > 30.0:
				_close()

## 바뀐 것만 보낸다: 전투 시작이면 각자 자기 전투 먼저, 그다음 방 전체 상태
func _flush(force: bool) -> void:
	if g.phase == "combat" and not _combat_sent:
		_combat_sent = true
		for m in members:
			var pi: int = seat.get(m.peer, -1)
			if pi < 0:
				continue
			var fm: Dictionary = g.fight_msg(pi)
			if not fm.is_empty():
				net.s_combat.rpc_id(m.peer, fm)
	elif g.phase != "combat":
		_combat_sent = false
	if g.dirty_all or force:
		g.dirty_all = false
		g.dirty_me = {}
		for m in members:
			if seat.has(m.peer):
				net.s_state.rpc_id(m.peer, g.snapshot(seat[m.peer]))
	elif not g.dirty_me.is_empty():
		for m in members:
			var pi: int = seat.get(m.peer, -1)
			if pi >= 0 and g.dirty_me.has(pi):
				net.s_me.rpc_id(m.peer, g.players[pi])
		g.dirty_me = {}
	_send_t = SEND_GAP

func _send_lobby() -> void:
	var ps: Array = []
	for m in members:
		ps.append({"name": m.name, "host": m.peer == host})
	for m in members:
		if not net.can_send(m.peer):
			continue
		net.s_lobby.rpc_id(m.peer, {"code": code, "private": private, "host": m.peer == host, "players": ps, "variant": variant,
			"countdown": countdown if not private else -1.0})

func _close() -> void:
	closed = true
	state = "done"
	if g != null:
		g.free()
		g = null
	for m in members: # 그 사이 다른 방으로 옮긴 사람의 연결은 지우지 않는다
		if net.peer_room.get(m.peer, "") == code:
			net.peer_room.erase(m.peer)
