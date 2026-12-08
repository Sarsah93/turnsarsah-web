# 개발용: 조커(와일드 봇) 밸런스 측정. 같은 상대·같은 시드로
#   A) 보드 6칸 + 조커  vs  B) 보드 6칸 + 3코스트 일반 유닛
# 을 싸움 붙여 승률을 비교한다. 실행: godot --headless --path . res://scenes/balance.tscn [-- --n=400 --level=7]
extends Node

var _uid := 0

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.split("=", true, 1)[1]
	return d

func _u(def_id: String, star: int) -> Dictionary:
	_uid += 1
	return {"uid": "b%d" % _uid, "def": def_id, "star": star, "items": []}

func _rand_unit(rng: Rng, level: int, cost_only := 0) -> String:
	var cost := cost_only
	if cost == 0:
		var odds: Array = Defs.SHOP_ODDS[level]
		var r := rng.next()
		cost = 1
		for c in 5:
			if r < odds[c]:
				cost = c + 1
				break
			r -= odds[c]
	var pool: Array = Defs.units.filter(func(d): return d.cost == cost)
	return pool[rng.randi_below(pool.size())].id

func _board(units: Array, level: int) -> Array:
	var p := {"board": [], "bench": units, "level": level, "items": [], "favor_suit": "", "favor_sector": ""}
	Game._bot_arrange(p)
	return p.board

func _ready() -> void:
	var n := int(_arg("n", "400"))
	var level := int(_arg("level", "7"))
	var rng := Rng.new(12345)
	var wins := {"J": 0, "N": 0, "N4": 0}
	var hand_up := 0
	for i in n:
		var core: Array = []
		for k in level - 1:
			core.append(_rand_unit(rng, level))
		var stars: Array = []
		for k in core.size():
			stars.append(2 if rng.next() < 0.5 else 1)
		var opp: Array = []
		for k in level:
			opp.append(_u(_rand_unit(rng, level), 2 if rng.next() < 0.5 else 1))
		var opp_board := _board(opp, level)
		var filler := _rand_unit(rng, level, 3)
		var filler4 := _rand_unit(rng, level, 4)
		var seed := 1000 + i
		for v in ["J", "N", "N4"]:
			var mine: Array = []
			for k in core.size():
				mine.append(_u(core[k], stars[k]))
			mine.append(_u(Defs.WILD_ID if v == "J" else (filler if v == "N" else filler4), 1))
			var b := _board(mine, level)
			if v == "J":
				var with_j := Synergy.compute_hand(b)
				var without: Array = b.filter(func(x): return x.unit.def != Defs.WILD_ID)
				if Defs.HAND_ORDER.find(with_j.type) > Defs.HAND_ORDER.find(Synergy.compute_hand(without).type):
					hand_up += 1
			var c := Combat.create({"placed": b}, {"placed": opp_board}, seed)
			c.run_to_end()
			if c.winner == 0:
				wins[v] += 1
	print("BALANCE level=%d n=%d  joker=%.1f%%  normal3=%.1f%%  normal4=%.1f%%  hand_upgraded=%.0f%%" % [level, n, 100.0 * wins.J / n, 100.0 * wins.N / n, 100.0 * wins.N4 / n, 100.0 * hand_up / n])
	get_tree().quit()
