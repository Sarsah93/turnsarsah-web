# 목업(시안) 촬영용 장면 프리셋: --shot=1..10 (tactics/src/dev/shots.ts 이식)
class_name Shots
extends RefCounted

static var _n := 0

static func U(def_id: String, star := 1, items: Array = []) -> Dictionary:
	_n += 1
	return {"uid": "s%d" % _n, "def": def_id, "star": star, "items": items}

static func P(u: Dictionary, c: int, r: int) -> Dictionary:
	return {"unit": u, "hex": Vector2i(c, r)}

static func bot_board(p: Dictionary, seed: int, size: int) -> Array:
	var rng := Rng.new(seed)
	var fav: Array = Defs.units.filter(func(u): return u.suit == p.favor_suit or u.sector == p.favor_sector)
	var out: Array = []
	var seen := {}
	var cols := [3, 2, 4, 1, 5, 0, 6]
	for i in size:
		var d: Dictionary = fav[rng.randi_below(fav.size())]
		var front: bool = d.role == "tank" or d.role == "fighter"
		var hx := Vector2i(cols[i % 7], 0 if front else 3 - (i % 2))
		if seen.has(hx):
			continue
		seen[hx] = true
		out.append(P(U(d.id, 2 if rng.next() < 0.45 else 1), hx.x, hx.y))
	return out

static func base_state(stage: int, round: int) -> void:
	Game.new_game(2026)
	var hps := [72, 88, 64, 51, 80, 33, 0, 45]
	for i in Game.players.size():
		var p: Dictionary = Game.players[i]
		p.hp = hps[i]
		p.level = 7
		if i > 0:
			p.board = bot_board(p, 100 + i, 7)
		if i == 6:
			p.alive = false
			p.place = 8
	var me := Game.me()
	me.level = 7
	me.gold = 38
	me.xp = 12
	me.streak = 3
	me.augments = ["dyschromatopsia"]
	me.items = ["dagger@2", "tear", "coin"]
	me.board = [
		P(U("saurus", 2, ["belt@3", "vest"]), 3, 0),
		P(U("orc_warrior", 2, ["dagger", "feather"]), 2, 0),
		P(U("crystal_golem", 1, ["vest"]), 4, 0),
		P(U("hobgoblin", 2), 1, 1),
		P(U("spider", 2), 5, 1),
		P(U("goblin_shaman", 1, ["staff"]), 2, 3),
		P(U("vulture", 2), 4, 3),
	]
	me.bench = [U("goblin"), U("slime"), U("skink", 2), U("lizardman"), null, U("mummy"), null, null, null]
	me.shop = ["hobgoblin", "sphinx", "wolf_rider", "lizardman", "needle_lizard"]
	Game.stage = stage
	Game.round = round
	Game.info = Defs.round_info(stage, round)
	Game.phase = "planning"
	Game.timer = 22.0
	Game.freeze = true
	Game.draft = []
	Game.changed.emit()

static func _skip_events(main: Node, keep: int) -> void:
	main.world.ev_idx = maxi(0, Game.combat.events.size() - keep)

static func apply(id: String, main: Node) -> void:
	if id.begins_with("b"): # b1/b3/b4/b5/b6: 지역별 보드 확인용 (스테이지 번호)
		base_state(int(id.substr(1)), 2)
		return
	match id:
		"1":
			Game.set_screen("title")
		"2":
			Game.set_screen("map")
		"3":
			base_state(3, 2)
		"4":
			base_state(3, 2)
			Game.select(Game.me().board[0].unit.uid)
			main.hud.pin_trait_tip("C")
		"5", "6":
			base_state(3, 3)
			Game.freeze = id == "5"
			Game.start_combat()
			if id == "6":
				for i in 70:
					Game.combat.step()
				_skip_events(main, 14)
				main.hud.hide_banner()
				Game.freeze = true
		"7":
			base_state(2, 1)
			Game.me().augments = []
			Game.phase = "augment"
			Game.augment_choices = ["oneness", "dyschromatopsia", "bottom_deal"]
			Game.changed.emit()
		"8":
			base_state(2, 7)
			var me := Game.me()
			me.level = 6
			me.board = me.board.slice(0, 6)
			Game.start_combat()
			for i in 46:
				Game.combat.step()
			_skip_events(main, 12)
			main.hud.hide_banner()
		"9":
			base_state(3, 4)
			var ids := ["goblin_lord", "sphinx", "hydra", "troll", "basilisk", "orc_chieftain", "kroxigor", "sand_dragon", "lizard_king"]
			var items := ["dagger", "staff", "vest", "cloak", "belt", "feather", "tear", "coin", "dagger"]
			Game.draft = []
			for i in ids.size():
				Game.draft.append({"def": ids[i], "item": items[i], "taken_by": 3 if i == 2 else (5 if i == 6 else null)})
			Game.phase = "draft"
			Game.changed.emit()
		"10":
			base_state(6, 3)
			var places := [1, 2, 4, 3, 5, 7, 8, 6]
			for i in Game.players.size():
				Game.players[i].place = places[i]
				Game.players[i].alive = i == 0
			Game.me().board = [
				P(U("goblin_lord", 3), 3, 0), P(U("lizard_king", 2), 2, 0), P(U("sand_dragon", 2), 4, 0), P(U("needle_lizard", 3), 1, 1),
				P(U("orc_assassin", 2), 5, 1), P(U("bat", 3), 0, 2), P(U("wild_bot", 2), 3, 3), P(U("basilisk", 2), 6, 2),
			]
			Game.set_screen("result")
		"12": # 설정 창
			Game.set_screen("title")
			await main.get_tree().process_frame
			main.options.open_settings()
		"13": # 일시정지 창
			base_state(3, 2)
			main.options.open_pause()
		"11": # 아이템 합치기: 이슬 방울 두 개 → 이슬 방울+ (UP 딱지), 행운 칩 들고 장착 대기
			base_state(3, 2)
			Game._gain_item(Game.me(), "tear")
			Game.me().board[3].unit.star = 4 # ★4 표시 확인용
			Game.changed.emit()
			main.hud.hide_banner()
			main.hud._toggle_item(Game.me().items.find("coin"))
