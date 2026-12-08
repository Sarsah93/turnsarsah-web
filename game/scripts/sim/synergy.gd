# 필드 유닛 → 활성 시너지 / 족보
class_name Synergy
extends RefCounted

const THRESHOLDS := [2, 4, 6]
const TRAIT_IDS := ["S", "H", "D", "C", "meadow", "desert", "forest", "cave", "swamp"]

## placed: Array[{unit:{uid,def,star,items}, hex:Vector2i}]
## → Array[{id, count, level, next}] (count>0, 레벨·개수 내림차순)
static func compute_traits(placed: Array) -> Array:
	var seen := {}
	var counts := {}
	for p in placed:
		var d: Dictionary = Defs.unit(p.unit.def)
		if seen.has(d.id) or d.suit == "W":
			continue
		seen[d.id] = true
		counts[d.suit] = counts.get(d.suit, 0) + 1
		counts[d.sector] = counts.get(d.sector, 0) + 1
	var out: Array = []
	for id in TRAIT_IDS:
		var c: int = counts.get(id, 0)
		if c == 0:
			continue
		var level := 0
		var nxt := -1
		for th in THRESHOLDS:
			if c >= th:
				level += 1
			elif nxt < 0:
				nxt = th
		out.append({"id": id, "count": c, "level": level, "next": nxt})
	out.sort_custom(func(a, b): return a.level > b.level or (a.level == b.level and a.count > b.count))
	return out

static func trait_level(traits: Array, id: String) -> int:
	for t in traits:
		if t.id == id:
			return t.level
	return 0

static func compute_hand(placed: Array, opt: Dictionary = {}) -> Dictionary:
	var cards: Array = []
	for p in placed:
		var d: Dictionary = Defs.unit(p.unit.def)
		cards.append({"uid": p.unit.uid, "rank": d.rank, "suit": d.suit})
	return Poker.evaluate(cards, opt)
