# 헤드리스 테스트: godot --headless --path game res://tests/test_main.tscn
# 족보 판정 / 전투 결정성 / 8인 풀게임 진행
extends Node

var fail := 0

func eq(name: String, got, want) -> void:
	if got == want:
		print("PASS ", name)
	else:
		fail += 1
		print("FAIL ", name, ": ", got, " != ", want)

func hand(cards: Array, opt := {}) -> String:
	var arr: Array = []
	for i in cards.size():
		var c: String = cards[i]
		var suit := c.right(1)
		var rs := c.left(c.length() - 1)
		var rank: int = {"J": 11, "Q": 12, "K": 13, "A": 14, "W": 0, "G": 0}.get(rs, int(rs) if rs.is_valid_int() else 0)
		arr.append({"uid": "c%d" % i, "rank": rank, "suit": suit, "gap": rs == "G"}) # G = 빈칸 조커(이레)
	return Poker.evaluate(arr, opt).type

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	# ── 족보 ──
	eq("high", hand(["2S", "5H", "9D"]), "HIGH_CARD")
	eq("pair", hand(["5S", "5H", "9D"]), "ONE_PAIR")
	eq("two pair", hand(["5S", "5H", "9D", "9C", "KS"]), "TWO_PAIR")
	eq("trips", hand(["7S", "7H", "7D", "2C"]), "THREE_KIND")
	eq("straight", hand(["4S", "5H", "6D", "7C", "8S"]), "STRAIGHT")
	eq("wheel", hand(["AS", "2H", "3D", "4C", "5S"]), "STRAIGHT")
	eq("flush", hand(["2H", "7H", "9H", "JH", "KH"]), "FLUSH")
	eq("full house", hand(["10H", "10C", "10S", "5H", "5C", "2D"]), "FULL_HOUSE")
	eq("quads", hand(["9S", "9H", "9D", "9C", "2S"]), "FOUR_KIND")
	eq("straight flush", hand(["5C", "6C", "7C", "8C", "9C"]), "STRAIGHT_FLUSH")
	eq("royal", hand(["10S", "JS", "QS", "KS", "AS"]), "ROYAL_FLUSH")
	eq("wild pair→trips", hand(["8S", "8H", "WW"]), "THREE_KIND")
	eq("wild → royal", hand(["10D", "JD", "QD", "KD", "WW"]), "ROYAL_FLUSH")
	eq("2 wilds → quads", hand(["6S", "6H", "WW", "WW", "2C"]), "FOUR_KIND")
	# ── 조커 = 만능 카드: 하나 더하면 단계가 오르는 문양에 +1 ──
	var pl := func(ids: Array) -> Array:
		var out: Array = []
		for i in ids.size():
			out.append({"unit": {"uid": "j%d" % i, "def": ids[i], "star": 1, "items": []}, "hex": Vector2i(i, 0)})
		return out
	var spade_one: Array = Defs.units.filter(func(d): return d.suit == "S").slice(0, 3)
	var heart_one: Array = Defs.units.filter(func(d): return d.suit == "H").slice(0, 1)
	var ids: Array = [spade_one[0].id, spade_one[1].id, spade_one[2].id, heart_one[0].id, Defs.WILD_ID]
	eq("joker picks suit that reaches 4", Synergy.joker_suit(pl.call(ids)), "S")
	eq("joker trait count", Synergy.compute_traits(pl.call(ids)).filter(func(t): return t.id == "S")[0].count, 4)
	eq("no joker no suit", Synergy.joker_suit(pl.call(ids.slice(0, 4))), "")
	# ── 아이템 합치기 ──
	var inv := ["dagger", "vest", "dagger"]
	eq("merge pair", Game.merge_items(inv), ["dagger@2"])
	eq("merge result", inv, ["dagger@2", "vest"])
	var chain := ["tear@2", "tear", "tear"]
	Game.merge_items(chain)
	eq("merge chain to tier3", chain, ["tear@3"])
	var cap := ["coin@3", "coin@3"]
	Game.merge_items(cap)
	eq("tier3 stays", cap, ["coin@3", "coin@3"])
	eq("tier stats", Defs.item_def("belt@2").stats.hp, 180.0 * 2.2)
	eq("tier1 stats", Defs.item_def("belt").stats.hp, 180.0)
	eq("item name tier", Defs.item_tier("feather@3"), 3)
	var full := {"items": ["vest", "cloak", "belt"]}
	eq("full can stack same", Game.can_equip(full, "cloak"), true)
	eq("full cannot take new", Game.can_equip(full, "staff"), false)
	var pl2 := {"items": ["staff"]}
	eq("give merges", Game.give_item(pl2, "staff"), ["staff@2"])
	# ── 별 합성: 같은 유닛 2개 → ★2, ★2 둘 → ★3 ──
	var mkp := func(n: int) -> Dictionary:
		var bench: Array = []
		for k in Defs.BENCH_SIZE:
			bench.append(Game.make_unit("goblin", 1, ["vest"] if k == 0 else []) if k < n else null)
		return {"bench": bench, "board": [], "items": []}
	var two: Dictionary = mkp.call(2)
	Game._try_merge(two)
	var left: Array = two.bench.filter(func(u): return u != null)
	eq("2 copies -> one unit", left.size(), 1)
	eq("2 copies -> star 2", left[0].star, 2)
	eq("merge keeps items", left[0].items, ["vest"])
	var four: Dictionary = mkp.call(4)
	Game._try_merge(four)
	var left4: Array = four.bench.filter(func(u): return u != null)
	eq("4 copies -> star 3", [left4.size(), left4[0].star], [1, 3])
	var eight: Dictionary = mkp.call(8)
	Game._try_merge(eight)
	var left8: Array = eight.bench.filter(func(u): return u != null)
	eq("8 copies -> star 4", [left8.size(), left8[0].star], [1, 4])
	var gc: int = Defs.unit("goblin").cost
	eq("sell 2-star with bonus", Game.sell_value({"def": "goblin", "star": 2}), 2 * gc + 1)
	eq("sell 3-star with bonus", Game.sell_value({"def": "goblin", "star": 3}), 4 * gc + 2)
	eq("fresh merge no bonus", Game.sell_value(left[0]), 2 * gc)
	eq("merge suits flush", hand(["2H", "7D", "9H", "JD", "KH"], {"merge_suits": true}), "FLUSH")
	eq("ban hearts", hand(["5H", "5S", "9D"], {"ban_suit": "H"}), "HIGH_CARD")
	# ── 첫 보스 금지 문양: 판마다 무작위, 보스 정보와 전투 판정에 같은 문양이 들어간다 ──
	var bans := {}
	for sd in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]:
		Game.new_game(sd)
		bans[Game.ban_suit] = true
		var bb: Dictionary = Game.boss_at(2)
		eq("boss carries ban %d" % sd, bb.get("ban", ""), Game.ban_suit)
		eq("combat uses ban %d" % sd, Combat.hand_options({"opposing_boss": bb}).ban_suit, Game.ban_suit)
	eq("ban suit varies by game", bans.size() >= 3, true)
	eq("story boss keeps hearts", Combat.hand_options({"opposing_boss": {"rule": "BAN_SUIT"}}).ban_suit, "H")
	eq("ban diamonds", hand(["5D", "5S", "9H"], {"ban_suit": "D"}), "HIGH_CARD")
	# ── 롱 테이블: 체력 200, 8스테이지 피해는 시작 체력 × 1.5 ──
	Game.start_variant("long")
	eq("long hp", [Game.variant, Game.me().hp, Game.players[7].hp], ["long", 200, 200])
	eq("long stage-8 dmg", [Game.stage_damage(7), Game.stage_damage(8), Game.stage_damage(12)], [17, 300, 300])
	Game.start_variant("classic")
	eq("classic hp", [Game.me().hp, Game.stage_damage(8)], [100, 150])
	Game.start_variant("nope")
	eq("bad variant -> classic", Game.variant, "classic")
	# ── 트리플 크라운(혼자): 내가 떨어져도 봇끼리 세트를 끝까지, 왕관은 다음 세트로 ──
	Game.start_variant("crown")
	Game.me().hp = 0
	var cl: Array = Game._eliminate()
	cl = Game._sim_bots_to_end()
	eq("bots finish the set", cl.size(), 1)
	eq("crown award", [Game._crown_award(cl[0]), Game.crowns(cl[0]), Game.set_winner], [false, 1, cl[0].idx])
	var champ_idx: int = cl[0].idx
	Game.next_set()
	eq("next set", [Game.set_no, Game.screen, Game.stage, Game.me().alive, Game.me().hp, Game.crowns(Game.players[champ_idx])], [2, "game", 1, true, 100, 1])
	var k3: int = (champ_idx + 1) % 8
	Game.players[k3].crowns = int(Defs.VARIANTS.crown.crowns) - 1
	eq("last crown ends", Game._crown_award(Game.players[k3]), true)
	for q in Game.players:
		q.place = 8 - q.idx
	Game._crown_rank()
	eq("crown rank", [Game.players[k3].place, Game.players[champ_idx].place], [1, 2])
	Game.players[k3].crowns = 0
	Game.set_no = int(Defs.VARIANTS.crown.sets)
	eq("last set ends", Game._crown_award(Game.players[5]), true)
	# ── 엔드리스 딜: 혼자, 목숨 3, 최대 12레벨, 떠돌이 패거리·선물 라운드 ──
	Game.start_variant("endless")
	eq("endless solo", [Game.players.size(), Game.lives, Game.max_level(Game.me()), Game.screen], [1, 3, 12, "game"])
	eq("endless rounds", [Game.round_at(2, 2).kind, Game.round_at(2, 4).kind, Game.round_at(2, 7).kind, Game.round_at(4, 1).gift, Game.round_at(5, 1).gift, Game.round_at(7, 1).gift], ["endless", "draft", "boss", true, false, true])
	var eb1: Array = Game.endless_board(6, 2).map(func(b): return [b.unit.def, b.unit.star, b.hex])
	var eb2: Array = Game.endless_board(6, 2).map(func(b): return [b.unit.def, b.unit.star, b.hex])
	eq("endless board stable", eb1, eb2)
	eq("endless grows", Game.endless_board(12, 2).size() > Game.endless_board(3, 2).size() and Game.endless_power(14) > Game.endless_power(6), true)
	eq("endless boss laps", [Game._endless_boss(2).unit, Game._endless_boss(7).unit, Game._endless_boss(7).power > Game._endless_boss(2).power], [Defs.BOSSES[0].unit, Defs.BOSSES[0].unit, true])
	var lv := {"level": 9, "xp": 0, "cap": 12}
	Game._gain_xp(lv, 1000)
	eq("level 12 cap", lv.level, 12)
	Game.phase = "gift"
	Game.gift_choices = ["cap", "rerolls", "gold"]
	Game.choose_gift("cap")
	eq("gift cap", [Game.max_level(Game.me()), Game.phase != "gift"], [13, true])
	Game.phase = "gift"
	Game.gift_choices = ["rerolls"]
	Game.choose_gift("rerolls")
	var g0: int = Game.me().gold
	Game.phase = "planning"
	Game.reroll()
	eq("gift reroll is free", [Game.me().gold, Game.me().free_rerolls], [g0, Game.ENDLESS_FREE_REROLLS - 1])
	# 봇이 끝까지 돌면 목숨이 다해 결과 화면
	Game.new_game(7, "endless")
	var eg := 0
	while Game.screen == "game" and eg < 3000:
		eg += 1
		var ep := Game.me()
		match Game.phase:
			"draft":
				Game.pick_draft(0)
				Game._finish_draft()
			"augment":
				Game.choose_augment(Game.augment_choices[0])
			"gift":
				Game.choose_gift(Game.gift_choices[0])
			"planning":
				Game._bot_turn(ep)
				Game.start_combat()
				Game.combat.run_to_end()
				Game.end_combat()
	eq("endless run ends", [Game.screen, Game.lives, Game.stage >= 4], ["result", 0, true])
	Game.start_variant("classic")
	Game.quit_to_menu()
	print("poker ms: ", Time.get_ticks_msec() - t0)

	# ── 전투 결정성 ──
	var mk := func(ids: Array) -> Array:
		var out: Array = []
		for i in ids.size():
			out.append({"unit": {"uid": "t%d_%s" % [i, ids[i]], "def": ids[i], "star": 1, "items": []}, "hex": Vector2i(i + 1, 0 if i % 2 == 0 else 2)})
		return out
	var A: Array = mk.call(["goblin", "orc_warrior", "sphinx", "slime", "skink"])
	var B: Array = mk.call(["mummy", "bat", "hydra", "turtle", "lizardman"])
	var t1 := Time.get_ticks_msec()
	var c1 := Combat.create({"placed": A, "augments": []}, {"placed": B, "augments": []}, 777).run_to_end()
	var c2 := Combat.create({"placed": A, "augments": []}, {"placed": B, "augments": []}, 777).run_to_end()
	print("combat ms (x2): ", Time.get_ticks_msec() - t1, "  time=", c1.time, " events=", c1.events.size(), " winner=", c1.winner)
	eq("deterministic winner", c1.winner, c2.winner)
	eq("deterministic events", c1.events.size(), c2.events.size())
	eq("deterministic time", c1.time, c2.time)
	eq("combat ends", c1.over, true)

	# ── 판 저장/이어하기: 몇 라운드 진행 → 저장 → 망가뜨리기 → 복원 ──
	Game.new_game(2468)
	var run_guard := 0
	while Game.screen == "game" and (Game.stage < 2 or Game.phase != "planning") and run_guard < 40:
		run_guard += 1
		match Game.phase:
			"draft":
				for i in Game.draft.size():
					if Game.draft[i].taken_by == null:
						Game.pick_draft(i)
						break
				Game.advance(2.0)
			"augment":
				Game.choose_augment(Game.augment_choices[0])
			"planning":
				if Game.me().shop[0] != null and Game.me().gold >= 4:
					Game.buy(0)
				Game.start_combat()
				Game.combat.run_to_end()
				Game.end_combat()
	eq("run save: reached 2-x planning", [Game.stage >= 2, Game.phase], [true, "planning"])
	var saved: Dictionary = str_to_var(var_to_str(Game.run_state())) # 설정 파일에 쓰이는 형식 그대로 왕복
	eq("run save: valid", Game.run_ok(saved), true)
	var want := [Game.stage, Game.round, Game.me().gold, Game.me().hp, Game.me().board.size(), Game.players.size(), Game.rng._a]
	var want_next := Game.rng.randi_below(1000000)
	Game.new_game(1)
	Game.restore_run(saved)
	eq("run save: restored state", [Game.stage, Game.round, Game.me().gold, Game.me().hp, Game.me().board.size(), Game.players.size(), Game.rng._a], want)
	eq("run save: rng continues", Game.rng.randi_below(1000000), want_next)
	eq("run save: uid counter not behind", Rng._uid_counter >= int(saved.uid), true)
	eq("run save: screen/phase", [Game.screen, Game.phase, Game.mode], ["game", "planning", "arena"])
	Game.start_combat()
	Game.combat.run_to_end()
	Game.end_combat()
	eq("run save: restored run keeps playing", Game.screen == "game" or Game.screen == "result", true)
	var bad_run := saved.duplicate(true)
	bad_run.phase = "combat"
	eq("run save: combat phase rejected", Game.run_ok(bad_run), false)
	bad_run = saved.duplicate(true)
	bad_run.pool["no_such_unit"] = 3
	eq("run save: unknown unit rejected", Game.run_ok(bad_run), false)
	eq("run save: wrong version rejected", Game.run_ok({"v": 99}), false)

	# ── 풀게임 ──
	var t2 := Time.get_ticks_msec()
	Game.new_game(12345)
	var rounds := 0
	var flow: Array = []
	while Game.screen == "game" and rounds < 140:
		rounds += 1
		flow.append("%d-%d:%s" % [Game.stage, Game.round, Game.phase])
		match Game.phase:
			"draft":
				for i in Game.draft.size():
					if Game.draft[i].taken_by == null:
						Game.pick_draft(i)
						break
				Game.advance(2.0)
			"augment":
				Game.choose_augment(Game.augment_choices[0])
			"planning":
				var p: Dictionary = Game.me()
				for i in p.shop.size():
					if p.shop[i] != null and p.gold >= 4:
						Game.buy(i)
				if p.gold >= 10:
					Game.buy_xp()
				Game.start_combat()
				Game.combat.run_to_end()
				Game.end_combat()
	print("full game ms: ", Time.get_ticks_msec() - t2, " rounds=", rounds, " last=", flow[flow.size() - 1], " myPlace=", Game.me().place)
	print("flow: ", " → ".join(flow.slice(0, 14)))
	eq("game reaches result", Game.screen, "result")
	var places := {}
	for p in Game.players:
		places[p.place] = true
	eq("places unique 1..8", places.size(), 8)
	# ── 기록: 판 기록·도감·통계 ──
	eq("history per round", Game.history.size() > 5, true)
	var last: Dictionary = Game.history[Game.history.size() - 1]
	eq("history last place = final", last.place[0], Game.me().place)
	eq("mvp found", Game.mvp().is_empty(), false)
	eq("records game counted", int(Records.stat("games")) >= 1, true)
	eq("records units seen", Records.seen_count("unit") > 5, true)
	eq("first_game achieved", Records.achieved.has("first_game"), true)
	eq("records not saved headless", Records.save_enabled, false)
	# ── 원정(스토리) ──
	Story.reload()
	eq("story start unlocked", Story.is_open("c1s1") and not Story.is_open("c1s2"), true)
	var tc := 0
	for sc in Story.TALK:
		for i in Story.TALK[sc].size():
			if tr("ST_%s_%d" % [sc, i + 1]) == "ST_%s_%d" % [sc, i + 1]:
				tc += 1
	eq("story talk lines translated", tc, 0)
	var bad := 0
	for id in Story.all_ids():
		var s: Dictionary = Story.stage(id)
		for r in s.rounds:
			for b in Story.enemy_board(r):
				if not Defs.unit_map.has(b.unit.def): bad += 1
		for u in s.squad:
			if not Defs.unit_map.has(Story.squad_unit(u).def): bad += 1
		if tr("STG_" + id) == "STG_" + id: bad += 1
	eq("story data valid", bad, 0)
	# 퍼즐 한 판: 출전 → 전투 → 클리어 처리
	Game.start_story("c1s1")
	Game.talking = false
	eq("story puzzle shop empty", Game.me().shop.all(func(x): return x == null), true)
	eq("story preview shown", Game.preview_board().size(), 4)
	Game.sell(Game.me().bench[0].uid)
	eq("puzzle no sell", Game.me().bench[0] != null, true)
	Game.start_combat()
	Game.combat.run_to_end()
	Game.end_combat()
	eq("story puzzle finished", Game.story.result.is_empty(), false)
	if Game.story.result.cleared:
		eq("story stars recorded", Story.stars_of("c1s1") >= 1, true)
		eq("story next opens", Story.is_open("c1s2"), true)
	# 짧은 런: 라운드 진행·저장·이어하기
	Story.unlock(["hobgoblin", "troll"])
	Story.stars["c1s2"] = 1
	Story.stars["c1s1"] = 1
	Game.start_story("c1s3")
	Game.talking = false
	eq("run has shop", Game.me().shop.any(func(x): return x != null), true)
	eq("run pool only unlocked", Game.pool.get("sphinx", 0), 0)
	Game._bot_turn(Game.me())
	Game.start_combat()
	Game.combat.run_to_end()
	Game.end_combat()
	eq("run advanced", Game.story.round, 1)
	eq("run saved", Story.has_run("c1s3"), true)
	var lives: int = Game.story.lives
	Game.start_story("c1s3", true)
	eq("run resumed round", Game.story.round, 1)
	eq("run resumed lives", Game.story.lives, lives)
	var guard := 0
	while Game.story.result.is_empty() and guard < 10:
		guard += 1
		Game.talking = false
		Game._bot_turn(Game.me())
		Game.start_combat()
		Game.combat.run_to_end()
		Game.end_combat()
	eq("run finished", Game.story.result.is_empty(), false)
	eq("run save cleared", Story.has_run("c1s3"), false)
	# ── 훈련장(0장): 건너뛰어도 1장이 열리고, 세 스테이지를 깨면 펫 스킨 ──
	Story.reload()
	eq("training first", [Story.chapters()[0].n, Story.all_ids().slice(0, 3)], [0, ["c0s1", "c0s2", "c0s3"]])
	eq("chapter 1 open without training", [Story.is_open("c1s1"), Story.is_open("c0s2")], [true, false])
	eq("chapter lookup by n", [Story.chapter(0).n, Story.chapter(1).n, Story.chapter(5).n], [0, 1, 5])
	eq("training story strings", ["c0s1_pre", "c0s2_post", "c0s3_post"].all(func(sc): return tr("ST_%s_1" % sc) != "ST_%s_1" % sc), true)
	eq("pet skin locked", Cosmetics.owned("pet_cadet"), false)
	var tw := 0
	for tid in ["c0s1", "c0s2", "c0s3"]:
		Game.start_story(tid)
		var tg := 0
		while Game.story.result.is_empty() and tg < 8:
			tg += 1
			Game.talking = false
			Game._bot_turn(Game.me())
			Game.start_combat()
			Game.combat.run_to_end()
			Game.end_combat()
		if Game.story.result.get("cleared", false): tw += 1
	eq("training stages winnable by bot", tw, 3)
	eq("pet skin from training", Cosmetics.owned("pet_cadet"), true)
	eq("pet model is bot", Cosmetics.model_of(Cosmetics.PET, "pet_cadet").body, "bot")
	Cosmetics.equip(Cosmetics.PET, "pet_cadet")
	eq("pet not in board loadout", Cosmetics.loadout().has(Cosmetics.PET), false)
	eq("frontier skips training once ch1 started", [Story.frontier() != "c0s1"], [true])
	Story.reload()
	Cosmetics.reload()
	Game.mode = "arena"
	Game.story = {}
	# ── 봇 난이도 ──
	# 빠른 족보 = 정식 족보 (와일드 없는 무작위 보드 300개)
	var fh_rng := Rng.new(77)
	var fh_bad := 0
	var bd_plain: Array = Defs.units.filter(func(d): return d.rank != 0)
	for t in 300:
		var bd_us: Array = []
		for k in 1 + fh_rng.randi_below(9):
			bd_us.append({"uid": "f%d" % k, "def": bd_plain[fh_rng.randi_below(bd_plain.size())].id, "star": 1, "items": []})
		var bd_merge := t % 3 == 0
		var fh_want := Defs.HAND_ORDER.find(Synergy.compute_hand(bd_us.map(func(u): return {"unit": u, "hex": Vector2i.ZERO}), {"merge_suits": bd_merge}).type)
		if BotBrain.fast_hand(bd_us, bd_merge) != fh_want:
			fh_bad += 1
	eq("bot fast hand matches poker", fh_bad, 0)
	eq("fast hand defers wild", BotBrain.fast_hand([{"uid": "w", "def": Defs.WILD_ID, "star": 1, "items": []}], false), -1)
	Settings.values["difficulty"] = "hard"
	Game.new_game(321, "classic")
	eq("lobby difficulty from settings", [Game.players[3].ai.diff, Game.me().lobby], ["hard", "hard"])
	eq("bot style set", Game.players[3].ai.style in BotBrain.STYLES, true)
	Settings.values["difficulty"] = "mixed"
	Game.new_game(321, "classic")
	var bd_mixed_d := {}
	for q in Game.players.slice(1):
		bd_mixed_d[q.ai.diff] = true
	eq("mixed lobby has all difficulties", bd_mixed_d.size(), 4)
	Settings.values["difficulty"] = "normal"
	# 똑똑한 봇: 보드 고르기가 힘 순 채우기보다 약하지 않다 + 배치가 보드 칸 안
	var bd_sb_units: Array = []
	for k in 14:
		bd_sb_units.append({"uid": "s%d" % k, "def": bd_plain[fh_rng.randi_below(bd_plain.size())].id, "star": 1 + fh_rng.randi_below(2), "items": []})
	var bd_greedy: Array = bd_sb_units.duplicate()
	bd_greedy.sort_custom(func(a, b): return BotBrain.unit_power(a) > BotBrain.unit_power(b))
	var bd_picked := BotBrain.choose_board(bd_sb_units, 7, [])
	eq("smart board not weaker", BotBrain.board_score(bd_picked, []) >= BotBrain.board_score(bd_greedy.slice(0, 7), []), true)
	var bd_placed := BotBrain.place_smart(bd_picked, 6)
	var bd_hexes := {}
	for b in bd_placed:
		bd_hexes[b.hex] = true
	eq("smart placement fills distinct bd_hexes", [bd_placed.size(), bd_hexes.size(), bd_placed.all(func(b): return b.hex.x >= 0 and b.hex.x <= 6 and b.hex.y >= 0 and b.hex.y <= 3)], [7, 7, true])
	# 난이도별 기록과 업적
	var bd_rec_before := int(Records.stat("wins_nightmare", 0))
	Records.record_game({"place": 1, "units": [], "diff": "nightmare", "crown": true})
	eq("per-difficulty win recorded", int(Records.stat("wins_nightmare", 0)), bd_rec_before + 1)
	eq("nightmare achievements", [Records.achieved.has("champ_hard"), Records.achieved.has("champ_nightmare"), Records.achieved.has("crown_hard")], [true, true, true])
	eq("achievement strings", Records.ACHIEVEMENTS.all(func(a): return tr("ACH_" + a.id) != "ACH_" + a.id and tr("ACH_%s_DESC" % a.id) != "ACH_%s_DESC" % a.id), true)
	eq("difficulty strings", (BotBrain.DIFFS + ["mixed"]).all(func(d): return tr("DIFF_" + d) != "DIFF_" + d and tr("DIFF_%s_DESC" % d) != "DIFF_%s_DESC" % d), true)
	eq("style strings", BotBrain.STYLES.all(func(st): return tr("STYLE_" + st) != "STYLE_" + st and PlayerPeek.STYLE_ICON.has(st)), true)
	Records.reload()
	# ── 은총: 등급마다 8개, 다시 뽑기, 고를 때 받는 것, 개전 방어막 ──
	var ag_n := [0, 0, 0, 0]
	for a in Defs.AUGMENTS:
		ag_n[a.tier] += 1
	eq("augments per tier", ag_n.slice(1), [8, 8, 8])
	eq("augment strings, icons, bot values", Defs.AUGMENTS.filter(func(a): return tr("AUG_" + a.id) == "AUG_" + a.id or tr("AUG_%s_DESC" % a.id) == "AUG_%s_DESC" % a.id or not BotBrain.AUG_VALUE.has(a.id) or not FileAccess.get_file_as_string("res://scripts/ui/aug_icon.gd").contains('"%s": _' % a.id)).map(func(a): return a.id), [])
	Game.new_game(4242)
	Game.me().augments = []
	Game.phase = "augment"
	Game.stage = 2
	Game.augment_choices = Defs.augment_offer([], 1, Game.rng)
	Game.aug_rerolls = 1
	var ag_first: Array = Game.augment_choices.duplicate()
	Game.reroll_augment()
	eq("augment reroll: new silver three", [Game.augment_choices.size(), Game.augment_choices.all(func(id): return not id in ag_first and Defs.augment_def(id).tier == 1), Game.aug_rerolls], [3, true, 0])
	var ag_second: Array = Game.augment_choices.duplicate()
	Game.reroll_augment()
	eq("augment reroll only once", Game.augment_choices, ag_second)
	var ag_p := Game.me()
	var ag_gold: int = ag_p.gold
	var ag_lv: int = ag_p.level * 1000 + ag_p.xp
	Game._gain_augment(ag_p, "treasure_chest")
	Game._gain_augment(ag_p, "study_notes")
	eq("augment gains", [ag_p.gold - ag_gold, ag_p.level * 1000 + ag_p.xp > ag_lv, ag_p.augments.slice(-2)], [30, true, ["treasure_chest", "study_notes"]])
	var ag_a := [{"unit": Game.make_unit("troll"), "hex": Vector2i(3, 0)}, {"unit": Game.make_unit("goblin"), "hex": Vector2i(2, 0)}]
	var ag_b := [{"unit": Game.make_unit("orc_warrior", 2), "hex": Vector2i(3, 0)}, {"unit": Game.make_unit("goblin_archer", 2), "hex": Vector2i(3, 3)}]
	var ag_c := Combat.create({"placed": ag_a, "augments": ["opening_guard"]}, {"placed": ag_b, "augments": []}, 31)
	while ag_c.time < 1.9 and ag_c.winner < 0:
		ag_c.step()
	eq("opening guard: no damage in first 2s", ag_c.fighters.filter(func(f): return f.team == 0).all(func(f): return f.hp >= f.max_hp), true)
	# 엔드리스 선물 '은총' → 프리즘 셋 중 고르기
	Game.new_game(77, "endless")
	Game.phase = "gift"
	Game.gift_choices = ["augment", "gold", "items"]
	Game.choose_gift("augment")
	eq("endless gift opens prism pick", [Game.phase, Game.augment_choices.size(), Game.augment_choices.all(func(id): return Defs.augment_def(id).tier == 3), Game.aug_rerolls], ["augment", 3, true, 1])
	# ── 꾸미기(스킨) ──
	Cosmetics.reload()
	Story.reload()
	Records.achieved.erase("streak5")
	eq("skin data valid", Cosmetics.SKINS.all(func(sk): return (Defs.unit_map.has(sk.unit) or sk.unit == Cosmetics.PET) and tr("SKIN_" + sk.id) != "SKIN_" + sk.id), true)
	eq("skin model merged", Cosmetics.model_of("goblin", "goblin_festival").acc, ["flowers"])
	eq("skin base untouched", Defs.unit("goblin").model.has("acc"), false)
	eq("skin wrong unit ignored", Cosmetics.model_of("troll", "goblin_festival").has("acc"), false)
	eq("skin locked at start", Cosmetics.owned("slime_berry"), false)
	Cosmetics.equip("slime", "slime_berry")
	eq("cannot wear locked", Cosmetics.equipped_of("slime"), "")
	for sid in Story.all_ids().slice(0, 7):
		Story.stars[sid] = 3
	eq("stars skin owned", Cosmetics.owned("slime_berry"), true)
	eq("chapter skin owned", Cosmetics.owned("goblin_festival"), true)
	Cosmetics.equip("goblin", "goblin_festival")
	eq("loadout", Cosmetics.loadout(), {"goblin": "goblin_festival"})
	var sp := Game._make_player(0)
	eq("player carries loadout", sp.skins.get("goblin", ""), "goblin_festival")
	Game._add_unit(sp, "goblin")
	eq("bought unit dressed", sp.bench[0].get("skin", ""), "goblin_festival")
	Game._add_unit(sp, "goblin")
	var merged = sp.bench.filter(func(u): return u != null and u.star == 2)
	eq("merged unit keeps skin", merged.size() == 1 and merged[0].get("skin", "") == "goblin_festival", true)
	var sc := Combat.create({"placed": [{"unit": merged[0], "hex": Vector2i(3, 0)}], "augments": []}, {"placed": [{"unit": Game.make_unit("troll"), "hex": Vector2i(3, 0)}], "augments": []}, 7)
	eq("fighter skin", sc.fighters[0].skin, "goblin_festival")
	var bot := Game._make_player(3)
	Game._add_unit(bot, "goblin")
	eq("bot units plain", bot.bench[0].has("skin"), false)
	Cosmetics.reload()
	Story.reload()
	# ── 온라인 서버 판 (네트워크 없이 규칙만) ──
	var SG = load("res://scripts/net/server_game.gd")
	var sg = SG.new()
	sg.setup([{"name": "Alice", "skins": {"goblin": "goblin_festival", "troll": "nope"}}, {"name": "Bob"}], 77)
	eq("server humans", sg.humans().size(), 2)
	eq("server skin filtered", sg.players[0].skins, {"goblin": "goblin_festival"})
	var replay_bad := 0
	var sg_reroll_ok := true
	var replays := 0
	var flips := 0
	var g2 := 0
	while not sg.over and g2 < 20000:
		g2 += 1
		match sg.phase:
			"planning":
				for q in sg.humans():
					for i in q.shop.size():
						if q.shop[i] != null and q.gold >= Defs.unit(q.shop[i]).cost:
							sg.act(q.idx, "buy", [i])
					sg.set_ready(q.idx)
			"combat":
				for q in sg.humans():
					var m: Dictionary = sg.fight_msg(q.idx)
					if not m.is_empty() and replays < 40:
						replays += 1
						if m.team == 1: flips += 1
						if Combat.create(m.a, m.b, m.seed).run_to_end().winner != m.winner: replay_bad += 1
					sg.set_done(q.idx)
				sg.tick(1.5)
			"augment":
				for q in sg.humans():
					var sg_before: Array = sg.aug_choices[q.idx].duplicate()
					sg.act(q.idx, "aug_reroll", [])
					sg.act(q.idx, "aug_reroll", [])
					sg_reroll_ok = sg_reroll_ok and sg.aug_choices[q.idx].all(func(id): return not id in sg_before) and int(sg.seat_rerolls[q.idx]) == 0
					sg.act(q.idx, "augment", [sg.aug_choices[q.idx][0]])
			"draft":
				for q in sg.humans():
					for i in sg.draft.size():
						if sg.draft[i].taken_by == null:
							sg.act(q.idx, "draft", [i])
							break
				sg.tick(1.0)
		sg.tick(0.5)
	eq("server match over", sg.over, true)
	var splaces: Array = sg.players.map(func(q): return q.place)
	splaces.sort()
	eq("server places 1..8", splaces, [1, 2, 3, 4, 5, 6, 7, 8])
	eq("server combat replays match", replay_bad, 0)
	eq("server augment reroll once, new three", sg_reroll_ok, true)
	eq("server replays seen", replays > 5, true)
	var snap: Dictionary = sg.snapshot(0)
	eq("snapshot has players", snap.players.size(), 8)
	eq("snapshot encodes", var_to_bytes(snap).size() > 100, true)
	eq("snapshot own shop kept", snap.players[0].shop.size() > 0, true)
	eq("snapshot hides others' shops", snap.players[1].shop, [])
	eq("server shop not cleared", sg.players[1].shop.size() > 0, true)
	sg.free()
	var sgl = SG.new()
	sgl.setup([{"name": "A"}], 5, "long")
	eq("server long hp", [sgl.variant, sgl.players[0].hp, sgl.players[5].hp, sgl.snapshot(0).variant], ["long", 200, 200, "long"])
	sgl.free()
	# 트리플 크라운 서버 판: 세트가 끝나면 set_over → 다음 세트, 누군가 👑 3개(또는 5세트)면 끝
	var sgc = SG.new()
	sgc.setup([{"name": "Alice"}, {"name": "Bob"}], 91, "crown")
	var g3 := 0
	var saw_gap := false
	var max_set := 1
	while not sgc.over and g3 < 200000:
		g3 += 1
		match sgc.phase:
			"planning":
				for q in sgc.humans():
					sgc.set_ready(q.idx)
			"combat":
				for q in sgc.humans():
					sgc.set_done(q.idx)
				sgc.tick(1.5)
			"augment":
				for q in sgc.humans():
					sgc.act(q.idx, "augment", [sgc.aug_choices[q.idx][0]])
			"draft":
				sgc.tick(16.0)
			"set_over":
				saw_gap = true
				eq("set gap snapshot", [sgc.snapshot(0).phase, sgc.snapshot(0).set_winner >= 0], ["set_over", true])
				sgc.tick(10.0)
				if sgc.phase != "set_over":
					eq("new set fresh hp", sgc.players.all(func(q): return q.alive and q.hp == 100), true)
					eq("new set keeps names", [sgc.players[0].name, sgc.players[1].human], ["Alice", true])
		max_set = maxi(max_set, sgc.set_no)
		sgc.tick(0.5)
	var top_crowns: int = sgc.players.map(func(q): return Game.crowns(q)).max()
	eq("crown match over", sgc.over, true)
	eq("crown sets happened", saw_gap and max_set >= 2, true)
	eq("crown finish rule", top_crowns >= int(Defs.VARIANTS.crown.crowns) or max_set == int(Defs.VARIANTS.crown.sets), true)
	var cplaces: Array = sgc.players.map(func(q): return q.place)
	cplaces.sort()
	eq("crown places 1..8", cplaces, [1, 2, 3, 4, 5, 6, 7, 8])
	eq("crown winner has most", Game.crowns(sgc.players.filter(func(q): return q.place == 1)[0]), top_crowns)
	sgc.free()
	var sgx = SG.new()
	sgx.setup([{"name": "A"}], 5, "endless")
	eq("server refuses solo variant", sgx.variant, "classic")
	sgx.free()
	# ── 보안: 닉네임·주소·행동 인자 ──
	eq("name strips control/bbcode", Net.clean_name("[b]Al\u0001ice[/b]"), "bAliceb")
	eq("name length", Net.clean_name("abcdefghijklmnopqrstuv").length(), 12)
	eq("name korean ok", Net.clean_name("  슈틀링  짱 "), "슈틀링 짱")
	eq("name zero-width removed", Net.clean_name("A\u200bB\u2060C"), "ABC")
	eq("name filter blocks", ["Fu ck", "sh1t_lord", "ass", "big.ASS", "병신왕", "傻逼"].map(func(x): return NameFilter.bad(x)), [true, true, true, true, true, true])
	eq("name filter allows", ["Classic", "Peacock", "Sussex", "슈틀링 짱", "Player1234", "Cassie"].map(func(x): return NameFilter.bad(Net.clean_name(x))), [false, false, false, false, false, false])
	eq("font has other-locale glyphs", Style.font().has_char("简".unicode_at(0)) and Style.font().has_char("體".unicode_at(0)), true)
	eq("url wss ok", Net.url_ok("wss://play.example.com"), true)
	eq("url ws remote refused", Net.url_ok("ws://play.example.com"), false)
	eq("url ws local ok", Net.url_ok("ws://127.0.0.1:8910"), true)
	eq("url ws lan ok", Net.url_ok("ws://192.168.0.12:8910"), true)
	eq("url http refused", Net.url_ok("http://x"), false)
	eq("args ok move", Net._args_ok(["u1", {"kind": "board", "hex": Vector2i(1, 2)}]), true)
	eq("args too many", Net._args_ok([1, 2, 3, 4]), false)
	eq("args nested refused", Net._args_ok([[1, 2]]), false)
	eq("args long string refused", Net._args_ok(["x".repeat(100)]), false)
	eq("args object refused", Net._args_ok([Node]), false)
	# 온라인: 서버의 시즌 설정을 따르고, 나가면 원래대로 (서버가 보내는 유닛을 클라이언트가 알아야 한다)
	var s2_was := Defs.season2
	var s3_was := Defs.season3
	Defs.set_season2(true)
	Defs.set_season3(true)
	Net._adopt_seasons({"s2": false, "s3": false})
	eq("online adopts server seasons", [Defs.season2, Defs.season3, Defs.unit_map.has("forge_master")], [false, false, false])
	Net._adopt_seasons({"s2": true, "s3": false}) # 다시 받아도 원래 값은 처음 것 그대로
	Net._restore_seasons()
	eq("leaving online restores seasons", [Defs.season2, Defs.season3, Defs.unit_map.has("forge_master")], [true, true, true])
	Net._adopt_seasons({"proto": 1}) # 예전 서버(시즌 정보 없음): 그대로 둔다
	eq("old server keeps local seasons", [Defs.season2, Defs.season3], [true, true])
	Defs.set_season2(s2_was)
	Defs.set_season3(s3_was)
	# ── 저장 파일: 서명·백업·복구 ──
	SaveFile.use_path("user://test_save.cfg")
	for f in ["test_save.cfg", "test_save.cfg.bak", "test_save.cfg.tmp"]:
		DirAccess.remove_absolute("user://" + f)
	SaveFile.cfg().set_value("stats", "all", {"games": 3})
	SaveFile.save()
	SaveFile.cfg().set_value("stats", "all", {"games": 4})
	SaveFile.save()
	SaveFile.drop_cache()
	eq("save roundtrip ok", SaveFile.cfg().get_value("stats", "all"), {"games": 4})
	eq("save state ok", SaveFile.load_state, "ok")
	# 손으로 고치기 → 서명 불일치 → 백업(직전 정상본)으로
	var txt := FileAccess.get_file_as_string("user://test_save.cfg").replace("\"games\": 4", "\"games\": 999")
	var fw := FileAccess.open("user://test_save.cfg", FileAccess.WRITE)
	fw.store_string(txt)
	fw.close()
	SaveFile.drop_cache()
	eq("tampered → backup", SaveFile.cfg().get_value("stats", "all"), {"games": 3})
	eq("tampered state", SaveFile.load_state, "restored")
	# 깨진 파일 + 백업 없음 → 설정만 남기고 진행 기록 초기화
	SaveFile.cfg().set_value("settings", "lang", "ko")
	SaveFile.save()
	DirAccess.remove_absolute("user://test_save.cfg.bak")
	fw = FileAccess.open("user://test_save.cfg", FileAccess.WRITE)
	fw.store_string(FileAccess.get_file_as_string("user://test_save.cfg.tmp") if false else "[settings]\nlang=\"ko\"\n[stats]\nall={\"games\": 77}\n[_integrity]\nsig=\"00\"\n")
	fw.close()
	SaveFile.drop_cache()
	SaveFile.cfg()
	eq("bad no backup → reset", SaveFile.load_state, "reset")
	eq("reset keeps settings", SaveFile.cfg().get_value("settings", "lang", ""), "ko")
	eq("reset drops progress", SaveFile.cfg().has_section("stats"), false)
	# 옛 저장(서명 없음)은 그대로 받아들임
	fw = FileAccess.open("user://test_save.cfg", FileAccess.WRITE)
	fw.store_string("[stats]\nall={\"games\": 5}\n")
	fw.close()
	SaveFile.drop_cache()
	eq("legacy accepted", SaveFile.cfg().get_value("stats", "all"), {"games": 5})
	eq("type check default", SaveFile.val(SaveFile.cfg(), "stats", "all", []), [])
	eq("type check int→float", SaveFile.val(SaveFile.cfg(), "x", "y", 1.0), 1.0)
	for f in ["test_save.cfg", "test_save.cfg.bak", "test_save.cfg.tmp"]:
		DirAccess.remove_absolute("user://" + f)
	SaveFile.use_path("user://gapday.cfg")
	_test_shop_rules()
	_test_emoji_budget()
	_test_scripts_compile()
	# 결과를 먼저 찍는다 (sg 는 위 서버 시험 끝에서 이미 해제했다 — 두 번 해제하면 종료 때 가끔 죽던 원인)
	print("\nALL PASS" if fail == 0 else "\n%d FAILED" % fail)

