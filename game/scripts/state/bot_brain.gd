# 봇 두뇌: 난이도(쉬움·보통·어려움·악몽)와 성격(운영 스타일).
# 난이도는 '더 똑똑하게'만 달라진다. 칩·체력·상점은 누구나 같다(치트 없음).
#  쉬움   느린 레벨, 판단이 흔들림, 새로고침·조커 대체 안 함, 역할 생각 없이 배치
#  보통   예전 봇 그대로
#  어려움 족보·시너지를 따져 사고 보드를 고름, 캐리 보호 배치 (아이템은 기본, 증강은 아무거나, 이자는 안 챙김)
#  악몽   어려움 + 아이템 조합(공격템은 캐리·방어템은 탱커), 증강 셋 중 최선, 이자·연승 운영, 다음 상대(나)를 보고 배치를 맞춤
# 봇 시뮬레이션(scenes/bot_sim.tscn)으로 확인한 세기: 쉬움 < 보통 < 어려움 < 악몽
class_name BotBrain
extends RefCounted

const DIFFS := ["easy", "normal", "hard", "nightmare"]
const STYLES := ["flex", "reroll", "fast", "suit", "land"]
const DEFAULT := {"diff": "normal", "style": "flex"}

static var BRAIN := {
	"easy": {"levels": [0, 2, 4, 5, 6, 7, 8, 8, 8], "noise": 6.0, "rolls": 0, "joker": false, "smart": false, "streak": false, "counter": false},
	"normal": {"levels": [0, 3, 5, 6, 7, 8, 9, 9, 9], "noise": 0.0, "rolls": 6, "joker": true, "smart": false, "streak": false, "counter": false},
	"hard": {"levels": [0, 3, 5, 6, 7, 8, 9, 9, 9], "noise": 0.0, "rolls": 10, "joker": true, "smart": true, "streak": false, "counter": false, "cap": 0, "gain_w": 40.0, "dup": 1.0, "board": true, "place": true, "items": false, "augs": false},
	"nightmare": {"levels": [0, 3, 5, 6, 7, 8, 9, 9, 9], "noise": 0.0, "rolls": 12, "joker": true, "smart": true, "streak": true, "counter": true, "cap": 50, "gain_w": 40.0, "dup": 1.0, "board": true, "place": true, "items": true, "augs": true},
}

## 성격: 레벨 목표를 앞당기거나 늦추고, 무엇을 더 쳐 주는지가 다르다
##  level: 2~5스테이지 목표 레벨 가감 / cost·suit·sector·dup: 비용·좋아하는 문양·땅·이미 가진 유닛 가중치 / roll_from: 새로고침 시작 스테이지
const STYLE := {
	"flex": {"level": 0, "cost": 1.0, "suit": 1.0, "sector": 1.0, "dup": 1.0, "roll_from": 3},
	"reroll": {"level": -1, "cost": 0.8, "suit": 1.0, "sector": 1.0, "dup": 1.8, "roll_from": 2},
	"fast": {"level": 1, "cost": 1.5, "suit": 1.0, "sector": 1.0, "dup": 0.8, "roll_from": 4},
	"suit": {"level": 0, "cost": 1.0, "suit": 2.2, "sector": 0.6, "dup": 1.0, "roll_from": 3},
	"land": {"level": 0, "cost": 1.0, "suit": 0.6, "sector": 2.2, "dup": 1.0, "roll_from": 3},
}

## 증강 값(봇이 셋 중 고를 때). 성격에 맞는 증강은 더 쳐 준다.
const AUG_VALUE := {
	"pattern_jam": 10.0, "phase_shift": 8.0, "gear": 8.0, "sharp_cards": 7.0, "overload": 6.0, "unstable_sync": 6.0,
	"biorhythm": 6.0, "oneness": 6.0, "prepper": 5.0, "utilization": 5.0, "dyschromatopsia": 5.0, "chip_invest": 5.0,
	"bottom_deal": 4.0, "prob_warp": 3.0,
}
const AUG_STYLE := {"suit": "dyschromatopsia", "reroll": "prob_warp", "fast": "chip_invest"}

const OFFENSE_ITEMS := ["dagger", "staff", "feather", "tear", "coin"]

static func ai(p: Dictionary) -> Dictionary:
	var a = p.get("ai", null)
	return a if a is Dictionary else DEFAULT

static func diff(p: Dictionary) -> String:
	return str(ai(p).get("diff", "normal"))

static func brain(p: Dictionary) -> Dictionary:
	return BRAIN.get(diff(p), BRAIN.normal)

static func style(p: Dictionary) -> Dictionary:
	return STYLE.get(str(ai(p).get("style", "flex")), STYLE.flex)

