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
	Defs.MERGE_GOLD = int(_arg("mgold", str(Defs.MERGE_GOLD)))
	Defs.JOKER_SUB_MAX_COST = int(_arg("jcost", str(Defs.JOKER_SUB_MAX_COST)))
	Defs.OWNED3_ODDS = float(_arg("o3", str(Defs.OWNED3_ODDS)))
	Combat.time_limit = float(_arg("limit", str(Combat.MAX_TIME)))
	Combat.tiebreak = _arg("tiebreak", "hp")
	Defs.rebuild_units()
	match _arg("mode", "curve"):
		"curve": _curve()
		"draw": _draw()
		"traits": _traits()
		"four": _four()
		_: _games()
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
	if _arg("cfgs", "") != "": # 예: 5x1,4x2,3x3,1x4,2x4
		cfgs = []
		for c in _arg("cfgs", "").split(","):
			cfgs.append([int(c.get_slice("x", 0)), int(c.get_slice("x", 1))])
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
var snaps: Array = []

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
					if not st.has(k): st[k] = {"stars": 0.0, "cost": 0.0, "units": 0, "boss_w": 0, "boss_n": 0, "creep_w": 0, "creep_n": 0, "s3": 0, "s4": 0}
					var e: Dictionary = st[k]
					for p in Game.players:
						if not p.alive: continue
						for b in p.board:
							e.stars += b.unit.star
							e.cost += Defs.unit(b.unit.def).cost
							e.units += 1
							if b.unit.star == 3: e.s3 += 1
							if b.unit.star == 4: e.s4 += 1
						if not p.board.is_empty() and Game.info.kind == "pvp":
							snaps.append({"stage": k, "setup": Game.team_of(p).duplicate(true)})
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
		var line := "  stage %d  avg★=%.2f  3★=%4.1f%%  4★=%4.1f%%  avgCost=%.2f" % [k, e.stars / u, 100.0 * e.s3 / u, 100.0 * e.s4 / u, e.cost / u]
		if e.boss_n > 0: line += "  boss win=%4.1f%%" % (100.0 * e.boss_w / e.boss_n)
		if e.creep_n > 0: line += "  creep win=%4.1f%%" % (100.0 * e.creep_w / e.creep_n)
		print(line)

# ───────── 무승부 규칙 비교: 실제 게임 보드끼리 같은 대진을 규칙별로 ─────────
func _draw() -> void:
	var ng := int(_arg("n", "20"))
	_games()
	var rng := Rng.new(99)
	var by_stage := {}
	for sn in snaps:
		if not by_stage.has(sn.stage): by_stage[sn.stage] = []
		by_stage[sn.stage].append(sn.setup)
	var pairs: Array = []
	for k in by_stage:
		var list: Array = by_stage[k]
		if list.size() < 2: continue
		for t in mini(300, list.size() * 2):
			var a: Dictionary = list[rng.randi_below(list.size())]
			var b: Dictionary = list[rng.randi_below(list.size())]
			if a != b: pairs.append([k, a, b])
	print("DRAW pairs=%d (from %d games)" % [pairs.size(), ng])
	var truth: Array = [] # 시간 제한 사실상 없음(120초)
	Combat.tiebreak = ""
	Combat.time_limit = 120.0
	var times: Array = []
	for i in pairs.size():
		var r := Combat.create(pairs[i][1], pairs[i][2], 500 + i).run_to_end()
		truth.append(r.winner)
		times.append(r.time)
	var st: Array = times.duplicate()
	st.sort()
	print("  natural combat length: median %.1fs  p75 %.1fs  p90 %.1fs  p97 %.1fs  max %.1fs" % [st[st.size() / 2], st[int(st.size() * 0.75)], st[int(st.size() * 0.9)], st[int(st.size() * 0.97)], st[st.size() - 1]])
	for v in [[32.0, ""], [40.0, ""], [45.0, ""], [60.0, ""], [32.0, "hp"], [45.0, "hp"]]:
		Combat.time_limit = v[0]
		Combat.tiebreak = v[1]
		var draws := 0
		var agree := 0
		var decided := 0
		for i in pairs.size():
			var r := Combat.create(pairs[i][1], pairs[i][2], 500 + i).run_to_end()
			if r.winner == -1: draws += 1
			elif truth[i] != -1:
				decided += 1
				if r.winner == truth[i]: agree += 1
		print("  limit %2ds %-9s draw %5.1f%%   (결정된 판 중 '끝까지 싸웠을 때'와 같은 승자 %5.1f%%)" % [int(v[0]), "hp판정" if v[1] == "hp" else "무승부", 100.0 * draws / pairs.size(), 100.0 * agree / maxi(1, decided)])
	# 스테이지별 무승부율(현행 규칙)
	Combat.time_limit = 32.0
	Combat.tiebreak = "hp"
	var line := "  현행(32초) 스테이지별 무승부:"
	var ks := by_stage.keys()
	ks.sort()
	for k in ks:
		var n := 0
		var d := 0
		for i in pairs.size():
			if pairs[i][0] != k: continue
			n += 1
			if times[i] >= 32.0 and truth[i] != -1 or truth[i] == -1: d += 1
		if n > 0: line += "  S%d %4.1f%%" % [k, 100.0 * d / n]
	print(line)

