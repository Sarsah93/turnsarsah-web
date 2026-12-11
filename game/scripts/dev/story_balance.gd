# 개발용: 원정 단판 스테이지(퍼즐·이벤트·최종) 밸런스 측정
#   godot --headless --path game res://scenes/story_balance.tscn [-- --stage=c2s2]
# 각 스테이지에서 출전 가능한 유닛 조합을 모두(최대 MAX_COMBOS) 시도하고, 조합마다
# '자동 배치(탱커·전사 앞줄)' + 무작위 배치 몇 가지를 여러 시드로 싸워 승률을 잰다.
#  best   = 가장 좋은 조합·배치의 승률 (퍼즐의 '정답'이 있는지)
#  good%  = 승률 50% 이상인 조합 비율 (정답을 찾기 쉬운지)
#  auto   = 자동 배치 평균 승률 (아무 생각 없이 넣었을 때)
extends Node

const MAX_COMBOS := 80
const RANDOM_PLACEMENTS := 4
const SEEDS := 4
var must := ""
var power_override := -1.0
var stars2 := -1 # -1: 보스 판 기본값(2) 사용
var extra: Array = []

func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stage="):
			only = a.substr(8)
		if a.begins_with("--must="):
			must = a.substr(7)
		if a.begins_with("--power="):
			power_override = float(a.substr(8))
		if a.begins_with("--stars2="): # 보스 판: 출전 유닛 중 앞에서 n개를 ★2 로 (상점에서 한 장 더 산 경우)
			stars2 = int(a.substr(9))
		if a.begins_with("--extra="):  # 보스 판: 추가로 산 유닛
			extra = a.substr(8).split(",")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	print("stage  kind    lvl squad enemy power | best  good%  auto  avg")
	Defs.set_season2(true)
	Defs.set_season3(true)
	for ch in Story.chapters():
		for s in ch.stages:
			if only != "" and s.id != only:
				continue
			if not Story.is_battle_only(s) and s.kind != "boss":
				continue
			var r: Dictionary = s.rounds[-1] if s.kind == "boss" else s.rounds[0]
			_measure(s, r, rng)
	get_tree().quit()

func _measure(s: Dictionary, r: Dictionary, rng: RandomNumberGenerator) -> void:
	var squad: Array = s.squad.duplicate()
	if power_override > 0.0:
		r = r.duplicate()
		r.power = power_override
	# 보스 판은 상점에서 사서 보드를 채운다고 본다: 기본으로 앞의 2개를 ★2 로, 빈 칸은 첫 판 적 유닛으로
	var st := stars2
	var ex: Array = extra.duplicate()
	if s.kind == "boss":
		if st < 0:
			st = 2
		if ex.is_empty():
			for e in s.rounds[0].get("enemy", []):
				var id: String = e.split("*")[0]
				if squad.size() + ex.size() >= int(s.level):
					break
				if not id in squad and not id in ex:
					ex.append(id)
	for i in mini(maxi(st, 0), squad.size()):
		squad[i] = squad[i].split("*")[0] + "*2"
	squad.append_array(ex)
	var lvl: int = mini(int(s.level), squad.size())
	var combos := _combos(range(squad.size()), lvl)
	if must != "":
		combos = combos.filter(func(c): return c.any(func(i): return squad[i].begins_with(must)))
	combos.shuffle()
	combos = combos.slice(0, MAX_COMBOS)
	var best := 0.0
	var good := 0
	var auto_sum := 0.0
	var all_sum := 0.0
	var all_n := 0
	var best_desc := ""
	for combo in combos:
		var units: Array = combo.map(func(i): return Story.squad_unit(squad[i]))
		var placements: Array = [_auto(units)]
		for k in RANDOM_PLACEMENTS:
			placements.append(_random(units, rng))
		var combo_best := 0.0
		for pi in placements.size():
			var wr := _winrate(placements[pi], s, r, rng)
			all_sum += wr
			all_n += 1
			if pi == 0:
				auto_sum += wr
			if wr > combo_best:
				combo_best = wr
			if wr > best:
				best = wr
				best_desc = ",".join(units.map(func(u): return u.def))
		if combo_best >= 0.5:
			good += 1
	var enemy_n: int = r.enemy.size() if r.has("enemy") else 1 + int(r.get("minions", 0))
	print("%-6s %-7s %d   %d     %d     %.2f  | %3d%%  %3d%%  %3d%%  %3d%%   best: %s" % [s.id, s.kind, lvl, squad.size(), enemy_n, float(r.get("power", 1.0)),
		roundi(best * 100), roundi(100.0 * good / combos.size()), roundi(100.0 * auto_sum / combos.size()), roundi(100.0 * all_sum / all_n), best_desc])

func _winrate(board: Array, s: Dictionary, r: Dictionary, rng: RandomNumberGenerator) -> float:
	var wins := 0
	for k in SEEDS:
		var enemy := Story.enemy_board(r)
		var boss := Story.boss_def(r)
		var es: Dictionary
		if boss.is_empty():
			es = {"placed": enemy, "augments": [], "power": r.get("power", 1.0)}
		else:
			es = {"placed": enemy, "augments": [], "boss": boss}
		var me := {"placed": board, "augments": [], "opposing_boss": boss, "overload": 0}
		var c := Combat.create(me, es, rng.randi()).run_to_end()
		if c.winner == 0:
			wins += 1
	return float(wins) / SEEDS

func _auto(units: Array) -> Array:
	var p := {"board": []}
	var sorted := units.duplicate()
	sorted.sort_custom(func(a, b): return int(Game._is_front(a.def)) > int(Game._is_front(b.def)))
	for u in sorted:
		p.board.append({"unit": u, "hex": Game._free_hex(p, Game._is_front(u.def))})
	return p.board

func _random(units: Array, rng: RandomNumberGenerator) -> Array:
	var cells: Array = []
	for rr in 4:
		for cc in 7:
			cells.append(Vector2i(cc, rr))
	# 앞쪽 줄이 조금 더 잘 뽑히게(사람도 보통 앞에 둔다)
	var key := {}
	for c in cells:
		key[c] = c.y + rng.randf() * 2.5
	cells.sort_custom(func(a, b): return key[a] < key[b])
	var out: Array = []
	for i in units.size():
		out.append({"unit": units[i], "hex": cells[i]})
	return out

static func _combos(arr: Array, k: int) -> Array:
	if k == 0:
		return [[]]
	if arr.size() < k:
		return []
	var out: Array = []
	var first = arr[0]
	for c in _combos(arr.slice(1), k - 1):
		out.append([first] + c)
	out.append_array(_combos(arr.slice(1), k))
	return out