## 새 판의 봇 머리. lobby: "easy".."nightmare" 하나 = 모두 같은 난이도, "mixed" = 쉬움·보통·어려움·악몽을 고루 섞음
static func make(seat: int, lobby: String, rng: Rng) -> Dictionary:
	var d := lobby
	if lobby == "mixed":
		d = ["easy", "normal", "normal", "hard", "hard", "nightmare", "easy"][(seat - 1) % 7]
	if not d in DIFFS:
		d = "normal"
	return {"diff": d, "style": STYLES[rng.randi_below(STYLES.size())]}

# ───────── 상점 ─────────

static func target_level(p: Dictionary, stage: int) -> int:
	var lv: Array = brain(p).levels
	var t: int = lv[mini(stage, lv.size() - 1)]
	if stage >= 2 and stage <= 5:
		t += int(style(p).level)
	return clampi(t, 1, 9)

## 유닛 값: 예전 봇 값에 성격 가중치 + (쉬움) 흔들림 + (어려움 이상) 족보·시너지 이득
static func value(p: Dictionary, def_id: String, gain := 0.0) -> float:
	var d: Dictionary = Defs.unit(def_id)
	var s := style(p)
	var v: float = d.cost * float(s.cost)
	if d.suit == p.favor_suit: v += 3.0 * float(s.suit)
	if d.sector == p.favor_sector: v += 3.0 * float(s.sector)
	v += _owned(p, def_id) * 2.5 * float(s.dup) * float(brain(p).get("dup", 1.0))
	if def_id == Defs.WILD_ID: v += 4.0
	var noise: float = brain(p).noise
	if noise > 0.0:
		var h := hash([p.idx, def_id, int(p.get("rerolls", 0)), p.level, p.gold])
		v += noise * (float(h % 1000) / 1000.0 - 0.5)
	return v + gain * float(brain(p).get("gain_w", 40.0))

static func _owned(p: Dictionary, def_id: String) -> int:
	var n := 0
	for u in p.bench:
		if u != null and u.def == def_id: n += 1
	for b in p.board:
		if b.unit.def == def_id: n += 1
	return n

## 남겨 둘 칩. 보통·쉬움은 예전 그대로(새로고침에만 씀), 어려움 이상은 이자 구간을 지키고 4스테이지에 몰아 뽑는다.
static func reserve(p: Dictionary, stage: int) -> int:
	if not brain(p).smart:
		return 10 if stage >= 4 else 30
	var hp: int = int(p.hp)
	var cap: int = int(brain(p).get("cap", 50))
	if hp <= 35:
		cap = 0
	elif stage == 4:
		cap = 30 if hp >= 60 else 10
	elif stage >= 5:
		cap = 30 if hp >= 50 else 10
	elif hp < 50:
		cap = mini(cap, 30)
	if brain(p).streak and stage <= 4 and int(p.streak) >= 2:
		cap = mini(cap, 30) # 연승 중: 칩을 조금 더 써서 이어 간다
	return mini(cap, int(p.gold / 10) * 10)

## 연패 중인데 아직 넉넉하면 레벨을 미루고 연패 보너스를 챙긴다(악몽)
static func hold_level(p: Dictionary, stage: int) -> bool:
	return brain(p).streak and stage <= 3 and int(p.streak) <= -3 and int(p.hp) >= 55

## 이 유닛을 사면 고를 수 있는 최선의 보드가 얼마나 세지나(비율). 어려움 이상만 계산.
static func buy_gain(p: Dictionary, def_id: String, base_units: Array, base_score: float) -> float:
	if not brain(p).smart or base_score <= 0.0:
		return 0.0
	var cand := {"uid": "?", "def": def_id, "star": 1, "items": []}
	var best := base_score
	if base_units.size() < int(p.level):
		best = board_score(base_units + [cand], p.augments)
	else:
		for i in base_units.size():
			var trial: Array = base_units.duplicate()
			trial[i] = cand
			best = maxf(best, board_score(trial, p.augments))
	return (best - base_score) / base_score

# ───────── 보드 고르기 ─────────

static func unit_power(u: Dictionary) -> float:
	var d: Dictionary = Defs.unit(u.def)
	var it := 0
	for x in u.items:
		it += Defs.item_tier(x)
	return float(Defs.COST_MULT[d.cost]) * float(Defs.STAR_MULT.get(int(u.star), 1.0)) * (1.0 + 0.15 * it)

