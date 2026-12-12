# 봇 난이도 검증: 8자리에 쉬움·보통·어려움·악몽을 둘씩 앉혀 n판 돌리고 난이도별 평균 등수를 본다.
# 0번 자리(사람 자리)도 봇이 대신 둔다. 자리 치우침을 없애려고 판마다 난이도 자리를 돌린다.
# 실행: godot --headless --path . res://scenes/bot_sim.tscn -- --n=40 [--only=nightmare] [--variant=classic]
extends Node

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.split("=", true, 1)[1]
	return d

func _ready() -> void:
	Records.save_enabled = false
	Game.run_save_enabled = false
	Settings.values["tutorial_done"] = true
	# 실험용 머리 값 바꾸기: --set=nightmare.rolls=16;nightmare.streak=false;hard.levels=0,3,5,6,8,9,9,9,9
	for kv in _arg("set", "").split(";", false):
		var k: String = kv.get_slice("=", 0)
		var val: String = kv.get_slice("=", 1)
		var d: String = k.get_slice(".", 0)
		var key: String = k.get_slice(".", 1)
		var cur = BotBrain.BRAIN[d][key]
		if cur is bool: BotBrain.BRAIN[d][key] = val == "true"
		elif cur is Array: BotBrain.BRAIN[d][key] = Array(val.split(",")).map(func(x): return int(x))
		elif cur is float: BotBrain.BRAIN[d][key] = float(val)
		else: BotBrain.BRAIN[d][key] = int(val)
		print("set ", d, ".", key, " = ", BotBrain.BRAIN[d][key])
	var n := int(_arg("n", "40"))
	var only := _arg("only", "")
	var variant := _arg("variant", "classic")
	var seats := ["easy", "easy", "normal", "normal", "hard", "hard", "nightmare", "nightmare"]
	var sum := {}
	var cnt := {}
	var wins := {}
	var by_style := {}
	var turn_ms := 0.0
	var turns := 0
	var rounds := 0
	var fight_secs := 0.0   # 0번 자리 전투가 실제로 걸린 시간(게임 속 초, 속도 1 기준)
	var plan_secs := 0.0    # 그 라운드 준비 시간 제한 합
	var draft_n := 0
	var aug_n := 0
	var t0 := Time.get_ticks_msec()
	for g in n:
		Game.new_game(int(_arg("base", "7000")) + g, variant)
		for i in 8:
			var d: String = only if only != "" else seats[(i + g) % 8]
			var st: String = BotBrain.STYLES[(i * 3 + g) % BotBrain.STYLES.size()]
			Game.players[i].ai = {"diff": d, "style": st, "side": 0 if (i + g) % 2 == 0 else 6}
		var guard := 0
		while Game.screen == "game" and guard < 400:
			guard += 1
			var me := Game.me()
			match Game.phase:
				"draft":
					var best := -1
					for i in Game.draft.size():
						if Game.draft[i].taken_by == null and (best < 0 or BotBrain.value(me, Game.draft[i].def) > BotBrain.value(me, Game.draft[best].def)):
							best = i
					Game.pick_draft(best)
					Game.advance(2.0)
					draft_n += 1
				"augment":
					Game.choose_augment(BotBrain.pick_augment(me, Game.stage, Game.rng))
					aug_n += 1
				"planning":
					Game._bot_turn(me)
					plan_secs += Game.timer
					var a := Time.get_ticks_usec()
					Game.start_combat()
					turn_ms += (Time.get_ticks_usec() - a) / 1000.0
					turns += 1
					rounds += 1
					if Game.combat != null:
						Game.combat.run_to_end()
						fight_secs += Game.combat.time
						Game.end_combat()
				"set_over":
					Game.next_set()
				_:
					if Game.screen == "crown":
						Game.next_set()
					else:
						Game.advance(2.0)
			if Game.screen == "crown":
				Game.next_set()
		for p in Game.players:
			var d: String = p.ai.diff
			sum[d] = float(sum.get(d, 0.0)) + p.place
			cnt[d] = int(cnt.get(d, 0)) + 1
			if p.place == 1:
				wins[d] = int(wins.get(d, 0)) + 1
			var sk := "%s/%s" % [d, p.ai.style]
			if not by_style.has(sk): by_style[sk] = [0.0, 0]
			by_style[sk][0] += p.place
			by_style[sk][1] += 1
	print("BOTSIM n=%d variant=%s  %.1fs  avg rounds %.1f  start_combat avg %.1fms" % [n, variant, (Time.get_ticks_msec() - t0) / 1000.0, float(rounds) / n, turn_ms / maxi(1, turns)])
	# 판 길이 어림(사람이 하는 판): 라운드마다 준비(제한 시간의 절반~전부) + 전투(속도 x1) + 끝 연출 2.6초 + 라운드 띠 1.6초,
	# 셔플 게이트 약 12초, 증강 고르기 약 10초. 0번 자리가 탈락하면 판이 끝나므로 '내 판 길이'에 가깝다.
	var per := float(rounds) / n
	var fight := fight_secs / maxi(1, rounds)
	var plan := plan_secs / maxi(1, rounds)
	var extra := (draft_n * 12.0 + aug_n * 10.0) / n
	var lo := per * (plan * 0.5 + fight + 4.2) + extra
	var hi := per * (plan + fight + 4.2) + extra
	print("  LENGTH rounds/game %.1f  fight avg %.1fs  plan limit avg %.1fs  draft %.1f aug %.1f per game  →  %.1f–%.1f min" % [per, fight, plan, float(draft_n) / n, float(aug_n) / n, lo / 60.0, hi / 60.0])
	for d in BotBrain.DIFFS:
		if cnt.has(d):
			print("  %-10s avg place %.2f   wins %d/%d" % [d, sum[d] / cnt[d], int(wins.get(d, 0)), n])
	var ks := by_style.keys()
	ks.sort()
	for k in ks:
		print("    %-20s %.2f (%d)" % [k, by_style[k][0] / by_style[k][1], by_style[k][1]])
	get_tree().quit()
