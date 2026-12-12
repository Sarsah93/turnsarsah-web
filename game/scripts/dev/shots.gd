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
	Game.info = Game.round_at(stage, round)
	Game.phase = "planning"
	Game.timer = 22.0
	Game.freeze = true
	Game.draft = []
	Game.changed.emit()

## 결과 화면 그래프용 가짜 판 기록 (등수: 1등으로 역전하는 흐름)
static func fake_history() -> void:
	var labels := ["1-2", "1-3", "1-4", "2-1", "2-2", "2-3", "2-4", "3-1", "3-2", "3-3", "3-4", "4-1", "4-2", "4-3", "5-1", "5-2", "5-3", "6-1", "6-2", "6-3"]
	var rng := Rng.new(7)
	var hp := [100, 100, 100, 100, 100, 100, 100, 100]
	var out_at := {6: 9, 5: 13, 7: 15, 4: 16, 3: 17, 2: 18, 1: 19}
	Game.history = []
	for j in labels.size():
		for i in 8:
			if hp[i] <= 0:
				continue
			var loss := rng.randi_below(9) if j > 2 else rng.randi_below(3)
			if i == 0:
				loss = rng.randi_below(12) if j < 9 else rng.randi_below(3)
			hp[i] = maxi(1, hp[i] - loss)
			if out_at.get(i, 99) == j:
				hp[i] = 0
		var alive: Array = []
		for i in 8:
			if hp[i] > 0:
				alive.append(i)
		alive.sort_custom(func(a, b): return hp[a] > hp[b])
		var place: Array = []
		for i in 8:
			place.append(alive.find(i) + 1 if hp[i] > 0 else Game.players[i].place)
		Game.history.append({"label": labels[j], "place": place, "hp": hp.duplicate()})
	Game.unit_dmg = {"goblin_lord": 18400.0, "lizard_king": 15200.0, "sand_dragon": 12950.0, "needle_lizard": 8300.0, "orc_assassin": 7100.0, "bat": 3900.0, "wild_bot": 2600.0, "basilisk": 2100.0}
	Game.unit_taken = {"goblin_lord": 9800.0, "lizard_king": 14100.0, "sand_dragon": 6200.0, "needle_lizard": 3900.0, "orc_assassin": 4400.0, "bat": 2200.0, "wild_bot": 3100.0, "basilisk": 5600.0}

## 도감 촬영용 가짜 기록 (메모리에만, 저장 안 함)
static func fake_records() -> void:
	Records._ensure()
	Records.save_enabled = false
	for d in Defs.all_units.slice(0, 27):
		Records.see("unit", d.id)
	for k in ["S", "H", "C", "meadow", "swamp", "cave"]:
		Records.see("trait", k)
	for k in ["HIGH_CARD", "ONE_PAIR", "TWO_PAIR", "THREE_KIND", "STRAIGHT", "FLUSH", "FULL_HOUSE"]:
		Records.see("hand", k)
	for k in ["dagger", "vest", "belt", "tear", "coin"]:
		Records.see("item", k)
	for k in ["prepper", "oneness", "overload", "gear"]:
		Records.see("augment", k)
	Records.see("boss", "goblin_lord")
	Records.see("boss", "sphinx")
	Records.stats.merge({"games": 23, "wins": 4, "top4": 13, "place_sum": 82, "best_place": 1, "best_hand": 6, "max_star": 3,
		"damage": 412800, "max_gold": 61, "max_streak": 4, "joker_games": 3,
		"unit_use": {"saurus": 14, "goblin_lord": 9, "sphinx": 8, "wild_bot": 6, "bat": 5, "slime": 3},
		"bosses_beaten": {"meadow": true, "desert": true},
		"games_easy": 3, "wins_easy": 2, "top4_easy": 3, "best_place_easy": 1, "games_normal": 15, "wins_normal": 2, "top4_normal": 8, "best_place_normal": 1,
		"games_hard": 5, "top4_hard": 2, "best_place_hard": 3, "endless_best_normal": 1104, "endless_best_hard": 803}, true)
	Records.check_achievements()
	Records.fresh = []

static func _skip_events(main: Node, keep: int) -> void:
	main.world.ev_idx = maxi(0, Game.combat.events.size() - keep)