## 보드 힘 어림값: 유닛 힘 합 × 족보 보너스 × 시너지 단계
static func board_score(units: Array, augments: Array) -> float:
	if units.is_empty():
		return 0.0
	var placed: Array = []
	var base := 0.0
	for u in units:
		placed.append({"unit": u, "hex": Vector2i.ZERO})
		base += unit_power(u)
	var cat := fast_hand(units, "dyschromatopsia" in augments)
	if cat < 0:
		cat = Defs.HAND_ORDER.find(Synergy.compute_hand(placed, {"merge_suits": "dyschromatopsia" in augments}).type)
	if "pattern_jam" in augments:
		cat = mini(cat + 1, Defs.HAND_ORDER.size() - 1)
	var hb: Dictionary = Defs.HAND_BONUS[Defs.HAND_ORDER[cat]]
	var tl := 0
	for t in Synergy.compute_traits(placed):
		tl += int(t.level)
	return base * (1.0 + float(hb.hp)) * (1.0 + float(hb.ad)) * (1.0 + float(hb["as"]) * 0.5) * (1.0 + 0.07 * tl)

## 봇 계산용 빠른 족보(HAND_ORDER 번호): 숫자·문양 개수만 센다. 와일드(조커)가 있으면 -1 → 정식 판정을 쓴다.
## 판정 결과는 Poker.evaluate 와 같다(테스트로 확인). 보드 후보를 수백 개 따져 볼 때 조합 전수 탐색을 피하려고.
static func fast_hand(units: Array, merge: bool) -> int:
	var rc := {}
	var by_suit := {}
	for u in units:
		var d: Dictionary = Defs.unit(u.def)
		var r: int = d.rank
		if r == 0:
			return -1
		rc[r] = int(rc.get(r, 0)) + 1
		var s: String = Poker._suit_of(d.suit, merge)
		if not by_suit.has(s):
			by_suit[s] = {}
		by_suit[s][r] = true
	for s in by_suit:
		if by_suit[s].size() >= 5:
			var top := _straight_top(by_suit[s])
			if top == 14:
				return 9
			if top > 0:
				return 8
	var counts: Array = rc.values()
	counts.sort()
	counts.reverse()
	var c0: int = counts[0] if counts.size() > 0 else 0
	var c1: int = counts[1] if counts.size() > 1 else 0
	if c0 >= 4:
		return 7
	if c0 >= 3 and c1 >= 2:
		return 6
	for s in by_suit:
		var n := 0
		for u in units:
			if Poker._suit_of(Defs.unit(u.def).suit, merge) == s:
				n += 1
		if n >= 5:
			return 5
	if _straight_top(rc) > 0:
		return 4
	if c0 >= 3:
		return 3
	if c0 >= 2 and c1 >= 2:
		return 2
	if c0 >= 2:
		return 1
	return 0

## 숫자 모음에서 가장 높은 스트레이트의 꼭대기(없으면 0). A는 1로도 친다.
static func _straight_top(ranks: Dictionary) -> int:
	for top in range(14, 4, -1):
		var ok := true
		for r in range(top - 4, top + 1):
			var rr := 14 if r == 1 else r
			if not ranks.has(rr):
				ok = false
				break
		if ok:
			return top
	return 0

## 가진 유닛 중 보드에 올릴 k개: 힘 순으로 채운 뒤, 한 자리씩 바꿔 보며 더 세지는 동안 계속 바꾼다
static var _board_cache := {}

static func choose_board(units: Array, k: int, augments: Array) -> Array:
	var key := "%d|%s|" % [k, ",".join(augments)]
	for u in units:
		key += "%s:%s:%d:%s;" % [u.uid, u.def, int(u.star), ",".join(u.items)]
	if _board_cache.has(key):
		return _board_cache[key].duplicate()
	var all: Array = units.duplicate()
	all.sort_custom(func(a, b): return unit_power(a) > unit_power(b))
	var on: Array = all.slice(0, k)
	var off: Array = all.slice(k)
	var cur := board_score(on, augments)
	for pass_i in 6:
		var best := cur
		var bi := -1
		var bj := -1
		for i in on.size():
			for j in off.size():
				var trial: Array = on.duplicate()
				trial[i] = off[j]
				var s := board_score(trial, augments)
				if s > best * 1.001:
					best = s
					bi = i
					bj = j
		if bi < 0:
			break
		var t = on[bi]
		on[bi] = off[bj]
		off[bj] = t
		cur = best
	if _board_cache.size() > 64:
		_board_cache.clear()
	_board_cache[key] = on.duplicate()
	return on

# ───────── 배치 ─────────

