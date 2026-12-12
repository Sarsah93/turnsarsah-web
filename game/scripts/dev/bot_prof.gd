extends Node
func _ready() -> void:
	Records.save_enabled = false
	Game.run_save_enabled = false
	Game.new_game(42, "classic")
	var rng := Rng.new(5)
	var units: Array = []
	for i in 16:
		var d: Dictionary = Defs.units[rng.randi_below(Defs.units.size())]
		units.append({"uid": "x%d" % i, "def": d.id, "star": 1 + rng.randi_below(2), "items": []})
	var t := Time.get_ticks_usec()
	for k in 200:
		BotBrain.board_score(units.slice(0, 8), [])
	print("board_score %.3fms" % ((Time.get_ticks_usec() - t) / 200000.0))
	t = Time.get_ticks_usec()
	var placed: Array = units.slice(0, 8).map(func(u): return {"unit": u, "hex": Vector2i.ZERO})
	for k in 200:
		Synergy.compute_traits(placed)
	print("traits %.3fms" % ((Time.get_ticks_usec() - t) / 200000.0))
	t = Time.get_ticks_usec()
	for k in 200:
		BotBrain.fast_hand(units.slice(0, 8), false)
	print("fast_hand %.3fms" % ((Time.get_ticks_usec() - t) / 200000.0))
	t = Time.get_ticks_usec()
	for k in 10:
		BotBrain.choose_board(units, 8, [])
	print("choose_board %.2fms" % ((Time.get_ticks_usec() - t) / 10000.0))
	t = Time.get_ticks_usec()
	BotBrain.counter_side({"augments": [], "overload": 0, "ai": {}}, units.slice(0, 8), BotBrain.place_smart(units.slice(8, 16), 0), 3)
	print("counter_side %.2fms" % ((Time.get_ticks_usec() - t) / 1000.0))
	# 실제 판 중간의 봇 한 턴 (난이도별)
	for d in BotBrain.DIFFS:
		var tot := 0.0
		var n := 0
		for g in 3:
			Game.new_game(900 + g, "classic")
			for q in Game.players: q.ai = {"diff": d, "style": "flex", "side": 0}
			for r in 14:
				if Game.phase == "draft":
					Game.pick_draft(0); Game.advance(2.0); continue
				if Game.phase == "augment":
					Game.choose_augment(Game.augment_choices[0]); continue
				if Game.phase != "planning": break
				for q in Game.players:
					if q.alive and not q.human:
						var a := Time.get_ticks_usec()
						Game._bot_turn(q)
						tot += (Time.get_ticks_usec() - a) / 1000.0
						n += 1
				Game.start_combat()
				if Game.combat != null:
					Game.combat.run_to_end(); Game.end_combat()
		print("bot_turn %-10s avg %.2fms (n=%d)" % [d, tot / maxi(1, n), n])
	get_tree().quit()
