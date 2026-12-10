# 개발용: QA 피드백 시안 측정
#  1) 레버 비교: 무작위 / 별 강화 / 진영 6 / 같은 문양 5(플러시) 배치가 무작위 상대에게 이기는 비율 — 지금과 시안 A·B·C
#  2) 노는 유닛: 이동 방식·사거리 시안별로 '살아 있는데 때리지도 걷지도 못한 시간'
# 실행: godot --headless --path . res://scenes/qa_sim.tscn [-- --n=300]
extends Node

var _uid := 0

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.split("=", true, 1)[1]
	return d

func _u(def_id: String, star: int) -> Dictionary:
	_uid += 1
	return {"uid": "q%d" % _uid, "def": def_id, "star": star, "items": []}

func _rand_cost(rng: Rng, level: int) -> int:
	var odds: Array = Defs.SHOP_ODDS[level]
	var r := rng.next()
	for c in 5:
		if r < odds[c]:
			return c + 1
		r -= odds[c]
	return 1

func _pick(rng: Rng, pool: Array) -> String:
	return pool[rng.randi_below(pool.size())].id

func _rand_unit(rng: Rng, level: int) -> String:
	var cost := _rand_cost(rng, level)
	return _pick(rng, Defs.units.filter(func(d): return d.cost == cost))

## 진영·문양 안에서도 상점 확률대로 코스트를 뽑는다(무작위 배치와 같은 코스트 분포)
func _pick_in(rng: Rng, level: int, pool: Array, used: Dictionary) -> String:
	for tries in 30:
		var c := _rand_cost(rng, level)
		var sub: Array = pool.filter(func(d): return d.cost == c and not used.has(d.id))
		if not sub.is_empty():
			return _pick(rng, sub)
	var rest: Array = pool.filter(func(d): return not used.has(d.id))
	return _pick(rng, rest if not rest.is_empty() else pool)

func _board(units: Array, level: int) -> Array:
	var p := {"board": [], "bench": units, "level": level, "items": [], "favor_suit": "", "favor_sector": ""}
	Game._bot_arrange(p)
	return p.board

const SECTORS := ["meadow", "desert", "forest", "cave", "swamp"]
const SUITS := ["S", "H", "D", "C"]

## 같은 시드로 네 가지 배치 (같은 레벨·별 1)
func _comps(rng: Rng, level: int) -> Dictionary:
	var out := {}
	var r: Array = []
	for k in level:
		r.append(_rand_unit(rng, level))
	out["R"] = r.map(func(id): return [id, 1])
	var s: Array = out.R.duplicate(true)
	for k in 2:
		s[k][1] = 2
	out["S"] = s
	var sec: String = SECTORS[rng.randi_below(SECTORS.size())]
	var pool_sec: Array = Defs.units.filter(func(d): return d.sector == sec)
	var f: Array = []
	var used := {}
	while f.size() < 6:
		var id := _pick_in(rng, level, pool_sec, used)
		used[id] = true
		f.append([id, 1])
	while f.size() < level:
		f.append([_rand_unit(rng, level), 1])
	out["F"] = f
	var suit: String = SUITS[rng.randi_below(SUITS.size())]
	var pool_suit: Array = Defs.units.filter(func(d): return d.suit == suit)
	var h: Array = []
	used = {}
	while h.size() < 5:
		var id := _pick_in(rng, level, pool_suit, used)
		used[id] = true
		h.append([id, 1])
	while h.size() < level:
		h.append([_rand_unit(rng, level), 1])
	out["H"] = h
	return out

func _reset() -> void:
	Combat.X_SECTOR_MULT = 1.0
	Combat.X_SECTOR_STAT = [0.0, 0.0, 0.0, 0.0]
	Combat.X_HAND_MULT = 1.0
	Combat.X_HAND_TEAM = -1.0
	Combat.MOVE_MODE = 1
	Combat.X_RANGE = {}
	Defs.STAR_MULT = {1: 1.0, 2: 1.65, 3: 2.7, 4: 4.3}

