# 개발용: 스토리 스테이지 난이도 점검. 실행: godot --headless res://scenes/story_sim.tscn -- [--only=c1s1] [--n=30]
#  퍼즐·이벤트·최종전: 출전 조합을 모두 시도(자동 배치) → 조합별 승률. 최고 승률·목표 달성 조합 승률·이기는 조합 비율.
#  짧은 런·보스전: 봇이 상점에서 사고 배치해 끝까지 진행 → 클리어율·평균 별.
extends Node

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.split("=", true, 1)[1]
	return d

func _ready() -> void:
	var only := _arg("only", "")
	var n := int(_arg("n", "24"))
	Defs.set_season2(true)
	Defs.set_season3(true)
	Story._ensure()
	for id in Story.all_ids():
		var s: Dictionary = Story.stage(id)
		if only == "" or id.begins_with(only):
			if Story.is_battle_only(s):
				_puzzle(id, s, n)
			else:
				_run(id, s, n)
		Story.unlock(s.get("unlock", [])) # 앞 스테이지 보상까지 열린 상태로 다음 스테이지를 시험
	get_tree().quit()

static func _combos(arr: Array, k: int) -> Array:
	if k == 0:
		return [[]]
	if arr.size() < k:
		return []
	var out: Array = []
	var head = arr[0]
	for c in _combos(arr.slice(1), k - 1):
		out.append([head] + c)
	out.append_array(_combos(arr.slice(1), k))
	return out

func _puzzle(id: String, s: Dictionary, n: int) -> void:
	var k: int = mini(int(s.level), s.squad.size())
	var r: Dictionary = s.rounds[0]
	var best := 0.0
	var best_c := []
	var wins := 0
	var total := 0
	var goal_best := [0.0, 0.0]
	for combo in _combos(s.squad, k):
		var p := {"board": [], "augments": [], "overload": 0}
		for spec in combo:
			var u := Story.squad_unit(spec)
			var hx = Game._free_hex(p, Game._is_front(u.def))
			p.board.append({"unit": u, "hex": hx})
		var boss := Story.boss_def(r)
		var w := 0
		var gm := [0, 0]
		for i in n:
			var enemy := Story.enemy_board(r)
			var es := {"placed": enemy, "augments": [], "power": r.get("power", 1.0), "npc": Story.npc_share(s)}
			var c := Combat.create(Game.team_of(p, boss), es, 1000 + i * 7919).run_to_end()
			var defs: Array = []
			for b in p.board: defs.append(b.unit.def)
			var snap := {"hand": c.hands[0].type, "traits": Synergy.compute_traits(p.board), "units": defs}
			if c.winner == 0:
				w += 1
				for g in 2:
					if Story.goal_met(s.goals[g], snap, c, 0): gm[g] += 1
		var wr := float(w) / n
		total += 1
		if wr >= 0.5: wins += 1
		if wr > best:
			best = wr
			best_c = combo
		for g in 2:
			goal_best[g] = maxf(goal_best[g], float(gm[g]) / n)
	print("%s puzzle  combos=%d  winning(>=50%%)=%d (%.0f%%)  best=%.0f%% %s  goal2_best=%.0f%%  goal3_best=%.0f%%" % [id, total, wins, 100.0 * wins / total, best * 100, str(best_c), goal_best[0] * 100, goal_best[1] * 100])

func _run(id: String, s: Dictionary, n: int) -> void:
	var bps := _arg("bp", "")
	var mcs := _arg("mc", "")
	if bps != "" and s.kind == "boss":
		for bp in bps.split(","):
			for mc in (mcs if mcs != "" else "9").split(","):
				_run_one(id, s, n, float(bp), int(mc))
		return
	_run_one(id, s, n, -1.0, -1)

func _run_one(id: String, s: Dictionary, n: int, bp: float, mc: int) -> void:
	var clears := 0
	var star_sum := 0
	var lost_at := {}
	for i in n:
		Game.start_story(id)
		Game.talking = false
		if bp > 0.0:
			var sp: Dictionary = Game.story.spec.duplicate(true)
			sp.rounds[-1]["power"] = bp
			sp.rounds[-1]["minions"] = mc
			Game.story.spec = sp
		var guard := 0
		while Game.story.result.is_empty() and guard < 20:
			guard += 1
			var p := Game.me()
			Game._bot_turn(p)
			Game.start_combat()
			Game.combat.run_to_end()
			if Game.combat.winner != 0:
				lost_at[Game.story.round] = lost_at.get(Game.story.round, 0) + 1
			Game.end_combat()
			Game.talking = false
		var res: Dictionary = Game.story.result
		if res.cleared:
			clears += 1
			star_sum += res.stars
	if bp > 0.0:
		print("  bp=%.2f mc=%d" % [bp, mc])
	print("%s %s  clear=%.0f%%  avg_stars(clears)=%.2f  losses_by_round=%s" % [id, s.kind, 100.0 * clears / n, float(star_sum) / maxi(1, clears), str(lost_at)])