# ───────── 특성별 가치: 같은 보드에서 그 특성만 켜고/끄고 ─────────
func _traits() -> void:
	var n := int(_arg("n", "120"))
	var level := int(_arg("level", "7"))
	var rng := Rng.new(4242)
	var odds: Array = Defs.SHOP_ODDS[level]
	var rand_cost := func() -> int:
		var r := rng.next()
		for c in 5:
			if r < odds[c]: return c + 1
			r -= odds[c]
		return 1
	print("TRAITS level=%d n=%d  (승률 변화 = 그 특성을 켰을 때 - 껐을 때, 상대는 같은 분포의 무작위 보드)" % [level, n])
	for t in Defs.TRAITS:
		var id: String = t.id
		var has := func(d: Dictionary) -> bool: return d.suit == id or d.sector == id
		var pool_in: Array = Defs.units.filter(func(d): return has.call(d))
		var pool_out: Array = Defs.units.filter(func(d): return not has.call(d))
		var line := "  %-7s" % id
		for L in [2, 4, 6]:
			var on := 0.0
			var off := 0.0
			for g in n:
				var bench: Array = []
				for k in level:
					var pool: Array = pool_in if k < L else pool_out
					var c: int = rand_cost.call()
					var cand: Array = pool.filter(func(d): return d.cost == c)
					if cand.is_empty(): cand = pool
					bench.append(_u(cand[rng.randi_below(cand.size())].id, 2 if rng.next() < 0.5 else 1))
				var p := {"board": [], "bench": bench, "level": level, "items": [], "favor_suit": "", "favor_sector": ""}
				Game._bot_arrange(p)
				var ob: Array = []
				for k in level:
					var c2: int = rand_cost.call()
					var cand2: Array = Defs.units.filter(func(d): return d.cost == c2)
					ob.append(_u(cand2[rng.randi_below(cand2.size())].id, 2 if rng.next() < 0.5 else 1))
				var q := {"board": [], "bench": ob, "level": level, "items": [], "favor_suit": "", "favor_sector": ""}
				Game._bot_arrange(q)
				var r1 := Combat.create({"placed": p.board, "augments": []}, {"placed": q.board, "augments": []}, 700 + g).run_to_end()
				var r0 := Combat.create({"placed": p.board, "augments": [], "trait_mask": [id]}, {"placed": q.board, "augments": []}, 700 + g).run_to_end()
				on += 1.0 if r1.winner == 0 else (0.5 if r1.winner == -1 else 0.0)
				off += 1.0 if r0.winner == 0 else (0.5 if r0.winner == -1 else 0.0)
			line += "   (%d) %+5.1f%%p" % [L, 100.0 * (on - off) / n]
		print(line)

