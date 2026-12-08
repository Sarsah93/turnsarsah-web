# 개발용: 밸런스 실험. 실행: godot --headless --path . res://scenes/econ_sim.tscn -- [옵션]
#   --mode=curve : 코스트·별 조합별 전투력 곡선 (보드 6칸 무작위 유닛끼리 리그전)
#   --mode=game  : 8인 풀게임을 n판 자동 진행 → 스테이지별 평균 별·코스트, 보스/크립 승률
# 공통 옵션: --merge=2 --cm=1,1.15,1.32,1.55,1.8 --sm=1,1.8,3.2 --scm=1,1,1,1,1 --ssm=1,1.6,2.6 --n=…
extends Node

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.split("=", true, 1)[1]
	return d

func _floats(s: String) -> Array:
	var out: Array = []
	for x in s.split(","):
		out.append(float(x))
	return out

func _ready() -> void:
	Defs.MERGE_COPIES = int(_arg("merge", str(Defs.MERGE_COPIES)))
	if _arg("cm", "") != "": Defs.COST_MULT = [1.0] + _floats(_arg("cm", ""))
	if _arg("scm", "") != "": Defs.SPELL_COST_MULT = [1.0] + _floats(_arg("scm", ""))
	if _arg("sm", "") != "":
		var v := _floats(_arg("sm", ""))
		Defs.STAR_MULT = {1: v[0], 2: v[1], 3: v[2]}
	if _arg("ssm", "") != "":
		var v := _floats(_arg("ssm", ""))
		Defs.SPELL_STAR_MULT = {1: v[0], 2: v[1], 3: v[2]}
	if _arg("bp", "") != "":
		var bp := _floats(_arg("bp", ""))
		for i in mini(bp.size(), Defs.BOSSES.size()):
			Defs.BOSSES[i].power = bp[i]
	Defs.rebuild_units()
	if _arg("mode", "curve") == "curve":
		_curve()
	else:
		_games()
	get_tree().quit()

# ───────── 전투력 곡선 ─────────
var _uid := 0
func _u(def_id: String, star: int) -> Dictionary:
	_uid += 1
	return {"uid": "e%d" % _uid, "def": def_id, "star": star, "items": []}

func _team(rng: Rng, cost: int, star: int, size: int) -> Array:
	var pool: Array = Defs.units.filter(func(d): return d.cost == cost)
	var bench: Array = []
	for k in size:
		bench.append(_u(pool[rng.randi_below(pool.size())].id, star))
	var p := {"board": [], "bench": bench, "level": size, "items": [], "favor_suit": "", "favor_sector": ""}
	Game._bot_arrange(p)
	return p.board

func _curve() -> void:
	var cfgs := [[1, 1], [2, 1], [3, 1], [4, 1], [5, 1], [1, 2], [2, 2], [3, 2], [4, 2], [1, 3], [2, 3]]
	var n := int(_arg("n", "40"))
	var size := int(_arg("size", "6"))
	var rng := Rng.new(777)
	var score := {}
	for c in cfgs: score[str(c)] = 0.0
	for i in cfgs.size():
		for j in range(i + 1, cfgs.size()):
			var w := 0.0
			for g in n:
				var a := _team(rng, cfgs[i][0], cfgs[i][1], size)
				var b := _team(rng, cfgs[j][0], cfgs[j][1], size)
				var r := Combat.create({"placed": a, "augments": []}, {"placed": b, "augments": []}, 9000 + g).run_to_end()
				w += 1.0 if r.winner == 0 else (0.5 if r.winner == -1 else 0.0)
			score[str(cfgs[i])] += w / n
			score[str(cfgs[j])] += 1.0 - w / n
	var copies: int = Defs.MERGE_COPIES
	print("CURVE merge=%d cm=%s sm=%s scm=%s" % [copies, Defs.COST_MULT, Defs.STAR_MULT.values(), Defs.SPELL_COST_MULT])
	for c in cfgs:
		var gold := int(c[0] * pow(copies, c[1] - 1))
		print("  cost%d %s  gold=%2d  avgwin=%5.1f%%" % [c[0], "★".repeat(c[1]), gold, score[str(c)] / (cfgs.size() - 1) * 100.0])

# ───────── 풀게임 ─────────
func _games() -> void:
	var n := int(_arg("n", "20"))
	var st := {} # stage → {stars, cost, units, boss_w, boss_n, creep_w, creep_n}
	var last_stage := 0.0
	for gi in n:
		Game.new_game(5000 + gi)
		var guard := 0
		while Game.screen == "game" and guard < 160:
			guard += 1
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
					var me := Game.me()
					Game._bot_turn(me)
					var k := Game.stage
					if not st.has(k): st[k] = {"stars": 0.0, "cost": 0.0, "units": 0, "boss_w": 0, "boss_n": 0, "creep_w": 0, "creep_n": 0, "s3": 0}
					var e: Dictionary = st[k]
					for p in Game.players:
						if not p.alive: continue
						for b in p.board:
							e.stars += b.unit.star
							e.cost += Defs.unit(b.unit.def).cost
							e.units += 1
							if b.unit.star == 3: e.s3 += 1
						if Game.info.kind == "boss":
							var bs: Dictionary = Defs.boss_for_stage(Game.stage)
							var r := Combat.create(Game.team_of(p, bs), {"placed": Game.boss_board(bs), "augments": [], "boss": bs}, 31 + gi).run_to_end()
							e.boss_n += 1
							if r.winner == 0: e.boss_w += 1
						elif Game.info.kind != "pvp":
							var r2 := Combat.create(Game.team_of(p), {"placed": Game.creep_board(Game.info.round), "augments": [], "creep": true}, 31 + gi).run_to_end()
							e.creep_n += 1
							if r2.winner == 0: e.creep_w += 1
					Game.start_combat()
					Game.combat.run_to_end()
					Game.end_combat()
				_:
					Game.advance(2.0)
		last_stage += Game.stage
	print("avg final stage %.2f" % (last_stage / float(n)))
	print("GAMES n=%d merge=%d cm=%s sm=%s" % [n, Defs.MERGE_COPIES, Defs.COST_MULT, Defs.STAR_MULT.values()])
	var ks := st.keys()
	ks.sort()
	for k in ks:
		var e: Dictionary = st[k]
		var u := maxi(1, e.units)
		var line := "  stage %d  avg★=%.2f  3★=%4.1f%%  avgCost=%.2f" % [k, e.stars / u, 100.0 * e.s3 / u, e.cost / u]
		if e.boss_n > 0: line += "  boss win=%4.1f%%" % (100.0 * e.boss_w / e.boss_n)
		if e.creep_n > 0: line += "  creep win=%4.1f%%" % (100.0 * e.creep_w / e.creep_n)
		print(line)