const PACKS := {
	"now": {},
	"A": {"sector_mult": 1.7},
	"B": {"sector_stat": [0.0, 0.1, 0.22, 0.4], "hand_team": 0.6},
	"C": {"star": [1.0, 1.5, 2.3, 3.5], "sector_mult": 1.35, "sector_stat": [0.0, 0.06, 0.12, 0.22], "hand_mult": 1.4},
	"D": {"sector_mult": 1.5, "sector_stat": [0.0, 0.12, 0.3, 0.55]},
	"E": {"star": [1.0, 1.5, 2.3, 3.5], "sector_mult": 1.4, "sector_stat": [0.0, 0.1, 0.25, 0.45], "hand_team": 0.4},
}

func _apply(p: Dictionary) -> void:
	_reset()
	Combat.X_SECTOR_MULT = p.get("sector_mult", 1.0)
	Combat.X_SECTOR_STAT = p.get("sector_stat", [0.0, 0.0, 0.0, 0.0])
	Combat.X_HAND_MULT = p.get("hand_mult", 1.0)
	Combat.X_HAND_TEAM = p.get("hand_team", -1.0)
	if p.has("star"):
		var v: Array = p.star
		Defs.STAR_MULT = {1: v[0], 2: v[1], 3: v[2], 4: v[3]}
	Combat.MOVE_MODE = p.get("move", 1)
	Combat.X_RANGE = p.get("range", {})

func _levers(n: int, level: int) -> void:
	var only := _arg("packs", "")
	for pk in PACKS:
		if only != "" and not (pk in only.split(",")):
			continue
		_apply(PACKS[pk])
		var rng := Rng.new(777)
		var wins := {"R": 0, "S": 0, "F": 0, "H": 0}
		for i in n:
			var comps := _comps(rng, level)
			var opp: Array = []
			for k in level:
				opp.append(_u(_rand_unit(rng, level), 2 if rng.next() < 0.5 else 1))
			var ob := _board(opp, level)
			for key in comps:
				var mine: Array = (comps[key] as Array).map(func(e): return _u(e[0], e[1]))
				var c := Combat.create({"placed": _board(mine, level)}, {"placed": ob}, 5000 + i)
				c.run_to_end()
				if c.winner == 0:
					wins[key] += 1
		print("LEVER %s  random=%.1f  stars=%.1f  faction6=%.1f  flush5=%.1f" % [pk, 100.0 * wins.R / n, 100.0 * wins.S / n, 100.0 * wins.F / n, 100.0 * wins.H / n])

const MOVES := {
	"now": {},
	"P1_path": {"move": 1},
	"P2_side": {"move": 2},
	"P3_side+range": {"move": 2, "range": {"tank": 1, "fighter": 1, "assassin": 1, "ranged": 4, "caster": 4, "big": 2}},
	"R_A_1-2-4": {"move": 1, "range": {"tank": 1, "fighter": 1, "assassin": 1, "ranged": 4, "caster": 4, "big": 2}},
	"R_B_2-1-3": {"move": 1, "range": {"tank": 2, "fighter": 1, "assassin": 1, "ranged": 3, "caster": 3}},
	"R_C_1-2-3-4": {"move": 1, "range": {"tank": 1, "fighter": 2, "assassin": 1, "ranged": 4, "caster": 3, "big": 2}},
}

func _moves(n: int, level: int) -> void:
	for mk in MOVES:
		_apply(MOVES[mk])
		var rng := Rng.new(4242)
		var idle := 0.0
		var units := 0
		var tl := 0.0
		var draws := 0
		var melee_share := 0.0
		for i in n:
			var a: Array = []
			var b: Array = []
			for k in level:
				a.append(_u(_rand_unit(rng, level), 2 if rng.next() < 0.4 else 1))
				b.append(_u(_rand_unit(rng, level), 2 if rng.next() < 0.4 else 1))
			var c := Combat.create({"placed": _board(a, level)}, {"placed": _board(b, level)}, 9000 + i)
			c.run_to_end()
			idle += c.idle_time[0] + c.idle_time[1]
			units += level * 2
			tl += c.time
			if c.winner == -1 or c.judged:
				draws += 1
		print("MOVE %-14s idle/unit=%.2fs  fight=%.1fs  timeout=%.1f%%" % [mk, idle / units, tl / n, 100.0 * draws / n])