# ───────── 4성 실험: 8인 풀게임, 0번(나)은 3성을 가지면 4성을 노리고 리롤(--chase=0 이면 보통 봇) ─────────
#   옵션: --mgold=0|1 (합성 골드) --jcost=0|3 (조커 합성 대체, 0 = 끔) --o3=1|1.5|2 (3성 보유 유닛 확률 배수)
func _four() -> void:
	var n := int(_arg("n", "30"))
	var chase := _arg("chase", "1") == "1"
	var g4 := 0          # 누구든 4성이 나온 판
	var me4 := 0         # 내가 4성을 만든 판
	var me4_stage := 0.0
	var place_sum := 0.0
	var p4_place := 0.0  # 4성을 만든 플레이어들의 평균 순위
	var p4_n := 0
	var p3_n := 0        # 3성을 한 번이라도 가진 플레이어 수
	var rr := 0.0
	var stage_sum := 0.0
	var gold_sum := 0.0
	var gold_n := 0
	for gi in n:
		Game.new_game(8000 + gi)
		var had4 := {}
		var had3 := {}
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
					if chase:
						_chase(me)
					for p in Game.players:
						if not p.alive: continue
						gold_sum += p.gold
						gold_n += 1
						for u in _units(p):
							if int(u.star) >= 4 and not had4.has(p.idx):
								had4[p.idx] = Game.stage
							if int(u.star) >= 3: had3[p.idx] = true
					Game.start_combat()
					Game.combat.run_to_end()
					Game.end_combat()
				_:
					Game.advance(2.0)
		stage_sum += Game.stage
		if not had4.is_empty(): g4 += 1
		if had4.has(0):
			me4 += 1
			me4_stage += had4[0]
		place_sum += Game.players[0].place
		for i in had4:
			p4_place += Game.players[i].place
			p4_n += 1
		p3_n += had3.size()
		for p in Game.players:
			rr += int(p.get("rerolls", 0))
	print("FOUR n=%d chase=%s mgold=%d jcost=%d o3=%.1f" % [n, chase, Defs.MERGE_GOLD, Defs.JOKER_SUB_MAX_COST, Defs.OWNED3_ODDS])
	print("  4★ 나온 판 %4.1f%% | 내가 4★ %4.1f%% (평균 %.1f스테이지) | 내 평균 순위 %.2f | 4★ 만든 사람 평균 순위 %.2f (%d명)" % [100.0 * g4 / n, 100.0 * me4 / n, me4_stage / maxi(1, me4), place_sum / n, p4_place / maxi(1, p4_n), p4_n])
	print("  3★ 가진 사람 %.2f명/판 | 리롤 %.1f회/사람·판 | 평균 보유 골드 %.1f | 판 길이 %.2f스테이지" % [p3_n / float(n), rr / (8.0 * n), gold_sum / maxi(1, gold_n), stage_sum / n])

func _units(p: Dictionary) -> Array:
	var out: Array = p.bench.filter(func(u): return u != null)
	for b in p.board:
		out.append(b.unit)
	return out

## 3성(이상, 4성 미만)이 있으면 그 유닛 카드를 사고, 없으면 리롤. 4스테이지부터는 이자 포기
func _chase(me: Dictionary) -> void:
	var want := {}
	for u in _units(me):
		if int(u.star) == 3: want[u.def] = true
	if want.is_empty():
		return
	var reserve := 0 if Game.stage >= 4 else 20
	for k in 40:
		for i in me.shop.size():
			var id = me.shop[i]
			if id != null and want.has(id) and me.gold >= Defs.unit(id).cost:
				if Game._add_unit(me, id):
					me.gold -= Defs.unit(id).cost
					me.shop[i] = null
		Game._bot_joker(me)
		if _units(me).any(func(u): return int(u.star) >= 4):
			break
		if me.gold < reserve + Defs.REROLL_COST:
			break
		Game.reroll(me)
	Game._bot_arrange(me)