## 똑똑한 배치: 앞줄은 탱커·전사(센 순서로 가운데부터), 가장 센 뒷줄 유닛(캐리)은 뒤 모서리, 나머지 뒷줄은 캐리 곁에.
## side: 캐리를 둘 모서리 열(0 또는 6)
static func place_smart(units: Array, side: int) -> Array:
	var fronts: Array = units.filter(func(u): return Game._is_front(u.def))
	var backs: Array = units.filter(func(u): return not Game._is_front(u.def))
	fronts.sort_custom(func(a, b): return unit_power(a) > unit_power(b))
	backs.sort_custom(func(a, b): return unit_power(a) > unit_power(b))
	var front_hexes: Array = []
	for r in [0, 1]:
		for c in [3, 2, 4, 1, 5, 0, 6]:
			front_hexes.append(Vector2i(c, r))
	var back_hexes: Array = []
	for r in [3, 2, 1, 0]:
		for c in 7:
			back_hexes.append(Vector2i(c, r))
	back_hexes.sort_custom(func(a, b):
		return absi(a.x - side) + (3 - a.y) * 1.5 < absi(b.x - side) + (3 - b.y) * 1.5)
	var taken := {}
	var out: Array = []
	for pair in [[fronts, front_hexes, back_hexes], [backs, back_hexes, front_hexes]]:
		for u in pair[0]:
			var hx = null
			for list in [pair[1], pair[2]]:
				for h in list:
					if not taken.has(h):
						hx = h
						break
				if hx != null:
					break
			if hx == null:
				continue
			taken[hx] = true
			out.append({"unit": u, "hex": hx})
	return out

## 아이템: 같은 아이템을 든 유닛에 합치고, 공격 아이템은 캐리(뒷줄 최강)에, 방어 아이템은 앞줄 최강에
static func give_items_smart(p: Dictionary) -> void:
	var carry = null
	var tank = null
	for b in p.board:
		var front: bool = Game._is_front(b.unit.def)
		if not front and (carry == null or unit_power(b.unit) > unit_power(carry)):
			carry = b.unit
		if front and (tank == null or unit_power(b.unit) > unit_power(tank)):
			tank = b.unit
	while p.items.size() > 0 and p.board.size() > 0:
		var id: String = p.items[0]
		var offense: bool = Defs.item_base(id) in OFFENSE_ITEMS
		var want = carry if offense else tank
		var carriers: Array = p.board.filter(func(b): return Game.can_equip(b.unit, id))
		if carriers.is_empty():
			break
		carriers.sort_custom(func(a, b):
			return _item_fit(a.unit, id, want) > _item_fit(b.unit, id, want))
		carriers[0].unit.items.append(p.items.pop_front())
		Game.merge_items(carriers[0].unit.items)

static func _item_fit(u: Dictionary, id: String, want) -> float:
	var s := unit_power(u)
	if id in u.items: s += 1000.0
	if want != null and u.uid == want.uid: s += 100.0
	return s

## 악몽: 다음 상대가 나(사람)면, 라운드 시작에 본 내 보드를 상대로 캐리 모서리 두 곳을 미리 싸워 보고 나은 쪽을 쓴다
static func counter_side(p: Dictionary, units: Array, scout: Array, seed: int) -> int:
	if scout.is_empty():
		return int(ai(p).get("side", 0))
	var best_side := 0
	var best := -INF
	for side in [0, 6]:
		var score := 0.0
		for k in 1:
			var team := {"placed": place_smart(units, side), "augments": p.augments, "opposing_boss": {}, "overload": p.overload}
			var r := Combat.create(team, {"placed": scout, "augments": []}, seed + k * 7919).quiet().run_to_end()
			score += (100.0 if r.winner == 0 else 0.0) + r.survivors_damage(0) * 3.0 - r.survivors_damage(1) * 3.0
		if score > best:
			best = score
			best_side = side
	return best_side

# ───────── 증강 ─────────

## 봇 증강. 보통·쉬움은 예전처럼 아무거나, 어려움 이상은 사람과 같은 방식으로 받은 셋 중 가장 좋은 것.
static func pick_augment(p: Dictionary, stage: int, rng: Rng) -> String:
	if not brain(p).get("augs", false):
		return Defs.AUGMENTS[rng.randi_below(Defs.AUGMENTS.size())].id
	var tier := 1 if stage == 2 else (2 if stage == 3 else 3)
	var a: Array = rng.shuffle(Defs.AUGMENTS.filter(func(x): return x.tier == tier and not x.id in p.augments))
	var b: Array = rng.shuffle(Defs.AUGMENTS.filter(func(x): return x.tier != tier and not x.id in p.augments))
	var best := ""
	var bv := -1.0
	for x in (a + b).slice(0, 3):
		var v: float = AUG_VALUE.get(x.id, 4.0)
		if AUG_STYLE.get(str(ai(p).get("style", "")), "") == x.id:
			v += 3.0
		if v > bv:
			bv = v
			best = x.id
	return best if best != "" else Defs.AUGMENTS[0].id