## 요소별 영향도: 같은 배치끼리 한쪽만 그 요소를 끈 채 싸움 (자리 바꿔 2판) → 켠 쪽 승률. 50% = 영향 없음
const FACTORS := ["hand", "faction", "suit", "items", "skill"]

func _with_items(rng: Rng, units: Array, k: int) -> void:
	for j in k:
		var u: Dictionary = units[rng.randi_below(units.size())]
		if u.items.size() < 3:
			u.items.append(Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)

func _off(board: Array, factor: String) -> Dictionary:
	match factor:
		"hand": return {"placed": board, "x_no_hand": true}
		"faction": return {"placed": board, "trait_mask": SECTORS}
		"suit": return {"placed": board, "trait_mask": SUITS}
		"skill": return {"placed": board, "x_no_skill": true}
		"items":
			var b2: Array = []
			for p in board:
				var q: Dictionary = p.duplicate(true)
				q.unit.items = []
				b2.append(q)
			return {"placed": b2}
	return {"placed": board}

func _impact_board(rng: Rng, level: int, kind: String) -> Array:
	var ids: Array = []
	match kind:
		"F": # 같은 진영 4 + 나머지 무작위
			var sec: String = SECTORS[rng.randi_below(SECTORS.size())]
			var pool: Array = Defs.units.filter(func(d): return d.sector == sec)
			var used := {}
			for k in 4:
				var id := _pick_in(rng, level, pool, used)
				used[id] = true
				ids.append(id)
		"S": # 같은 문양 4
			var su: String = SUITS[rng.randi_below(SUITS.size())]
			var pool: Array = Defs.units.filter(func(d): return d.suit == su)
			var used := {}
			for k in 4:
				var id := _pick_in(rng, level, pool, used)
				used[id] = true
				ids.append(id)
	while ids.size() < level:
		ids.append(_rand_unit(rng, level))
	var units: Array = ids.map(func(id): return _u(id, 2 if rng.next() < 0.4 else 1))
	_with_items(rng, units, 4)
	return _board(units, level)

func _impact(n: int, level: int) -> void:
	for kind in ["R", "F", "S"]:
		var line := "IMPACT %s" % kind
		for fac in FACTORS:
			seed(1234)
			var rng := Rng.new(31337)
			var w := 0.0
			for i in n:
				var board := _impact_board(rng, level, kind)
				var on := {"placed": board}
				var off := _off(board, fac)
				var c1 := Combat.create(on, off, 7000 + i)
				c1.run_to_end()
				var c2 := Combat.create(off, on, 7000 + i)
				c2.run_to_end()
				w += (1.0 if c1.winner == 0 else (0.5 if c1.winner == -1 else 0.0)) + (1.0 if c2.winner == 1 else (0.5 if c2.winner == -1 else 0.0))
			line += "  %s=%.1f" % [fac, 100.0 * w / (2 * n)]
		print(line)

## 요소 가치 환산: 끈 쪽 체력·공격력·스킬 위력을 몇 % 올려야 5:5가 되는지 (선형 보간)
const EQ_KIND := {"hand": "R", "faction": "F", "suit": "S", "items": "R"}
const EQ_POW := [1.0, 1.08, 1.16, 1.25, 1.35, 1.5, 1.7]