## 그림 이모지 예산 (docs/DESIGN_RULES.md 1장): 카드 문양·별·몇몇 글자 기호 말고는 직접 그린 아이콘을 쓴다.
## 줄일 때마다 EMOJI_BUDGET 도 같이 낮춘다. 목표 0.
const EMOJI_BUDGET := 0
const EMOJI_OK := "♠♥♦♣♤♡♢♧★☆✓✔✕✖✦♪"

static func emoji_hits() -> Dictionary:
	var re := RegEx.new()
	re.compile("[\\x{1F000}-\\x{1F2FF}\\x{1F300}-\\x{1FAFF}\\x{2600}-\\x{27BF}\\x{2B50}\\x{2B06}\\x{23E9}-\\x{23FA}]") # 카드·마작(1F0xx), 그림 이모지, 기호, ⭐ ⬆ ⏫ ⏸ 등
	var hits := {}
	var files: Array = []
	for dir in ["res://scripts/state", "res://scripts/ui", "res://scripts/data", "res://scripts/sim", "res://scripts/net", "res://scripts/view", "res://scripts"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				files.append(dir + "/" + f)
	for f in DirAccess.get_files_at("res://i18n"):
		if f.ends_with(".csv"):
			files.append("res://i18n/" + f)
	for path in files:
		var n := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for m in re.search_all(line):
				if not EMOJI_OK.contains(m.get_string()):
					n += 1
		if n > 0:
			hits[path] = n
	return hits

func _test_emoji_budget() -> void:
	var hits := emoji_hits()
	var total := 0
	for k in hits:
		total += hits[k]
	print("emoji count: ", total, " ", hits)
	eq("emoji within budget (%d)" % EMOJI_BUDGET, total <= EMOJI_BUDGET, true)

## 모든 스크립트가 컴파일되는지: 로직 테스트는 화면 스크립트(hud·screens…)를 불러오지 않아서
## 화면 쪽 문법 오류가 있어도 통과해 버렸다 → 전부 직접 불러 본다
func _test_scripts_compile() -> void:
	var bad: Array = []
	var stack := ["res://scripts"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for d in DirAccess.get_directories_at(dir):
			stack.append(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var sc := load(dir + "/" + f) as GDScript
			if sc == null or not sc.can_instantiate():
				bad.append(dir + "/" + f)
	if not bad.is_empty():
		print("does not compile: ", bad)
	eq("all scripts compile", bad.size(), 0)

## 상점·합성·조커 규칙
func _test_shop_rules() -> void:
	Game.new_game(4321)
	var p: Dictionary = Game.me()
	p.bench = []
	for i in Defs.BENCH_SIZE: p.bench.append(null)
	p.board = []
	p.items = []
	p.gold = 50
	# 카드 반환 장수: ★1 1장, ★2 2장, ★3 4장
	eq("copies ★3", Game.copies_of({"star": 3}), 4)
	var before: int = Game.pool["goblin"]
	Game._return_unit(Game.make_unit("goblin", 2))
	eq("return ★2 → 2 cards", Game.pool["goblin"] - before, 2)
	Game.pool["goblin"] = before
	# 셔플·증강 중엔 상점이 닫힌다
	Game.phase = "draft"
	p.shop = ["goblin", null, null, null, null]
	var g0: int = p.gold
	Game.buy(0)
	eq("no buy in draft", p.gold, g0)
	Game.reroll()
	eq("no reroll in draft", p.gold, g0)
	Game.phase = "planning"
	# 합성 보너스: 다음 라운드에 아직 있으면 1골드, 바로 팔면 없음
	Game._add_unit(p, "goblin")
	Game._add_unit(p, "goblin")
	var m: Array = p.bench.filter(func(u): return u != null and u.def == "goblin")
	eq("merged pend 1", m.size() == 1 and int(m[0].get("pend", 0)) == 1, true)
	g0 = p.gold
	eq("settle +1", Game._settle_merges(p), 1)
	eq("settle gold", p.gold, g0 + 1)
	eq("pend cleared", m[0].has("pend") or m[0].has("fresh"), false)
	Game._add_unit(p, "goblin")
	Game._add_unit(p, "goblin") # ★1+★1 → ★2, ★2+★2 → ★3 연쇄 = 2번
	m = p.bench.filter(func(u): return u != null and u.def == "goblin")
	eq("chain pend 2", m.size() == 1 and int(m[0].star) == 3 and int(m[0].get("pend", 0)) == 2, true)
	g0 = p.gold
	Game.sell(m[0].uid)
	eq("sold before settle: no bonus", Game._settle_merges(p), 0)
	eq("sell value plain", p.gold - g0, 4)
	# 전투 중 장착 금지
	Game._add_unit(p, "troll")
	var tr_u = p.bench.filter(func(u): return u != null and u.def == "troll")[0]
	p.items = [Defs.ITEMS[0].id]
	Game.phase = "combat"
	Game.equip(0, tr_u.uid)
	eq("no equip in combat", p.items.size(), 1)
	Game.phase = "planning"
	Game.equip(0, tr_u.uid)
	eq("equip in planning", p.items.size(), 0)
	# 조커 합성 대체
	Game._add_unit(p, "goblin_archer")
	Game._add_unit(p, Defs.WILD_ID)
	var jk = p.bench.filter(func(u): return u != null and u.def == Defs.WILD_ID)[0]
	var ar = p.bench.filter(func(u): return u != null and u.def == "goblin_archer")[0]
	eq("joker cannot copy troll (cost)", Game.joker_sub_error(p, jk.uid, tr_u.uid), "MSG_JOKER_COST" if Defs.unit("troll").cost > 3 else "")
	Game.phase = "combat"
	eq("joker no combat", Game.joker_sub_error(p, jk.uid, ar.uid), "MSG_JOKER_NO_COMBAT")
	Game.phase = "planning"
	var pa: int = Game.pool["goblin_archer"]
	var pw: int = Game.pool[Defs.WILD_ID]
	Game.joker_sub(jk.uid, ar.uid, p)
	var arch: Array = p.bench.filter(func(u): return u != null and u.def == "goblin_archer")
	eq("joker → merged ★2", arch.size() == 1 and int(arch[0].star) == 2, true)
	eq("no joker left", p.bench.any(func(u): return u != null and u.def == Defs.WILD_ID), false)
	eq("pool: archer -1, joker +1", [Game.pool["goblin_archer"] - pa, Game.pool[Defs.WILD_ID] - pw], [-1, 1])
	# 보드 위 조커는 안 됨
	Game._add_unit(p, Defs.WILD_ID)
	var jk2 = p.bench.filter(func(u): return u != null and u.def == Defs.WILD_ID)[0]
	p.bench[p.bench.find(jk2)] = null
	p.board.append({"unit": jk2, "hex": Vector2i(3, 0)})
	eq("joker on board allowed", Game.joker_sub_error(p, jk2.uid, arch[0].uid), "")
	var hx = p.board[p.board.size() - 1].hex
	Game.joker_sub(jk2.uid, arch[0].uid, p)
	var on_hex: Array = p.board.filter(func(b): return b.hex == hx)
	eq("board joker → archer on same hex", on_hex.size() == 1 and on_hex[0].unit.def == "goblin_archer", true)
	# 공용 풀에 카드가 모자라도 대체는 된다: 모자란 몫은 jk_debt 로 남고, 팔 때 풀이 원래 수보다 늘지 않는다
	var jk3 := Game.make_unit(Defs.WILD_ID, 2)
	var sl := Game.make_unit("slime")
	p.bench[0] = jk3
	p.bench[1] = sl
	var ps0: int = Game.pool["slime"]
	Game.pool["slime"] = 1
	eq("joker ok with short pool", Game.joker_sub_error(p, jk3.uid, sl.uid), "")
	Game.joker_sub(jk3.uid, sl.uid, p)
	var sl2: Array = p.bench.filter(func(u): return u != null and u.def == "slime" and int(u.star) == 2)
	eq("short pool: slime ★2 with debt 1, pool 0", [sl2.size(), int(sl2[0].get("jk_debt", 0)) if not sl2.is_empty() else -1, Game.pool["slime"]], [1, 1, 0])
	if not sl2.is_empty():
		Game._return_unit(sl2[0])
		eq("sell returns only real copies", Game.pool["slime"], 1)
		p.bench[p.bench.find(sl2[0])] = null
	Game.pool["slime"] = ps0
	# 대체 고르기 흐름(p = 내 판): 못 바꾸는 유닛을 누르면 고르기 유지, 빈 곳 = 취소 후 조커 정보창 복귀, 바꾸면 정보창 닫힘
	var ph0: String = Game.phase
	Game.phase = "planning"
	var jk4 := Game.make_unit(Defs.WILD_ID)
	var big := Game.make_unit("troll")
	var gob := Game.make_unit("goblin")
	for i in p.bench.size():
		p.bench[i] = null
	p.bench[0] = jk4
	p.bench[1] = big
	p.bench[2] = gob
	Game.select(jk4.uid)
	Game.start_joker_pick(jk4.uid)
	if Defs.unit("troll").cost > Defs.JOKER_SUB_MAX_COST:
		Game.select(big.uid)
		eq("bad target keeps picking", Game.joker_pick, jk4.uid)
	Game.select("")
	eq("cancel → joker info back", [Game.joker_pick, Game.selected], ["", jk4.uid])
	Game.start_joker_pick(jk4.uid)
	Game.select(gob.uid)
	eq("apply → info closed, joker gone", [Game.joker_pick, Game.selected, p.bench.any(func(u): return u != null and u.def == Defs.WILD_ID)], ["", "", false])
	Game.phase = ph0
	# 대기석이 꽉 차도, 사자마자 합성되면 살 수 있음
	var fillers := ["goblin", "slime", "orc_kid", "skink", "spider", "troll", "sand_snake", "wolf_rider", "turtle", "lizardman"]
	for i in p.bench.size():
		p.bench[i] = Game.make_unit(fillers[i % fillers.size()])
	p.board = p.board.filter(func(b): return b.unit.def != "spider")
	var sp_slot: int = p.bench.find(p.bench.filter(func(u): return u.def == "spider")[0])
	var keep_uids: Array = []
	for u in p.bench:
		if u.def != "spider": keep_uids.append([p.bench.find(u), u.uid])
	p.gold = 50
	p.shop = ["spider", "basilisk", null, null, null]
	Game.buy(0, p)
	var sp: Array = p.bench.filter(func(u): return u != null and u.def == "spider")
	eq("full bench: buy merges", [sp.size(), int(sp[0].star) if sp.size() > 0 else 0, p.bench.size(), p.shop[0]], [1, 2, Defs.BENCH_SIZE, null])
	eq("full bench: merged unit keeps its slot", p.bench[sp_slot] != null and p.bench[sp_slot].def == "spider", true)
	eq("full bench: other slots unchanged", keep_uids.all(func(e): return p.bench[e[0]] != null and p.bench[e[0]].uid == e[1]), true)
	var g1: int = p.gold
	Game.buy(1, p)
	eq("full bench: non-merging buy refused", [p.gold, p.shop[1]], [g1, "basilisk"])
	Game.phase = "intro"
	_test_season2()
	_test_season3()
	get_tree().quit(1 if fail else 0)

## 시즌 2: 빈칸 조커 족보 + 전설·이레 데이터·모델·전투
func _test_season2() -> void:
	eq("gap can't pair", hand(["8S", "8H", "GW"]), "ONE_PAIR")
	eq("gap alone high", hand(["8S", "GW"]), "HIGH_CARD")
	eq("gap fills royal", hand(["10D", "JD", "QD", "KD", "GW"]), "ROYAL_FLUSH")
	eq("gap fills legends straight", hand(["JS", "QD", "KC", "AH", "GW"]), "STRAIGHT")
	eq("two gaps no trips", hand(["5S", "5H", "GW", "GW"]), "ONE_PAIR")
	eq("wild + gap", hand(["6S", "6H", "WW", "GW", "2C"]), "THREE_KIND")
	eq("gap flush", hand(["2H", "7H", "9H", "JH", "GW"]), "FLUSH")
	Defs.set_season2(true)
	eq("s2 unit count", [Defs.units.size(), Defs.all_units.size()], [44, 46])
	eq("s2 legend costs", Defs.LEGEND_IDS.map(func(id): return Defs.unit(id).cost), [4, 4, 5, 5])
	eq("s2 legend pool", Defs.LEGEND_IDS.map(func(id): return Defs.pool_size(Defs.unit(id))), [6, 6, 4, 4])
	eq("s2 normal pool", Defs.pool_size(Defs.unit("troll")), 8)
	eq("s2 legend ranges", Defs.LEGEND_IDS.map(func(id): return Defs.unit(id).range), [1, 3, 2, 2])
	eq("s2 story chapters", Story.chapters().size(), 8)
	var s2ids: Array = Story.S2_CHAPTERS[0].stages.map(func(st): return st.id)
	eq("s2 story stages", s2ids, ["c7s1", "c7s2", "c7s3", "c7s4", "c7s5"])
	eq("s2 story next", Story.next_stage("c6s1"), "c7s1")
	for st in Story.S2_CHAPTERS[0].stages:
		for sq in st.squad:
			eq("s2 squad unit " + sq, Defs.unit_map.has(sq.split("*")[0]), true)
		for r in st.rounds:
			for e in r.get("enemy", []):
				eq("s2 enemy unit " + e, Defs.unit_map.has(e.split("*")[0]), true)
		for sc in [st.talk_pre, st.talk_post]:
			var who: Array = Story.TALK.get(sc, [])
			eq("s2 talk " + sc, who.size() > 0, true)
			for i in who.size():
				eq("s2 talk text %s %d" % [sc, i + 1], TranslationServer.translate("ST_%s_%d" % [sc, i + 1]) != "ST_%s_%d" % [sc, i + 1], true)
	# 조형만 확인(머티리얼·메시는 만들지 않음: 헤드리스 종료 시 렌더 자원 정리 문제를 피함). 실제 모습은 legend_sheet·shots 로 본다
	for id in Defs.LEGEND_IDS + [Defs.IRRY_ID]:
		var b := Chibi.new()
		var root := b.begin(id)
		var h := LegendModels.sculpt(b, root, id)
		var nv := 0
		for g in b._surfaces:
			nv += b._surfaces[g].v.size()
		eq("s2 model " + id, h > 0.5 and nv > 1000, true)
		b.root.free()
	var pl := func(ids: Array, row := 0) -> Array:
		var out: Array = []
		for i in ids.size():
			out.append({"unit": {"uid": "s%d_%d" % [row, i], "def": ids[i], "star": 2, "items": []}, "hex": Vector2i(i, row)})
		return out
	var five: Array = Defs.LEGEND_IDS + [Defs.IRRY_ID]
	eq("s2 no legend trait", Synergy.compute_traits(pl.call(five)).any(func(t): return t.id == "legend"), false)
	eq("s2 five = straight", Synergy.compute_hand(pl.call(five)).type, "STRAIGHT")
	var foes: Array = pl.call(["orc_lord", "hydra", "troll", "sand_golem", "goblin_lord"], 1)
	var c := Combat.create({"placed": pl.call(five)}, {"placed": foes}, 7)
	eq("s2 reunion event", c.events.any(func(e): return e.type == "reunion"), true)
	c.run_to_end()
	var kinds := {}
	for e in c.events:
		if e.type == "cast": kinds[e.kind] = true
	eq("s2 combat ends", c.over, true)
	print("s2 cast kinds: ", kinds.keys(), " winner ", c.winner)
	# 하나 부활: 혼자 세워 놓고 강한 적에게 맞게
	var c2 := Combat.create({"placed": pl.call(["hana"])}, {"placed": pl.call(["orc_lord", "lizard_king", "goblin_lord"], 1)}, 3)
	c2.run_to_end()
	eq("s2 hana rebirth once", c2.events.filter(func(e): return e.type == "revive" and e.get("why", "") == "rebirth").size(), 1)
	# 아지랑이: 걸린 적은 평타 절반이 빗나감
	var c3 := Combat.create({"placed": pl.call(["mirage"])}, {"placed": pl.call(["goblin"], 1)}, 5)
	var gob: Combat.Fighter = c3.fighters[1]
	Combat.add_status(gob, "dazzle", 99.0)
	var miss := 0
	for k in 200:
		var before := c3.events.size()
		c3._basic_attack(gob, c3.fighters[0])
		if c3.events.slice(before).any(func(e): return e.type == "miss"): miss += 1
		c3.fighters[0].hp = c3.fighters[0].max_hp
	eq("s2 dazzle ~half miss", miss > 70 and miss < 130, true)
	Defs.set_season2(false)
	eq("s1 story chapters", [Story.chapters().size(), Story.all_ids().size()], [7, 24])
	eq("s2 off count", Defs.units.size(), 40)

## 시즌 3: 용암 지대 8마리 + '단조' 시너지 + 풀무·조폐 스킬
func _test_season3() -> void:
	eq("s3 off by default", [Defs.season3, Defs.units.size(), Defs.TRAITS.any(func(t): return t.id == "lava")], [false, 40, false])
	Defs.set_season3(true)
	var lava: Array = Defs.units.filter(func(d): return d.sector == "lava")
	eq("s3 lava count", lava.size(), 8)
	eq("s3 lava ranks", lava.map(func(d): return "%s%d" % [d.suit, d.rank]), ["C3", "D4", "H6", "S7", "H8", "S9", "C12", "D14"])
	eq("s3 lava costs", lava.map(func(d): return d.cost), [1, 1, 2, 2, 3, 3, 4, 5])
	eq("s3 lava trait listed", Defs.TRAITS.filter(func(t): return t.id == "lava").size(), 1)
	eq("s3 lands", Defs.lands().has("lava"), true)
	for d in lava:
		eq("s3 name " + d.id, tr("UNIT_" + d.id) != "UNIT_" + d.id, true)
		eq("s3 skill " + d.id, tr("UNIT_" + d.id + "_SKILL") != "UNIT_" + d.id + "_SKILL", true)
		eq("s3 fx " + d.id, SkillFx.STYLES.has(d.id) and (SkillFx.STYLES[d.id] as Array).size() == 3, true)
		var b := Chibi.new()
		var root := b.begin(d.id)
		var h := LavaModels.sculpt(b, root, d.id, int(d.model.get("pal", 1)))
		eq("s3 model " + d.id, h > 0.4, true)
		b.root.free()
	eq("s3 soot keeps ember palette", Defs.unit("soot_puff").model.pal, 0)
	var pl := func(ids: Array, row := 0, star := 2) -> Array:
		var out: Array = []
		for i in ids.size():
			out.append({"unit": {"uid": "l%d_%d" % [row, i], "def": ids[i], "star": star, "items": []}, "hex": Vector2i(i, row)})
		return out
	var four: Array = ["ember_newt", "anvil_tortoise", "cinder_fox", "crucible"]
	eq("s3 lava trait lv2", Synergy.trait_level(Synergy.compute_traits(pl.call(four)), "lava"), 2)
	# 단조: 처음 체력 절반 아래로 내려가면 딱 한 번, 방어력이 오른 만큼 덜 아프다
	var c := Combat.create({"placed": pl.call(four)}, {"placed": pl.call(["goblin"], 1)}, 11)
	var tort: Combat.Fighter = c.fighters[1]
	eq("s3 temper value", is_equal_approx(tort.temper, Defs.TRAIT_VALUES.lava.temper[2]), true)
	var hit_cold := c.deal_damage(c.fighters[4], tort, 100.0, false)
	tort.hp = tort.max_hp * 0.52
	c.deal_damage(c.fighters[4], tort, tort.max_hp * 0.05, false)
	eq("s3 temper fires", [tort.has_status("temper"), c.events.filter(func(e): return e.type == "temper").size()], [true, 1])
	var hit_hot := c.deal_damage(c.fighters[4], tort, 100.0, false)
	eq("s3 temper softens hits", hit_hot < hit_cold, true)
	tort.hp = tort.max_hp * 0.3
	c.deal_damage(c.fighters[4], tort, 10.0, false)
	eq("s3 temper once", c.events.filter(func(e): return e.type == "temper").size(), 1)
	eq("s3 temper speeds up", Combat.current_as(tort) > tort.base_as, true)
	# 풀무: 자기와 곁의 아군 회복
	var c2 := Combat.create({"placed": pl.call(["bellows_toad", "ember_newt", "soot_puff"])}, {"placed": pl.call(["goblin"], 1)}, 3)
	for f in c2.fighters:
		f.hp = f.max_hp * 0.4
	c2._cast(c2.fighters[0])
	eq("s3 bellows heals self+near", [c2.fighters[0].hp > c2.fighters[0].max_hp * 0.4, c2.fighters[1].hp > c2.fighters[1].max_hp * 0.4], [true, true])
	# 조폐 망치: 쓰러뜨리면 칩 하나
	var c3 := Combat.create({"placed": pl.call(["forge_master"])}, {"placed": pl.call(["goblin"], 1, 1)}, 5)
	c3.fighters[1].hp = 5.0
	c3.fighters[0].target = c3.fighters[1].id
	c3._cast(c3.fighters[0])
	eq("s3 mint chip", [c3.fighters[1].alive, c3.gold_team[0], c3.gold_earned], [false, 1, 1])
	var c4 := Combat.create({"placed": pl.call(["forge_master"])}, {"placed": pl.call(["troll"], 1, 3)}, 5)
	c4.fighters[0].target = c4.fighters[1].id
	c4._cast(c4.fighters[0])
	eq("s3 mint stun when alive", [c4.fighters[1].has_status("stun"), c4.gold_team[0]], [true, 0])
	# 용암 게 도약: 화상도 건다
	var c5 := Combat.create({"placed": pl.call(["magma_crab"])}, {"placed": pl.call(["troll"], 1, 3)}, 5)
	c5._cast(c5.fighters[0])
	eq("s3 crab leap burns", c5.fighters[1].has_status("burn"), true)
	var full := Combat.create({"placed": pl.call(lava.map(func(d): return d.id).slice(0, 7))}, {"placed": pl.call(["orc_lord", "hydra", "troll", "sand_golem", "goblin_lord"], 1)}, 9).run_to_end()
	eq("s3 combat ends", full.over, true)
	# 시즌 3 원정(8장): 시즌 2 원정을 거친 뒤라 2·3 이 모두 켜져야 열린다
	eq("s3 story needs s2", Story.chapters().size(), 7)
	Defs.set_season2(true)
	eq("s3 story chapters", Story.chapters().size(), 9)
	var s3ids: Array = Story.S3_CHAPTERS[0].stages.map(func(st): return st.id)
	eq("s3 story stages", s3ids, ["c8s1", "c8s2", "c8s3", "c8s4", "c8s5"])
	eq("s3 story next", Story.next_stage("c7s5"), "c8s1")
	eq("s3 story sector", Story.chapter(8).sector, "lava")
	var lava_unlocks: Array = []
	for st in Story.S3_CHAPTERS[0].stages:
		lava_unlocks.append_array(st.get("unlock", []))
		eq("s3 stage text " + st.id, [tr("STG_" + st.id) != "STG_" + st.id, tr("STG_" + st.id + "_DESC") != "STG_" + st.id + "_DESC", tr("STG_" + st.id + "_HINT") != "STG_" + st.id + "_HINT"], [true, true, true])
		for sq in st.squad:
			eq("s3 squad unit " + sq, Defs.unit_map.has(sq.split("*")[0]), true)
		for r in st.rounds:
			for e in r.get("enemy", []):
				eq("s3 enemy unit " + e, Defs.unit_map.has(e.split("*")[0]), true)
		for sc in [st.talk_pre, st.talk_post]:
			var who: Array = Story.TALK.get(sc, [])
			eq("s3 talk " + sc, who.size() > 0, true)
			for i in who.size():
				eq("s3 talk text %s %d" % [sc, i + 1], TranslationServer.translate("ST_%s_%d" % [sc, i + 1]) != "ST_%s_%d" % [sc, i + 1], true)
	lava_unlocks.sort()
	var lava_ids: Array = lava.map(func(d): return d.id)
	lava_ids.sort()
	eq("s3 story unlocks all lava", lava_unlocks, lava_ids)
	eq("s3 chapter text", [tr("CH_8_TITLE") != "CH_8_TITLE", tr("STORY_S3_ENDING") != "STORY_S3_ENDING", tr("BOSS_RULE_HOT_ANVIL") != "BOSS_RULE_HOT_ANVIL"], [true, true, true])
	eq("s3 board palette", Defs.board_palette("lava").plate, "#9a7268")
	# 살라 보스: 스토리 전용(아레나 보스 배정은 그대로), 규칙 '달아오른 모루'
	var sala := Story.boss_def({"boss": "forge_master"})
	eq("s3 sala boss", [sala.get("rule", ""), sala.get("sector", "")], ["HOT_ANVIL", "lava"])
	eq("s3 arena bosses untouched", [Defs.BOSSES.size(), Defs.boss_for_stage(9).unit], [5, "lizard_king"])
	var trolls: Array = pl.call(["troll", "troll", "troll"], 0, 3)
	var cb := Combat.create({"placed": trolls}, {"placed": pl.call(["forge_master"], 1, 1), "boss": sala}, 4)
	eq("s3 hot anvil on", [cb.hot_anvil, cb.fighters[3].is_boss], [true, true])
	for k in 10:
		cb.step()
	eq("s3 hot anvil waits", cb.events.any(func(e): return e.type == "anvil"), false)
	cb.anvil_t = Combat.HOT_ANVIL_EVERY - 0.01 # 8초 뒤로 건너뛰기
	cb.step()
	var anv: Array = cb.events.filter(func(e): return e.type == "anvil")
	eq("s3 hot anvil fires", anv.size(), 1)
	if anv.size() > 0:
		var burned: Combat.Fighter = cb.by_id(anv[0].dst)
		eq("s3 hot anvil burns my side", [burned.team, burned.has_status("burn") or not burned.alive], [0, true])
	var cn := Combat.create({"placed": pl.call(["troll"], 0, 3)}, {"placed": pl.call(["forge_master"], 1, 1)}, 4)
	eq("s3 no anvil without rule", cn.hot_anvil, false)
	Defs.set_season2(false)
	Defs.set_season3(false)
	eq("s3 off again", [Defs.units.size(), Defs.TRAITS.any(func(t): return t.id == "lava")], [40, false])