static func apply(id: String, main: Node) -> void:
	if id.begins_with("pz_") or id.begins_with("pzt_"): # pz_c6s1: 원정 스테이지 시작 직후 / pzt_: 시작 대화를 넘긴 뒤
		Story._ensure()
		Story.save_enabled = false
		var talk := id.begins_with("pzt_")
		for sc in Story.TALK:
			Story.talks[sc] = not talk
		Game.set_screen("story")
		await main.get_tree().process_frame
		Game.start_story(id.substr(4 if talk else 3))
		if talk:
			for i in 60:
				await main.get_tree().create_timer(0.05).timeout
				if not Game.talking:
					break
				main.talk._advance()
				main.talk._advance()
		return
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
		"49", "50": # 드래그 중: 대기석 유닛을 보드 칸(49) / 대기석 칸(50) 위로 끌고 있는 모습
			base_state(3, 2)
			await main.get_tree().create_timer(0.3).timeout
			var w: World = main.world
			var me := Game.me()
			var uid := ""
			for b in me.bench:
				if b != null:
					uid = b.uid
					break
			var s := {"kind": "board", "hex": Vector2i(3, 2)} if id == "49" else {"kind": "bench", "i": 6}
			w.drag_uid = uid
			w.pressing = true
			w.drag_pos = World.slot_world(s) + Vector3(0.15, 0, 0.25)
			w.hover_slot = s
			w.hl.visible = true
			var sw := World.slot_world(s)
			w.hl.position = Vector3(sw.x, 0.15 if s.kind == "board" else 0.33, sw.z)
			w.hl.scale = Vector3.ONE if s.kind == "board" else Vector3(0.62, 1, 0.62)
		"4":
			base_state(3, 2)
			Game.select(Game.me().board[0].unit.uid)
			main.hud.pin_trait_tip("C")
		"56": # 조커 대체 고르는 중: 정보창 접힘 + 골드 위 [안내 · 빨간 취소] (+ --tutorial=1 이면 첫 안내 말풍선)
			base_state(3, 2)
			main.tutorial.active = false # 새 판 1-1 로 시작하며 켜진 본 튜토리얼은 끄고 상황별 팁만
			var jk := U(Defs.WILD_ID, 1)
			Game.me().bench[4] = jk
			Game.changed.emit()
			Game.select(jk.uid)
			Game.start_joker_pick(jk.uid)
		"57": # 세력 시너지: 탭 고정(색 기둥 + 설명 유지) + 창 스크롤 흐림
			base_state(3, 2)
			await main.get_tree().create_timer(0.3).timeout
			var secs := Synergy.compute_traits(Game.me().board).filter(func(t): return not (t.id in Defs.SUITS))
			main.hud._set_trait_pin(secs[0].id if not secs.is_empty() else "C")
		"58": # 세력 창 입력 점검(작은 화면): 끌어 넘기기 → 탭 고정 → 바깥 탭 해제. 결과를 출력
			base_state(3, 2)
			await main.get_tree().create_timer(0.5).timeout
			var hud = main.hud
			var vp: Viewport = main.get_viewport()
			var clip: Control = hud._tr_clip
			if clip == null:
				print("[t58] no clip")
				return
			var r := clip.get_global_rect()
			var p0 := r.position + Vector2(r.size.x * 0.4, r.size.y * 0.5)
			var mk := func(pos: Vector2, pressed: bool) -> InputEventMouseButton:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = pressed
				e.position = pos
				e.global_position = pos
				return e
			var mv := func(pos: Vector2, rel: Vector2) -> InputEventMouseMotion:
				var e := InputEventMouseMotion.new()
				e.button_mask = MOUSE_BUTTON_MASK_LEFT
				e.position = pos
				e.global_position = pos
				e.relative = rel
				return e
			print("[t58] rows=%d win_h=%.0f list_h=%.0f scroll=%.0f" % [hud._tr_list.get_child_count(), clip.custom_minimum_size.y, hud._tr_list.size.y, hud._tr_scroll])
			vp.push_input(mk.call(p0, true), true)
			for i in 6:
				vp.push_input(mv.call(p0 - Vector2(0, 5 * (i + 1)), Vector2(0, -5)), true)
				await main.get_tree().process_frame
			vp.push_input(mk.call(p0 - Vector2(0, 30), false), true)
			await main.get_tree().process_frame
			print("[t58] after drag: scroll=%.0f pin='%s'" % [hud._tr_scroll, hud._tr_pin])
			var p1 := clip.get_global_rect().position + Vector2(r.size.x * 0.4, 8)
			vp.push_input(mk.call(p1, true), true)
			await main.get_tree().process_frame
			vp.push_input(mk.call(p1, false), true)
			await main.get_tree().create_timer(0.2).timeout
			print("[t58] after tap: pin='%s' focus='%s' tip=%s" % [hud._tr_pin, main.world.trait_focus, hud.tooltip.visible])
			var p2 := Vector2(hud.size.x * 0.6, hud.size.y * 0.35)
			vp.push_input(mk.call(p2, true), true)
			vp.push_input(mk.call(p2, false), true)
			await main.get_tree().create_timer(0.2).timeout
			print("[t58] after outside tap: pin='%s' focus='%s'" % [hud._tr_pin, main.world.trait_focus])
		"59": # 족보 패널 탭 고정: 족보 참여 유닛에 색 기둥 + 전체 설명
			base_state(3, 2)
			await main.get_tree().create_timer(0.3).timeout
			main.hud._set_trait_pin(main.hud.HAND_FOCUS)
		"60": # 잠금 버튼 툴팁(마우스를 올려 둔 상태)
			base_state(3, 2)
			await main.get_tree().create_timer(0.5).timeout
			var lk: Button = null
			for c in main.hud.shop_right.find_children("*", "Button", true, false):
				if c.tooltip_text != "" and c.tooltip_text == main.hud.tr("LBL_LOCK_TIP").replace(". ", ".\n").replace("。", "。\n").strip_edges():
					lk = c
			if lk != null:
				var pos := lk.get_global_rect().get_center()
				var mm := InputEventMouseMotion.new()
				mm.position = pos
				mm.global_position = pos
				main.get_viewport().push_input(mm, true)
		"55": # 순위표 창: 내가 중간 순위(5위)일 때 위아래 반 줄이 흐리게
			base_state(3, 2)
			Game.me().hp = 50
			Game.changed.emit()
		"53", "54": # 시너지 호버: 문양(53 = ♣) / 세력(54) 영향 유닛에 색 기둥 + 패턴 교란 족보 표시
			base_state(3, 2)
			Game.me().augments = ["pattern_jam"]
			Game.changed.emit()
			await main.get_tree().create_timer(0.3).timeout
			var tid := "C"
			if id == "54":
				var tr_ := Synergy.compute_traits(Game.me().board).filter(func(t): return not (t.id in Defs.SUITS))
				tid = tr_[0].id if not tr_.is_empty() else "meadow"
			main.hud.pin_trait_tip(tid)
			main.world.focus_trait(tid)
			main.hud.set_process(false) # 촬영 중엔 마우스가 패널 밖이라 기둥이 꺼지지 않게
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
			Game.augment_choices = ["chip_invest", "gear", "phase_shift"] # 실버·골드·프리즘 한 장씩 (등급 겉모습 비교)
			Game.aug_rerolls = 1
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--auglook="):
					AugTier.LOOK = a.trim_prefix("--auglook=")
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
		"40", "41": # 상점: 보유 ★ 딱지·역할 / 조커 합성 대체 고르기 (41 = 셔플 중 닫힌 상점)
			base_state(3, 2)
			var me := Game.me()
			var b0: Dictionary = me.board[0].unit
			me.shop = [b0.def, "troll", "goblin_archer", "spider", "sand_snake"]
			Game._add_unit(me, Defs.WILD_ID)
			var jk = me.bench.filter(func(u): return u != null and u.def == Defs.WILD_ID)[0]
			if id == "41":
				await apply("9", main)
				return
			Game.select(jk.uid)
			Game.start_joker_pick(jk.uid)
			Game.changed.emit()
		"42", "43", "44", "45": # 띠 배너: 셔플 게이트 / 승리 / 패배 / 무승부
			base_state(3, 2)
			match id:
				"42": Game.show_banner(TranslationServer.translate("ROUND_DRAFT"), TranslationServer.translate("ROUND_DRAFT_SUB"), "#ffb21e", "gate", 30.0)
				"43": Game.show_banner(TranslationServer.translate("MSG_WIN"), "", "#3fbf7f", "win", 30.0)
				"44": Game.show_banner(TranslationServer.translate("MSG_LOSE"), TranslationServer.translate("MSG_TIEBREAK"), "#6f7fa0", "lose", 30.0)
				"45": Game.show_banner(TranslationServer.translate("MSG_DRAW"), "", "#9a86c8", "draw", 30.0)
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
			fake_history()
			Records.fresh = ["champion", "star3", "hand_royal", "rich"]
			Game.set_screen("result")
		"14": # 결과 → 그래프 자세히
			await apply("10", main)
			main.screens._graph_open = true
			main.screens.show_screen("result")
		"15", "16", "17", "18", "19": # 도감: 유닛 / 기록·업적 / 특성·족보 / 아이템 / 보스 (가짜 기록)
			fake_records()
			Game.set_screen("title")
			await main.get_tree().process_frame
			main.codex._sel = "sphinx"
			main.codex.open({"15": "unit", "16": "stats", "17": "trait", "18": "item", "19": "boss"}[id])
		"63", "64", "65", "78", "79", "80", "81": # 도감 이야기 탭: 80 세계의 기초 + 낱말 풍선(맥동) / 63 초원(일부 ★3 해금) / 64 동굴(땅의 비밀 해금) / 65 세계의 기초 / 78 카드 한 벌 / 79 카드 한 벌에서 초원 군주를 눌렀을 때
			fake_records()
			Records.see("star3", "goblin")
			Records.see("star3", "slime")
			if id == "64":
				for k in ["slime", "bat", "spider", "wraith", "cave_bear", "crystal_golem"]:
					Records.see("unit", k)
				Story.stars_of("c4s4") # 저장 파일을 먼저 읽힌 뒤 덮어쓴다
				Story.stars["c4s4"] = 2
			Game.set_screen("title")
			await main.get_tree().process_frame
			main.codex._land = {"63": "meadow", "64": "cave", "65": "world", "78": "deck", "79": "meadow", "80": "world", "81": "world"}[id]
			if id == "79":
				main.codex._focus = "goblin_lord"
			main.codex.open("tale")
			if id == "80":
				await main.get_tree().process_frame
				Input.warp_mouse(Vector2(520, 300))
				await main.get_tree().process_frame
				main.codex._gloss_pop(4)
			if id == "81": # 끌어 넘기기 확인: '더 읽기' 버튼 위에서 눌러 위로 끌고 뗀다 → 스크롤만 되고 버튼은 안 눌려야 한다
				for i in 4:
					await main.get_tree().process_frame
				var sc: ScrollContainer = main.codex.find_children("*", "ScrollContainer", true, false)[1]
				var btn: Button = null
				for b in main.codex.find_children("*", "Button", true, false):
					if b.flat and b.is_visible_in_tree():
						btn = b
						break
				var at: Vector2 = btn.get_global_rect().get_center()
				var before := btn.text
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				ev.position = at
				ev.global_position = at
				main.get_viewport().push_input(ev)
				for k in 12:
					await main.get_tree().process_frame
					var mm := InputEventMouseMotion.new()
					at += Vector2(0, -20)
					mm.position = at
					mm.global_position = at
					mm.relative = Vector2(0, -20)
					mm.button_mask = MOUSE_BUTTON_MASK_LEFT
					main.get_viewport().push_input(mm)
				var up := InputEventMouseButton.new()
				up.button_index = MOUSE_BUTTON_LEFT
				up.pressed = false
				up.position = at
				up.global_position = at
				main.get_viewport().push_input(up)
				await main.get_tree().process_frame
				print("DRAGCHECK scroll=", sc.scroll_vertical, " button_same=", btn.text == before, " was_drag=", DragScroll.was_drag())
		"66", "69": # 시즌 2: 도감 이야기 '전설' 페이지(이레 ★3 해금) / 도감 유닛 탭에서 이레 보기
			Defs.set_season2(true)
			fake_records()
			for k in Defs.LEGEND_IDS + [Defs.IRRY_ID, Defs.WILD_ID]:
				Records.see("unit", k)
			Records.see("star3", "irry")
			Records.see("star3", "hana")
			Game.set_screen("title")
			await main.get_tree().process_frame
			if id == "66":
				main.codex._land = "legend"
				main.codex.open("tale")
			else:
				main.codex._sel = "irry"
				main.codex.open("unit")
		"73", "74": # 시즌 3: 도감 이야기 '용암 지대'(살라 ★3 해금) / 도감 유닛 탭에서 도가니 보기
			Defs.set_season3(true)
			fake_records()
			for d in Defs.units.filter(func(u): return u.sector == "lava"):
				Records.see("unit", d.id)
			Records.see("star3", "forge_master")
			Game.set_screen("title")
			await main.get_tree().process_frame
			if id == "73":
				main.codex._land = "lava"
				main.codex.open("tale")
			else:
				main.codex._sel = "crucible"
				main.codex.open("unit")
		"67", "68", "70": # 시즌 2 전투: 이레 + 전설 넷 (67 시작 직후 '어디서 봤더라?' / 68 스킬이 오가는 중 / 70 처음부터 실시간 — 녹화용)
			Defs.set_season2(true)
			base_state(4, 2)
			var me := Game.me()
			me.board = [P(U("moa", 2), 2, 0), P(U("hana", 2), 4, 0), P(U("shushu", 2), 3, 1), P(U("mirage", 2), 2, 3), P(U("irry", 2), 4, 3), P(U("troll"), 1, 0), P(U("sphinx"), 5, 3)]
			if id == "70": # 녹화용: 상대 하나만 남기고 단단한 팀을 세워 스킬이 여러 번 오가게
				for q in Game.players:
					if not q.human:
						q.alive = q.idx == 1
				Game.players[1].board = [P(U("troll", 2), 2, 0), P(U("kroxigor", 2), 3, 0), P(U("orc_warrior", 2), 4, 0), P(U("basilisk", 2), 5, 0),
					P(U("hydra"), 2, 3), P(U("sand_golem", 2), 3, 3), P(U("needle_lizard", 2), 4, 3)]
				Game.players[1].bench = []
				Game.players[1].gold = 0
			Game.start_combat()
			var n := 8 if id == "67" else (0 if id == "70" else 150)
			if id == "70":
				Game.freeze = false
			for i in n:
				Game.combat.step()
			if id == "68":
				_skip_events(main, 16)
			main.hud.hide_banner()
		"20": # 타이틀: 슈틀링 누르기 반응 (점프 + 말풍선 기호)
			Game.set_screen("title")
			for i in 3:
				await main.get_tree().process_frame
			var w: World = main.world
			for k in [2, 5]:
				var v: UnitView = w.preview[k]
				w._title_tap(w.cam.unproject_position(v.global_position + Vector3(0, v.top_y() * 0.5, 0)))
			w._title_tap(w.cam.unproject_position(w.avatar.global_position + Vector3(0, 0.7, 0)))
		"21", "22", "23", "24", "25", "26", "27", "t0": # 원정: 지도 / 퍼즐 준비 / 대화 / 결과 / 짧은 런 / 보스 / 실패 결과
			Story._ensure()
			Story.save_enabled = false
			for sid in ["c1s1", "c1s2", "c1s3", "c1s4", "c2s1"]:
				Story.stars[sid] = 3 if sid != "c1s3" else 2
				Story.unlock(Story.stage(sid).get("unlock", []))
			for sc in Story.TALK:
				Story.talks[sc] = true
			match id:
				"t0": # 원정 지도: 훈련장(0장) 미니 런 + 보상 펫
					main.screens._story_ch = 0
					main.screens._story_sel = "c0s3"
					Story.stars["c0s1"] = 3
					Story.stars["c0s2"] = 2
					Game.set_screen("story")
				"21":
					Story.run = {"id": "c2s2", "round": 2}
					main.screens._story_ch = 2
					main.screens._story_sel = "c2s2"
					Game.set_screen("story")
				"22":
					Game.start_story("c2s1")
					var p := Game.me()
					for i in 4:
						var u = p.bench[i]
						p.bench[i] = null
						p.board.append({"unit": u, "hex": Game._free_hex(p, Game._is_front(u.def))})
					Game.changed.emit()
				"23":
					Story.talks.erase("c1s4_pre")
					Game.start_story("c1s4")
					await main.get_tree().process_frame
					main.talk._advance()
					main.talk._advance()
					main.talk._advance()
				"24", "27":
					Game.start_story("c2s2")
					var p := Game.me()
					for i in 5:
						var u = p.bench[i]
						p.bench[i] = null
						p.board.append({"unit": u, "hex": Game._free_hex(p, Game._is_front(u.def))})
					Game.story.met = [true, id == "24"]
					Game.story.snap = {}
					if id == "24":
						Game.story.spec = Game.story.spec.duplicate()
						Game.story.spec["unlock"] = ["sand_golem"]
						Story.unlocked.erase("sand_golem")
					Game._story_finish(id == "24")
				"25":
					Game.start_story("c2s3")
					var p := Game.me()
					p.gold = 14
					p.level = 4
					Game.story.round = 2
					Game.story.lives = 2
					Game.story.losses = 1
					Game._story_round_begin()
					for i in 2:
						var u = p.bench[i]
						p.bench[i] = null
						p.board.append({"unit": u, "hex": Game._free_hex(p, Game._is_front(u.def))})
					Game.changed.emit()
				"26":
					Game.start_story("c1s4")
					var p := Game.me()
					Game.story.round = 1
					Game._story_round_begin()
					for i in 4:
						var u = p.bench[i]
						p.bench[i] = null
						p.board.append({"unit": u, "hex": Game._free_hex(p, Game._is_front(u.def))})
					Game.changed.emit()
		"75", "76", "77": # 시즌 3 원정: 75 = 8장 지도(4스테이지 깬 뒤) / 76 = 살라 보스전 시작 대화 / 77 = 보스 라운드(달아오른 모루)
			Defs.set_season2(true)
			Defs.set_season3(true)
			Story._ensure()
			Story.save_enabled = false
			for sid in Story.all_ids():
				if sid.begins_with("c8s5"):
					break
				Story.stars[sid] = 3 if sid != "c8s3" else 2
				Story.unlock(Story.stage(sid).get("unlock", []))
			for sc in Story.TALK:
				Story.talks[sc] = true
			if id == "75":
				main.screens._story_ch = 8
				main.screens._story_sel = "c8s5"
				Game.set_screen("story")
			elif id == "76":
				Story.talks.erase("c8s5_pre")
				Game.start_story("c8s5")
				await main.get_tree().process_frame
				for i in 1:
					main.talk._advance()
			else:
				Game.start_story("c8s5")
				await main.get_tree().process_frame
				Game.story.round = 1
				Game._story_round_begin()
		"71", "72": # 시즌 2 원정: 71 = 7장 지도(4스테이지 깬 뒤) / 72 = 마지막 스테이지 시작 대화(이레)
			Defs.set_season2(true)
			Story._ensure()
			Story.save_enabled = false
			for sid in Story.all_ids():
				if sid.begins_with("c7s5"):
					break
				Story.stars[sid] = 3 if sid != "c7s3" else 2
				Story.unlock(Story.stage(sid).get("unlock", []))
			for sc in Story.TALK:
				Story.talks[sc] = true
			if id == "71":
				main.screens._story_ch = 7
				main.screens._story_sel = "c7s5"
				Game.set_screen("story")
			else:
				Story.talks.erase("c7s5_pre")
				Game.start_story("c7s5")
				await main.get_tree().process_frame
				for i in 3:
					main.talk._advance()
		"28", "29", "51", "52", "t1": # 꾸미기(옷장) / 꾸민 유닛이 보드 위에 (28 = 옷장, 29 = 준비 단계)
			Story._ensure()
			Story.save_enabled = false
			Cosmetics._ensure()
			Cosmetics.save_enabled = false
			fake_records()
			for sid in Story.all_ids().slice(0, 9):
				Story.stars[sid] = 3
			Records.achieved["streak5"] = 1
			Cosmetics.equipped = {"goblin": "goblin_festival", "troll": "troll_snow", "mummy": "mummy_sundial"}
			Cosmetics.seen = {"goblin_festival": true, "troll_snow": true}
			if id == "t1": # 펫(훈련생 와일디)을 입은 옷장
				Cosmetics.equipped[Cosmetics.PET] = "pet_cadet"
			if id in ["28", "51", "52", "t1"]:
				main.screens._ward_sel = "pet_cadet" if id == "t1" else "mummy_sundial"
				if id == "51": # 필터: 이벤트 · 할로윈
					main.screens._ward_f = {"sector": "", "src": "event", "season": "halloween", "own": ""}
					main.screens._ward_sel = "bat_vampire"
				elif id == "52": # 필터: 사막 · 보유
					main.screens._ward_f = {"sector": "desert", "src": "", "season": "", "own": "owned"}
				Game.set_screen("wardrobe")
			else:
				base_state(3, 2)
				var p := Game.me()
				p.skins = Cosmetics.loadout()
				for b in p.board:
					Game._dress(p, b.unit)
				Game._add_unit(p, "troll")
				Game._add_unit(p, "goblin")
				Game.changed.emit()
				main.hud.hide_banner()
		"30", "31", "32": # 온라인: 메뉴 / 방 만들기 대기실 / 빠른 대전 → 판 (로컬 서버가 떠 있어야 함)
			Net.connect_client()
			Game.set_screen("online")
			if id != "30":
				Net.status_changed.connect(func():
					if Net.status == "online" and Net.lobby.is_empty() and not Game.is_online():
						if id == "31": Net.create_room()
						else: Net.quick_match())
		"90", "91": # 판 자동 저장: 90 타이틀의 [이어하기] / 91 이어하기를 눌러 3-2 준비로 돌아온 모습
			base_state(3, 2)
			Game._autosave()
			Game.set_screen("title")
			if id == "91":
				await main.get_tree().create_timer(0.3).timeout
				Game.continue_run()
		"d0", "d1": # 봇 난이도: 순위표의 다음 상대 강조 + 성격 배지 / d1 = 상대 보드 엿보기
			base_state(3, 2)
			var me := Game.me()
			me.met = [1, 2, 3]
			me.next_opp = 2
			var styles := ["flex", "suit", "reroll", "fast", "land", "flex", "suit", "flex"]
			for q in Game.players:
				if not q.human:
					q.ai = {"diff": "hard", "style": styles[q.idx], "side": 0}
					Game._add_unit(q, "goblin")
			Game.changed.emit()
			main.hud.hide_banner()
			if id == "d1":
				await main.get_tree().process_frame
				PlayerPeek.open(main.hud, Game.players[2], main.hud.compact)
		"82": # 그랜드 테이블 모드 고르기
			Game.set_screen("map")
			await main.get_tree().process_frame
			main.screens._variant_pick()
		"83": # 롱 테이블 판: 라운드 칩 앞에 모드 아이콘, 체력 막대는 200 기준
			Game.variant = "long"
			base_state(3, 2)
			for q in Game.players:
				q.hp = 200 - q.idx * 17
			Game.changed.emit()
			main.hud.hide_banner()
		"84", "85": # 트리플 크라운: 84 세트 끝 화면(내가 이번 세트 1등) / 85 판 중 순위표의 왕관
			Game.variant = "crown"
			base_state(3, 2)
			Game.set_no = 2
			for q in Game.players:
				q.crowns = [1, 0, 1, 0, 0, 0, 0, 0][q.idx]
				q.place = q.idx + 1
			main.hud.hide_banner()
			if id == "84":
				Game._crown_award(Game.me())
				Game.set_screen("crown")
			else:
				Game.changed.emit()
		"86", "87", "88": # 엔드리스 딜: 86 8-3 준비(떠돌이 패거리 미리보기, 목숨 2) / 87 선물 고르기 / 88 결과(최고 기록 경신)
			Game.variant = "endless"
			base_state(8 if id != "87" else 7, 3 if id != "87" else 1)
			Records.stat("games") # 저장 파일을 먼저 읽게 한 뒤 덮어쓴다
			Records.stats["endless_best"] = 1104
			Records.stats["endless_runs"] = 6
			Game.lives = 2
			Game.me().level = 10
			Game.me().free_rerolls = 3
			main.hud.hide_banner()
			if id == "87":
				Game.phase = "gift"
				Game.gift_choices = ["merge", "cap", "rerolls"]
				Game.changed.emit()
			elif id == "88":
				Game.stage = 12
				Game.round = 5
				Game.lives = 0
				Game.endless_new_best = true
				Records.stats["endless_best"] = 1205
				Game.set_screen("result")
			else:
				Game.changed.emit()
		"89": # 메모리 재현: 엔드리스 23스테이지, 목숨 1, 13유닛 → 마지막 전투를 실제로 보고 결과 화면까지
			Game.new_game(4242, "endless")
			await main.get_tree().process_frame
			var p := Game.me()
			p.cap = 13
			p.level = 13
			var ids: Array = Defs.units.filter(func(d): return d.cost >= 3).map(func(d): return d.id)
			p.board = []
			var holder := {"board": []}
			for i in 13:
				var its: Array = [Defs.ITEMS[i % Defs.ITEMS.size()].id, Defs.ITEMS[(i + 3) % Defs.ITEMS.size()].id]
				if OS.get_environment("SHOT_ITEMS") != "": # 예: tear,feather,staff
					its = OS.get_environment("SHOT_ITEMS").split(",")
				var u := U(ids[i * 3 % ids.size()], 3, its)
				holder.board.append({"unit": u, "hex": Game._free_hex(holder, Game._is_front(u.def))})
			p.board = holder.board
			Game.stage = int(OS.get_environment("SHOT_ST")) if OS.get_environment("SHOT_ST") != "" else 23
			Game.round = int(OS.get_environment("SHOT_R")) if OS.get_environment("SHOT_R") != "" else 2
			Game.info = Game.round_at(Game.stage, Game.round)
			Game.lives = 1
			Game.phase = "planning"
			Game.speed = 4.0
			Game.changed.emit()
			var t0 := Time.get_ticks_msec()
			main.get_tree().create_timer(0.5).timeout.connect(Game.start_combat)
			var mon := func():
				while true:
					await main.get_tree().create_timer(0.5).timeout
					print("[mem89] t=%.1f screen=%s phase=%s ct=%.1f static=%.1fMB nodes=%d objs=%d vram=%.1fMB" % [(Time.get_ticks_msec() - t0) / 1000.0, Game.screen, Game.phase, Game.combat.time if Game.combat != null else -1.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
			mon.call()
		"33": # 온라인 전투에서 내가 1팀(위쪽): 판을 돌려 내 편이 아래에 보여야 함
			base_state(3, 2)
			Game.mode = "online"
			var opp: Dictionary = Game.players[3]
			Game.net_combat({"a": Game.team_of(opp).duplicate(true), "b": Game.team_of(Game.me()).duplicate(true), "seed": 5, "team": 1, "opp": 3, "winner": 1})
			main.hud.hide_banner()
		"61": # 화면 보정: 밝기 75% · 명암 90% (눈 맵 눈부심 줄이기 확인)
			base_state(3, 2)
			Settings.values["brightness"] = 0.75
			Settings.values["contrast"] = 0.9
			Settings.picture_changed.emit()
		"p1": # 개인정보 처리방침 창
			Game.set_screen("title")
			main.options.open_settings()
			await main.get_tree().process_frame
			main.options._open("privacy")
		"62": # 설정 창의 화면·성능 구역 (밝기·명암·채도 슬라이더)
			base_state(3, 2)
			main.options.open_settings()
			await main.get_tree().process_frame
			await main.get_tree().process_frame
			for sc in main.options.find_children("*", "ScrollContainer", true, false):
				(sc as ScrollContainer).scroll_vertical = 100000
		"12": # 설정 창
			Game.set_screen("title")
			await main.get_tree().process_frame
			main.options.open_settings()
		"13": # 일시정지 창
			base_state(3, 2)
			main.options.open_pause()
		"46": # 게임 가이드 (일시정지에서)
			base_state(3, 2)
			main.options.open_pause()
			main.options.open_guide("pause")
		"47", "48": # 상황 팁: 보유 카드(47) / 합성 보너스(48)  (--tutorial=1 과 함께)
			Tutorial.reset_all()
			Tutorial.mark_seen("main")
			for t in ["augment", "boss", "loot", "draft", "synergy", "joker"] + (["owned"] if id == "48" else []):
				Tutorial.mark_seen("tip_" + t)
			base_state(3, 2)
			var me := Game.me()
			me.shop = [me.board[0].unit.def, "troll", "goblin_archer", "spider", "sand_snake"]
			if id == "48":
				me.board[0].unit.pend = 1
			main.tutorial.active = false # 강제 켬(--tutorial=1)으로 시작된 본 튜토리얼은 끄고 팁만
			main.hud.hide_banner()
			Game.changed.emit()
		"11": # 아이템 합치기: 이슬 방울 두 개 → 이슬 방울+ (UP 딱지), 행운 칩 들고 장착 대기
			base_state(3, 2)
			Game._gain_item(Game.me(), "tear")
			Game.me().board[3].unit.star = 4 # ★4 표시 확인용
			Game.changed.emit()
			main.hud.hide_banner()
			main.hud._toggle_item(Game.me().items.find("coin"))
