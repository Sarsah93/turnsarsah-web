# 엔드리스 딜 곡선 맞추기: 봇이 혼자 끝없는 판을 돌았을 때 어디까지 가는지.
# godot --headless --path . res://scenes/endless_sim.tscn -- --n=40
extends Node

var n := 40

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
	Records.save_enabled = false
	Settings.values["tutorial_done"] = true
	var reached: Array = []
	var deaths := {}
	for k in n:
		var r := run(1000 + k)
		reached.append(r.stage * 100 + r.round)
		for s in r.losses:
			deaths[s] = int(deaths.get(s, 0)) + 1
	reached.sort()
	var stages: Array = reached.map(func(v): return v / 100)
	var avg := 0.0
	for s in stages:
		avg += s
	avg /= float(stages.size())
	print("ENDLESS n=%d avg final stage %.2f  median %d  p10 %d  p90 %d  max %s" % [n, avg, stages[n / 2], stages[n / 10], stages[n * 9 / 10], Game.endless_label(reached[-1])])
	var hist := {}
	for s in stages:
		hist[s] = int(hist.get(s, 0)) + 1
	var keys := hist.keys()
	keys.sort()
	print("final stage histogram: ", ", ".join(keys.map(func(s): return "%d:%d" % [s, hist[s]])))
	var dk := deaths.keys()
	dk.sort_custom(func(a, b): return int(a) < int(b) or (int(a) == int(b) and a < b))
	print("lives lost by stage: ", ", ".join(dk.map(func(s): return "%s:%d" % [s, deaths[s]])))
	get_tree().quit()

func run(sd: int) -> Dictionary:
	Game.new_game(sd, "endless")
	var losses: Array = []
	var guard := 0
	while Game.screen == "game" and guard < 3000:
		guard += 1
		var p := Game.me()
		match Game.phase:
			"draft":
				var best := 0
				for i in Game.draft.size():
					if Game._bot_value(p, Game.draft[i].def) > Game._bot_value(p, Game.draft[best].def):
						best = i
				Game.pick_draft(best)
				Game._finish_draft()
			"augment":
				Game.choose_augment(Game.augment_choices[0])
			"gift":
				var pref := ["merge", "augment", "life", "items", "cap", "gold", "rerolls"]
				var pick: String = Game.gift_choices[0]
				for g in pref:
					if g in Game.gift_choices:
						pick = g
						break
				Game.choose_gift(pick)
			"planning":
				Game._bot_turn(p)
				# 봇 목표 레벨은 9까지라 그 위는 남는 골드로 올린다
				while p.level < Game.max_level(p) and p.gold >= 30 + Defs.XP_COST and Game.stage >= 7:
					p.gold -= Defs.XP_COST
					Game._gain_xp(p, 4)
				Game._bot_arrange(p)
				var lives0 := Game.lives
				var st := "%d%s" % [Game.stage, Game.info.kind.substr(0, 1)]
				Game.start_combat()
				if Game.combat != null:
					Game.combat.run_to_end()
					Game.end_combat()
				if Game.lives < lives0:
					losses.append(st)
			_:
				break
	return {"stage": Game.stage, "round": Game.round, "losses": losses}
