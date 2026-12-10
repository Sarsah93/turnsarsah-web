# 필드 유닛 → 활성 시너지 / 족보
class_name Synergy
extends RefCounted

const THRESHOLDS := [2, 4, 6]
const TRAIT_IDS := ["S", "H", "D", "C", "meadow", "desert", "forest", "cave", "swamp", "lava"]

## placed: Array[{unit:{uid,def,star,items}, hex:Vector2i}]
## → Array[{id, count, level, next}] (count>0, 레벨·개수 내림차순)
static func compute_traits(placed: Array) -> Array:
	var counts := _base_counts(placed)
	var js := _joker_suit_from(counts, placed)
	if js != "":
		counts[js] = counts.get(js, 0) + 1 # 조커 = 만능 카드: 가장 이득인 문양 시너지에 +1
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

static func _base_counts(placed: Array) -> Dictionary:
	var seen := {}
	var counts := {}
	for p in placed:
		var d: Dictionary = Defs.unit(p.unit.def)
		if seen.has(d.id) or d.suit == "W":
			continue
		seen[d.id] = true
		counts[d.suit] = counts.get(d.suit, 0) + 1
		counts[d.sector] = counts.get(d.sector, 0) + 1
	return counts

## 조커가 흉내 낼 문양: 하나 더하면 단계가 오르는 문양 중 개수가 많은 것, 없으면 가장 많은 문양.
## 보드에 조커가 없거나 문양 유닛이 하나도 없으면 "".
static func joker_suit(placed: Array) -> String:
	return _joker_suit_from(_base_counts(placed), placed)

static func _joker_suit_from(counts: Dictionary, placed: Array) -> String:
	var has_joker := false
	for p in placed:
		if p.unit.def == Defs.WILD_ID:
			has_joker = true
			break
	if not has_joker:
		return ""
	var best := ""
	var best_score := -1
	for s in ["S", "H", "D", "C"]:
		var c: int = counts.get(s, 0)
		if c == 0:
			continue
		var score := c + (100 if (c + 1) in THRESHOLDS else 0)
		if score > best_score:
			best_score = score
			best = s
	return best

static func trait_level(traits: Array, id: String) -> int:
	for t in traits:
		if t.id == id:
			return t.level
	return 0

## 증강 '패턴 교란': 완성된 족보를 한 단계 위 족보로 친다. 원래 족보는 "from"에 남긴다(화면 표시용).
static func boost_hand(hand: Dictionary, augments: Array) -> Dictionary:
	if not ("pattern_jam" in augments) or hand.get("cards", []).is_empty():
		return hand
	var i := Defs.HAND_ORDER.find(hand.type)
	if i < 0 or i >= Defs.HAND_ORDER.size() - 1:
		return hand
	var h := hand.duplicate()
	h["from"] = hand.type
	h.type = Defs.HAND_ORDER[i + 1]
	return h

static func compute_hand(placed: Array, opt: Dictionary = {}) -> Dictionary:
	var cards: Array = []
	for p in placed:
		var d: Dictionary = Defs.unit(p.unit.def)
		cards.append({"uid": p.unit.uid, "rank": d.rank, "suit": d.suit, "gap": d.get("gap", false)})
	return Poker.evaluate(cards, opt)
