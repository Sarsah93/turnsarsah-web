# 필드 유닛 카드(숫자+문양)로 최고 포커 족보를 판정한다.
# 와일드 봇(조커, rank 0 / suit "W")은 어떤 카드로든 대체된다.
#  - 와일드 문양은 고정 카드의 다수 문양을 쓴다 (플러시에 유리한 유일한 선택)
#  - 와일드 2장까지 숫자 전수 탐색, 3장째부터는 A로 고정
#  - 빈칸 조커(이레, gap=true)는 이미 있는 숫자가 될 수 없다 → 짝(원페어·풀하우스…)은 못 만들고 스트레이트·플러시만 메운다
class_name Poker
extends RefCounted

const HAND_ORDER := ["HIGH_CARD", "ONE_PAIR", "TWO_PAIR", "THREE_KIND", "STRAIGHT", "FLUSH", "FULL_HOUSE", "FOUR_KIND", "STRAIGHT_FLUSH", "ROYAL_FLUSH"]

static var _cache := {}

static func _suit_of(s: String, merge: bool) -> String:
	if not merge:
		return s
	if s == "D": return "H"
	if s == "C": return "S"
	return s

## cards: Array[Dictionary{rank:int, suit:String}] (≤5장) → {cat, idx, tb}
static func eval_concrete(cards: Array, merge: bool) -> Dictionary:
	var n := cards.size()
	var by_rank := {}
	for i in n:
		var r: int = cards[i].rank
		if not by_rank.has(r):
			by_rank[r] = []
		by_rank[r].append(i)
	var groups: Array = []
	for r in by_rank:
		groups.append([r, by_rank[r]])
	groups.sort_custom(func(a, b): return a[1].size() > b[1].size() or (a[1].size() == b[1].size() and a[0] > b[0]))

	var is_flush := false
	var is_straight := false
	var top := 0
	if n == 5:
		is_flush = true
		var s0 := _suit_of(cards[0].suit, merge)
		for c in cards:
			if _suit_of(c.suit, merge) != s0:
				is_flush = false
				break
		var rs: Array = by_rank.keys()
		rs.sort()
		if rs.size() == 5:
			if rs[4] - rs[0] == 4:
				is_straight = true
				top = rs[4]
			elif rs == [2, 3, 4, 5, 14]:
				is_straight = true
				top = 5
	var all_idx: Array = range(n)
	if is_straight and is_flush:
		return {"cat": 9 if top == 14 else 8, "idx": all_idx, "tb": top}
	var g0: Array = groups[0][1] if groups.size() > 0 else []
	var g1: Array = groups[1][1] if groups.size() > 1 else []
	if g0.size() == 4:
		return {"cat": 7, "idx": g0, "tb": groups[0][0]}
	if g0.size() == 3 and g1.size() >= 2:
		return {"cat": 6, "idx": g0 + g1.slice(0, 2), "tb": groups[0][0] * 20 + groups[1][0]}
	if is_flush:
		var s := 0
		for c in cards: s += c.rank
		return {"cat": 5, "idx": all_idx, "tb": s}
	if is_straight:
		return {"cat": 4, "idx": all_idx, "tb": top}
	if g0.size() == 3:
		return {"cat": 3, "idx": g0, "tb": groups[0][0]}
	if g0.size() == 2 and g1.size() == 2:
		return {"cat": 2, "idx": g0 + g1, "tb": groups[0][0] * 20 + groups[1][0]}
	if g0.size() == 2:
		return {"cat": 1, "idx": g0, "tb": groups[0][0]}
	if n == 0:
		return {"cat": 0, "idx": [], "tb": 0}
	var hi := 0
	for i in n:
		if cards[i].rank > cards[hi].rank:
			hi = i
	return {"cat": 0, "idx": [hi], "tb": cards[hi].rank}

static func _combos(n: int, k: int) -> Array:
	var out: Array = []
	var cur: Array = []
	_rec(0, n, k, cur, out)
	return out

static func _rec(start: int, n: int, k: int, cur: Array, out: Array) -> void:
	if cur.size() == k:
		out.append(cur.duplicate())
		return
	for i in range(start, n):
		cur.append(i)
		_rec(i + 1, n, k, cur, out)
		cur.pop_back()

## cards_in: Array[{uid, rank, suit}], opt: {merge_suits:bool, ban_suit:String}
## → {type, scoring:Array[String], cards:Array[{rank,suit,uid,wild}]}
static func evaluate(cards_in: Array, opt: Dictionary = {}) -> Dictionary:
	var merge: bool = opt.get("merge_suits", false)
	var ban: String = opt.get("ban_suit", "")
	var cards: Array = []
	for c in cards_in:
		if ban != "" and c.suit == ban:
			continue
		cards.append(c)
	var keys: Array = []
	for c in cards:
		keys.append("%s:%d%s%s" % [c.uid, c.rank, c.suit, "g" if c.get("gap", false) else ""])
	keys.sort()
	var key := "|".join(keys) + "#%d%s" % [1 if merge else 0, ban]
	if _cache.has(key):
		return _cache[key]
	if cards.is_empty():
		return {"type": "HIGH_CARD", "scoring": [], "cards": []}

	var k := mini(5, cards.size())
	var best := {}
	for combo in _combos(cards.size(), k):
		var fixed: Array = []
		var wilds: Array = []
		for i in combo:
			var c: Dictionary = cards[i]
			if c.rank == 0:
				wilds.append(c)
			else:
				fixed.append({"uid": c.uid, "rank": c.rank, "suit": c.suit, "wild": false})
		var hands: Array = []
		if wilds.is_empty():
			hands.append(fixed)
		else:
			# 다수 문양
			var cnt := {}
			var rep := {}
			for f in fixed:
				var g := _suit_of(f.suit, merge)
				cnt[g] = cnt.get(g, 0) + 1
				rep[g] = f.suit
			var ws := "S"
			var bc := -1
			for g in cnt:
				if cnt[g] > bc:
					bc = cnt[g]
					ws = rep[g]
			var taken := {}
			for f in fixed:
				taken[f.rank] = true
			var g0: bool = wilds[0].get("gap", false)
			var g1: bool = wilds.size() > 1 and wilds[1].get("gap", false)
			for r0 in range(2, 15):
				if g0 and taken.has(r0):
					continue
				var a := {"uid": wilds[0].uid, "rank": r0, "suit": ws, "wild": true}
				if wilds.size() == 1:
					hands.append(fixed + [a])
				else:
					for r1 in range(r0 if g0 == g1 else 2, 15):
						if g1 and taken.has(r1):
							continue
						if (g0 or g1) and r1 == r0:
							continue
						var h: Array = fixed + [a, {"uid": wilds[1].uid, "rank": r1, "suit": ws, "wild": true}]
						for extra in wilds.slice(2):
							h.append({"uid": extra.uid, "rank": 14, "suit": ws, "wild": true})
						hands.append(h)
		for h in hands:
			var r := eval_concrete(h, merge)
			if best.is_empty() or r.cat > best.cat or (r.cat == best.cat and r.tb > best.tb):
				best = {"cat": r.cat, "tb": r.tb, "chosen": h, "idx": r.idx}
	var scoring: Array = []
	var out_cards: Array = []
	for i in best.idx:
		var c: Dictionary = best.chosen[i]
		scoring.append(c.uid)
		out_cards.append({"rank": c.rank, "suit": c.suit, "uid": c.uid, "wild": c.wild})
	var res := {"type": HAND_ORDER[best.cat], "scoring": scoring, "cards": out_cards}
	if _cache.size() > 4000:
		_cache.clear()
	_cache[key] = res
	return res
