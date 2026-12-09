# 개발용: 온라인 대전 시험 클라이언트(헤드리스). 서버에 붙어 빠른 대전에 들어가 알아서 둔다.
# godot --headless --path game res://scenes/net_bot.tscn -- --url=ws://127.0.0.1:8910 --name=Bot1 [--room=CODE] [--create]
extends Node

var _t := 0.0
var _phase_seen := ""
var _rounds := 0
var _asked := false

func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.substr(k.length() + 3)
		if a == "--" + k:
			return "1"
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % k, true)
		if q != null and str(q) != "":
			return str(q)
	return d

func _ready() -> void:
	if _arg("attack") != "": # 서버 방어 시험
		add_child(load("res://scripts/dev/net_attack.gd").new())
		set_process(false)
		return
	Settings.values["nickname"] = _arg("name", "NetBot")
	Net.status_changed.connect(_on_status)
	Net.connect_client(_arg("url", Net.server_url()))

func _on_status() -> void:
	if Net.status == "error":
		print("[bot] error ", Net.error_key)
		get_tree().quit(2)
	if Net.status == "online" and not _asked:
		_asked = true
		if _arg("create") != "":
			Net.create_room()
		elif _arg("room") != "":
			Net.join_room(_arg("room"))
		else:
			Net.quick_match()
	if not Net.lobby.is_empty() and not Net.lobby.get("started", false):
		print("[bot] lobby ", Net.lobby.code, " players=", Net.lobby.players.size(), " countdown=", snappedf(float(Net.lobby.countdown), 0.1))
		if _arg("create") != "" and Net.lobby.players.size() >= int(_arg("wait", "1")):
			Net.start_room()

func _process(dt: float) -> void:
	Game.speed = 6.0
	if not Game.is_online():
		return
	if Game.screen == "result":
		print("[bot] RESULT place=", Game.me().place, " rounds=", _rounds, " hp=", Game.me().hp)
		if not OS.has_feature("web"):
			get_tree().quit(0)
		set_process(false)
		return
	_t += dt
	if _t < 0.4:
		return
	_t = 0.0
	var p := Game.me()
	var key := "%s %d-%d" % [Game.phase, Game.stage, Game.round]
	if key != _phase_seen:
		_phase_seen = key
		if Game.phase == "planning":
			_rounds += 1
		print("[bot] ", key, " hp=", p.hp, " gold=", p.gold, " lv=", p.level, " board=", p.board.size(), " team=", Game.my_team)
	match Game.phase:
		"planning":
			if p.get("ready", false):
				return
			for i in p.shop.size():
				if p.shop[i] != null and p.gold >= Defs.unit(p.shop[i]).cost and p.bench.has(null):
					Game.buy(i)
					return # 서버 결과를 받고 다음 것
			if p.gold >= 8 and p.level < 8:
				Game.buy_xp()
				return
			# 벤치 → 보드 (서버도 자동 배치하지만 직접 옮겨 본다)
			if p.board.size() < p.level:
				for u in p.bench:
					if u != null:
						var hx = Game._free_hex(p, Game._is_front(u.def))
						if hx != null:
							Game.move(u.uid, {"kind": "board", "hex": hx})
							return
			Game.start_combat()
		"augment":
			if not Game.augment_wait and not Game.augment_choices.is_empty():
				Game.choose_augment(Game.augment_choices[0])
		"draft":
			for i in Game.draft.size():
				if Game.draft[i].taken_by == null:
					Game.pick_draft(i)
					break
