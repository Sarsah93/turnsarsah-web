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
		var rank: int = {"J": 11, "Q": 12, "K": 13, "A": 14, "W": 0}.get(rs, int(rs) if rs.is_valid_int() else 0)
		arr.append({"uid": "c%d" % i, "rank": rank, "suit": suit})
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
	print("\nALL PASS" if fail == 0 else "\n%d FAILED" % fail)
	get_tree().quit(1 if fail else 0)