func _equiv(n: int, level: int) -> void:
	var line := "EQUIV"
	for fac in EQ_KIND:
		var prev_w := -1.0
		var res := -1.0
		for pi in EQ_POW.size():
			var pw: float = EQ_POW[pi]
			seed(1234)
			var rng := Rng.new(31337)
			var w := 0.0
			for i in n:
				var board := _impact_board(rng, level, EQ_KIND[fac])
				var on := {"placed": board}
				var off := _off(board, fac)
				off["power"] = pw
				var c1 := Combat.create(on, off, 7000 + i)
				c1.run_to_end()
				var c2 := Combat.create(off, on, 7000 + i)
				c2.run_to_end()
				w += (1.0 if c1.winner == 0 else (0.5 if c1.winner == -1 else 0.0)) + (1.0 if c2.winner == 1 else (0.5 if c2.winner == -1 else 0.0))
			w /= 2.0 * n
			if w <= 0.5:
				if pi == 0:
					res = 0.0
				else:
					var p0: float = EQ_POW[pi - 1]
					res = p0 + (pw - p0) * (prev_w - 0.5) / maxf(0.0001, prev_w - w) - 1.0
				break
			prev_w = w
		line += "  %s=%s" % [fac, ("+%d%%" % roundi(res * 100.0)) if res >= 0.0 else ">70%"]
	print(line)

## 사거리 시안별 역할 균형: 역할 하나를 3명 넣은 배치 vs 무작위 배치 승률 (50% 근처일수록 고름)
const ROLES := ["tank", "fighter", "assassin", "ranged", "caster"]
const RANGE_SETS := {
	"now_P1": {"move": 1},
	"R_A": {"move": 1, "range": {"tank": 1, "fighter": 1, "assassin": 1, "ranged": 4, "caster": 4, "big": 2}},
	"R_B": {"move": 1, "range": {"tank": 2, "fighter": 1, "assassin": 1, "ranged": 3, "caster": 3}},
	"R_C": {"move": 1, "range": {"tank": 1, "fighter": 2, "assassin": 1, "ranged": 4, "caster": 3, "big": 2}},
}

func _roles(n: int, level: int) -> void:
	for rk in RANGE_SETS:
		_apply(RANGE_SETS[rk])
		var line := "ROLES %-7s" % rk
		var sq := 0.0
		var tl := 0.0
		var to := 0
		for role in ROLES:
			var rng := Rng.new(555)
			var pool: Array = Defs.units.filter(func(d): return d.role == role and d.cost <= 4)
			var w := 0.0
			for i in n:
				var ids: Array = []
				for k in 3:
					ids.append(_pick(rng, pool))
				while ids.size() < level:
					ids.append(_rand_unit(rng, level))
				var other: Array = []
				for k in level:
					other.append(_rand_unit(rng, level))
				var A := _board(ids.map(func(id): return _u(id, 1)), level)
				var B := _board(other.map(func(id): return _u(id, 1)), level)
				for side in 2:
					var c := Combat.create({"placed": A if side == 0 else B}, {"placed": B if side == 0 else A}, 3000 + i)
					c.run_to_end()
					tl += c.time
					if c.judged or c.winner == -1: to += 1
					if c.winner == side: w += 1.0
					elif c.winner == -1: w += 0.5
			var pct := 100.0 * w / (2 * n)
			sq += (pct - 50.0) * (pct - 50.0)
			line += "  %s=%.1f" % [role, pct]
		line += "  | spread=%.1f  fight=%.1fs  timeout=%.1f%%" % [sqrt(sq / ROLES.size()), tl / (2 * n * ROLES.size()), 100.0 * to / (2 * n * ROLES.size())]
		print(line)

func _ready() -> void:
	var n := int(_arg("n", "300"))
	var level := int(_arg("level", "7"))
	var what := _arg("what", "all")
	if what in ["all", "lever"]:
		_levers(n, level)
	if what in ["all", "move"]:
		_moves(n, level)
	if what in ["impact"]:
		_apply(PACKS.get(_arg("pack", "now"), {}))
		Combat.MOVE_MODE = int(_arg("move", "1"))
		_impact(n, level)
	if what in ["roles"]:
		_roles(n, level)
	if what in ["equiv"]:
		_apply(PACKS.get(_arg("pack", "now"), {}))
		Combat.MOVE_MODE = int(_arg("move", "1"))
		_equiv(n, level)
	_reset()
	get_tree().quit()
