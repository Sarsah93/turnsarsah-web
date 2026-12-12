# 게임 진행 상태 (오토로드: Game)
# 화면 흐름: title → map → game(준비/전투/증강/드래프트) → result
# 모든 규칙 로직은 여기와 scripts/sim 에 있고, 화면(view/ui)은 상태를 읽어 그리기만 한다.
extends Node

signal changed                       # 상태가 바뀜 → UI 갱신
signal screen_changed(screen: String)
signal banner(data: Dictionary)      # {title, sub, color, kind, secs}
signal combat_started
signal combat_finished
signal item_upgraded(player_idx: int, id: String) # 같은 아이템 두 개가 합쳐짐
signal talk_requested(scenes: Array, done: Callable) # 스토리 대화 장면 보여 주기

var variant := "classic"              # 그랜드 테이블 모드 (Defs.VARIANTS)
var set_no := 1                      # 트리플 크라운: 지금 몇 번째 판(세트)인지
var set_winner := -1                 # 트리플 크라운: 방금 끝난 세트의 1등 자리
var mode := "arena"                  # arena | story | online (서버에 붙은 클라이언트) | server (서버의 방)
var me_idx := 0                      # 내 자리 (온라인에서는 서버가 정해 줌)
var my_team := 0                     # 지금 전투에서 내 팀 (온라인에서 1팀이면 판을 돌려서 보여 줌)
var net_winner := -2                 # 온라인: 서버가 정한 이번 전투 결과(내 팀 기준 0/1/-1). -2 = 없음
var net_done_sent := false
var augment_wait := false            # 온라인: 증강을 골랐고 다른 사람을 기다리는 중
var story := {}                      # 스토리 진행 중: {id, ch, spec, round, lives, losses, enemy, snap, met, result}
var talking := false                 # 대화 장면이 떠 있음 (진행 멈춤)

var screen := "title"
var phase := "intro"                 # planning | combat | augment | draft | intro
var stage := 1
var round := 1
var info: Dictionary = Defs.round_info(1, 1)
var timer := 0.0
var players: Array = []              # Array[Dictionary]
var pool: Dictionary = {}
var combat: Combat = null
var opponent: Variant = null         # int | "creep" | "boss"
var boss: Dictionary = {}
var ban_suit := "H" # 첫 보스(고블린 로드) '문양 금지' 규칙의 문양. 판마다 무작위, 스토리는 설정대로 늘 ♥

## 이번 판 보스 정보 (금지 문양처럼 판마다 정해지는 값을 붙여서)
func boss_at(st: int) -> Dictionary:
	var b: Dictionary = _endless_boss(st) if is_endless() and st >= 2 else Defs.boss_for_stage(st).duplicate()
	if b.get("rule", "") == "BAN_SUIT":
		b.ban = ban_suit
	return b

## 보스 규칙 문구. 문양 금지는 그 판의 문양을 넣는다 (b.ban 이 없으면 스토리 = ♥)
static func boss_rule_text(b: Dictionary) -> String:
	var rule: String = b.get("rule", "")
	if rule == "BAN_SUIT":
		var s: String = b.get("ban", "H")
		return TranslationServer.translate("BOSS_RULE_BAN_SUIT") % [Defs.SUIT_GLYPH[s], TranslationServer.translate("SUIT_NAME_" + s)]
	return TranslationServer.translate("BOSS_RULE_" + rule)
var enemy_board: Array = []
var augment_choices: Array = []
var aug_rerolls := 0                  # 은총 고르기: 남은 무료 다시 뽑기
var draft: Array = []                # [{def, item, taken_by}]
var selected := ""
var joker_pick := ""                # 조커 합성 대체: 바꿀 대상을 고르는 중인 조커 uid
var draft_sel := -1                 # 셔플 게이트: 눌러서 살펴보는 중인 칸(확정 전)
var speed := 1.0
const ONLINE_SPEED := 2.0 # 온라인: 모두 같은 판을 공유하므로 전투 속도는 x2 고정(멈춤도 없음)
var seed := 1
var rng := Rng.new(1)
var freeze := false                  # 목업 촬영용: 시간 정지
var paused := false                  # 일시정지 창이 열려 있음
var hand_shown := ""                 # 마지막으로 공개 연출을 보여 준 족보 (바뀔 때만 다시)
var timer_held := 0.0                # >0 = 안내 말풍선이 준비 시간을 붙잡는 중 (타이머에 일시정지 표시)
var hitstop := 0.0                   # 치명타 순간 아주 짧게 멈춤(타격감)
var combat_end_wait := -1.0
# 이번 판 기록 (결과 화면 MVP·등수 그래프)
var history: Array = []              # 라운드마다 {label, place[8], hp[8]}
var game_t0 := 0                     # 이번 판을 시작한 시각(ms) — 판 길이 통계용
var unit_dmg := {}                   # 내 유닛 종류 → 이번 판 준 피해 합
var unit_taken := {}                 # 내 유닛 종류 → 받은 피해 합
var draft_wait := -1.0
var _accum := 0.0

# ───────────────────────── 헬퍼 ─────────────────────────
func me() -> Dictionary:
	return players[me_idx]

func is_online() -> bool:
	return mode == "online"

## 화면에 쓸 이름: 나 / 온라인 닉네임 / 봇 이름
func pname(p: Dictionary) -> String:
	if p.idx == me_idx:
		return tr("PLAYER_YOU")
	var n: String = p.get("name", "")
	return n if n != "" else tr(p.name_key)

func is_me(p: Dictionary) -> bool:
	return p.idx == me_idx

## 내 팀 기준 상대 팀
func their_team() -> int:
	return 1 - my_team

func is_story() -> bool:
	return mode == "story" and not story.is_empty()

## 상점 없이 주어진 유닛으로만 싸우는 스토리 판 (퍼즐·이벤트·최종전)
func is_puzzle() -> bool:
	return is_story() and Story.is_battle_only(story.spec)

## 지금 판의 땅 (배경·보드 색·음악)
func sector() -> String:
	if is_story():
		return str(story.spec.get("sector", Story.chapter(story.ch).sector))
	if is_endless() and stage >= 2:
		return Defs.BOSSES[(stage - 2) % Defs.BOSSES.size()].sector
	return Defs.sector_for_stage(stage)

## 원정 스테이지가 정한 계절("" = 오늘 날짜대로)
func story_season() -> String:
	return str(story.spec.get("season", "")) if is_story() and story.get("spec") is Dictionary else ""

## 준비 단계에 미리 보여 줄 상대 진영. [] = 없음(대전 상대·어두운 판)
func preview_board() -> Array:
	if is_story():
		return [] if story.spec.get("dark", false) else story.enemy
	if info.kind == "boss":
		return boss_board(boss_at(stage))
	if info.kind == "creep":
		return creep_board(info.round)
	if info.kind == "endless":
		return endless_board(stage, round)
	return []

static func find_unit(p: Dictionary, uid: String) -> Dictionary:
	for i in p.bench.size():
		var u = p.bench[i]
		if u != null and u.uid == uid:
			return {"unit": u, "where": "bench", "index": i}
	for i in p.board.size():
		if p.board[i].unit.uid == uid:
			return {"unit": p.board[i].unit, "where": "board", "index": i}
	return {}

static func make_unit(def_id: String, star: int = 1, items: Array = [], prefix := "u") -> Dictionary:
	return {"uid": Rng.new_uid(prefix), "def": def_id, "star": star, "items": items.duplicate()}

static func sell_value(u: Dictionary) -> int:
	var c: int = Defs.unit(u.def).cost
	# 들인 장수만큼 + 합성 보너스(★2 +1, ★3 +2). 이번 라운드에 막 합성한 유닛은 보너스 없음(사서 바로 팔기 방지)
	var copies := int(pow(Defs.MERGE_COPIES, int(u.star) - 1))
	return c * copies + merge_bonus(u)

static func merge_bonus(u: Dictionary) -> int:
	if u.get("fresh", false):
		return 0
	return int(u.star) - 1

func _init_pool() -> Dictionary:
	var p := {}
	for d in Defs.units:
		p[d.id] = Defs.pool_size(d)
	p[Defs.WILD_ID] = 6
	if Defs.season2:
		p[Defs.IRRY_ID] = 4
	return p

func _roll_shop(p: Dictionary) -> Array:
	var odds: Array = Defs.shop_odds(p.level)
	var joker_chance := 0.08 if "bottom_deal" in p.augments else (0.03 if p.level >= 4 else 0.0)
	var out: Array = []
	var boost := {} # 3성 이상 가진 유닛: 같은 코스트 안에서 나올 가중치 OWNED3_ODDS 배
	if Defs.OWNED3_ODDS != 1.0:
		for u in p.bench:
			if u != null and int(u.star) >= 3: boost[u.def] = true
		for b in p.board:
			if int(b.unit.star) >= 3: boost[b.unit.def] = true
	for i in 5:
		if rng.next() < joker_chance and pool[Defs.WILD_ID] > 0:
			out.append(Defs.WILD_ID)
			pool[Defs.WILD_ID] -= 1
			continue
		# 시즌 2: 두 번째 조커 이레 (레벨 3부터, 와일디보다 조금 자주)
		if Defs.season2 and p.level >= 3 and rng.next() < 0.04 and pool.get(Defs.IRRY_ID, 0) > 0:
			out.append(Defs.IRRY_ID)
			pool[Defs.IRRY_ID] -= 1
			continue
		var r := rng.next()
		var cost := 1
		for c in 5:
			if r < odds[c]:
				cost = c + 1
				break
			r -= odds[c]
		var cands: Array = Defs.units.filter(func(d): return d.cost == cost and pool.get(d.id, 0) > 0)
		if cands.is_empty():
			cands = Defs.units.filter(func(d): return pool.get(d.id, 0) > 0 and d.cost <= cost)
		if cands.is_empty():
			out.append(null)
			continue
		var total := 0.0
		for d in cands:
			total += pool.get(d.id, 0) * (Defs.OWNED3_ODDS if boost.has(d.id) else 1.0)
		var w := rng.next() * total
		var pick: Dictionary = cands[0]
		for d in cands:
			w -= pool.get(d.id, 0) * (Defs.OWNED3_ODDS if boost.has(d.id) else 1.0)
			if w <= 0:
				pick = d
				break
		pool[pick.id] -= 1
		out.append(pick.id)
	return out

func _return_shop(shop: Array) -> void:
	for id in shop:
		if id != null:
			pool[id] = pool.get(id, 0) + 1

func _return_unit(u: Dictionary) -> void:
	# 조커가 풀에 없던 카드까지 '흉내 낸' 몫(jk_debt)은 돌려주지 않는다 → 풀이 원래 수보다 늘지 않음
	pool[u.def] = pool.get(u.def, 0) + maxi(0, copies_of(u) - int(u.get("jk_debt", 0)))

## 지난 라운드에 합성해 아직 가진 유닛의 합성 보너스(합성 1번 = MERGE_GOLD)를 주고 '막 합성' 표시를 지운다
static func _settle_merges(p: Dictionary) -> int:
	var g := 0
	var all: Array = p.bench.filter(func(u): return u != null)
	for b in p.board:
		all.append(b.unit)
	for u in all:
		g += int(u.get("pend", 0)) * Defs.MERGE_GOLD
		u.erase("pend")
		u.erase("fresh")
	p.gold += g
	return g

## 이 유닛에 들어간 카드 장수(★1 = 1, ★2 = 2, ★3 = 4, ★4 = 8)
static func copies_of(u: Dictionary) -> int:
	return int(pow(Defs.MERGE_COPIES, int(u.star) - 1))

# ───────────────────────── 조커 '합성 대체' ─────────────────────────
## 대기석의 조커를 다른 유닛(코스트 JOKER_SUB_MAX_COST 이하)과 같은 유닛으로 바꿀 수 있나. 안 되면 이유 문자열 키
func joker_sub_error(p: Dictionary, joker_uid: String, target_uid: String) -> String:
	if phase == "combat":
		return "MSG_JOKER_NO_COMBAT"
	if is_puzzle() or talking:
		return "MSG_JOKER_NO_COMBAT"
	var j := find_unit(p, joker_uid)
	if j.is_empty() or j.unit.def != Defs.WILD_ID:
		return "MSG_JOKER_PICK"
	var t := find_unit(p, target_uid)
	if t.is_empty() or t.unit.def == Defs.WILD_ID:
		return "MSG_JOKER_PICK"
	if Defs.unit(t.unit.def).cost > Defs.JOKER_SUB_MAX_COST:
		return "MSG_JOKER_COST"
	# (예전엔 공용 풀에 카드가 조커 별 수만큼 남아 있어야 했다 → 내 상점에 보이는데도 '남은 카드 없음'이 뜨던 원인.
	#  이제 풀이 모자라면 있는 만큼만 가져가고 나머지는 jk_debt 로 기록한다)
	return ""

## 바꿀 수 있는 대상 uid 목록 (정보창에서 빛내기용)
func joker_targets(p: Dictionary, joker_uid: String) -> Array:
	var out: Array = []
	for u in p.bench:
		if u != null and joker_sub_error(p, joker_uid, u.uid) == "":
			out.append(u.uid)
	for b in p.board:
		if joker_sub_error(p, joker_uid, b.unit.uid) == "":
			out.append(b.unit.uid)
	return out

func joker_sub(joker_uid: String, target_uid: String, p: Dictionary = {}) -> void:
	var mine := p.is_empty()
	if mine:
		p = me()
		if is_online():
			var e0 := joker_sub_error(p, joker_uid, target_uid)
			if e0 != "":
				Audio.sfx("error")
				show_banner(tr(e0), "", "#7a6d8f", "info", 1.4)
				return
			Net.act("joker", [joker_uid, target_uid])
			return
	var err := joker_sub_error(p, joker_uid, target_uid)
	if err != "":
		if mine:
			Audio.sfx("error")
			show_banner(tr(err), "", "#7a6d8f", "info", 1.4)
		return
	var j := find_unit(p, joker_uid)
	var t := find_unit(p, target_uid)
	var n := copies_of(j.unit)
	var take := mini(n, maxi(0, int(pool.get(t.unit.def, 0))))
	pool[t.unit.def] = int(pool.get(t.unit.def, 0)) - take
	pool[Defs.WILD_ID] = pool.get(Defs.WILD_ID, 0) + maxi(0, n - int(j.unit.get("jk_debt", 0)))
	var nu := make_unit(t.unit.def, int(j.unit.star), j.unit.items)
	if n - take > 0:
		nu["jk_debt"] = n - take
	for k in ["fresh", "pend"]: # 이번 라운드에 합친 조커였다면 그 표시도 이어받음
		if j.unit.has(k):
			nu[k] = j.unit[k]
	_dress(p, nu)
	if j.where == "board": # 보드 위 조커는 그 칸에서 바로 바뀜(대기석이 꽉 차도 쓸 수 있게)
		p.board[j.index].unit = nu
	else:
		p.bench[j.index] = nu
	if selected == joker_uid:
		selected = nu.uid
	if mine:
		Audio.sfx("draft_pick")
		show_banner(tr("MSG_JOKER_DONE") % Defs.unit_name(nu.def), "", "#a35cff", "info", 1.4)
	_merge_fx(p, _try_merge(p))
	changed.emit()

## 같은 유닛 MERGE_COPIES 개 → 별 업그레이드 (연쇄)
static func _try_merge(p: Dictionary) -> String:
	var merged := ""
	for guard in 16: # 8장 → ★4 까지 연쇄 합성(최대 7번)
		var groups := {}
		for i in p.bench.size():
			var u = p.bench[i]
			if u != null and u.star < Defs.MAX_STAR:
				var k := "%s#%d" % [u.def, u.star]
				if not groups.has(k): groups[k] = []
				groups[k].append({"u": u, "where": "bench", "i": i})
		for i in p.board.size():
			var u: Dictionary = p.board[i].unit
			if u.star < Defs.MAX_STAR:
				var k := "%s#%d" % [u.def, u.star]
				if not groups.has(k): groups[k] = []
				groups[k].append({"u": u, "where": "board", "i": i})
		var g: Array = []
		for k in groups:
			if groups[k].size() >= Defs.MERGE_COPIES:
				g = groups[k]
				break
		if g.is_empty():
			break
		var three: Array = g.slice(0, Defs.MERGE_COPIES)
		three.sort_custom(func(a, b): return a.where == "board" and b.where != "board")
		var keep: Dictionary = three[0]
		var items: Array = []
		for e in three:
			items.append_array(e.u.items)
		merge_items(items)
		items.sort_custom(func(a, b): return Defs.item_tier(a) > Defs.item_tier(b))
		var up := make_unit(keep.u.def, keep.u.star + 1, items.slice(0, 3))
		var debt := 0
		for e in three:
			debt += int(e.u.get("jk_debt", 0))
		if debt > 0: # 조커가 흉내 낸 몫은 합쳐도 이어진다(팔 때 풀로 안 돌아감)
			up["jk_debt"] = debt
		_dress(p, up)
		for extra in items.slice(3): # 칸이 넘치는 아이템은 버리지 않고 전리품으로 돌려준다
			give_item(p, extra)
		var remove := {}
		for e in three:
			remove[e.u.uid] = true
		for i in p.bench.size():
			if p.bench[i] != null and remove.has(p.bench[i].uid):
				p.bench[i] = null
		var keep_hex = p.board[keep.i].hex if keep.where == "board" else null
		p.board = p.board.filter(func(b): return not remove.has(b.unit.uid))
		if keep_hex != null:
			p.board.append({"unit": up, "hex": keep_hex})
		else:
			p.bench[p.bench.find(null)] = up
		up.fresh = true # 다음 라운드부터 판매 보너스
		var pend := 1 # 합성 1번 = 1골드. 다음 라운드 시작 때 아직 가지고 있으면 준다(바로 팔아 버는 일 방지)
		for e in three:
			pend += int(e.u.get("pend", 0))
		up.pend = pend
		merged = up.uid
	return merged

## 같은 아이템(같은 단계) 두 개를 한 단계 위로 합친다(연쇄 포함). 배열을 직접 고치고, 새로 생긴 아이템 id 목록을 돌려준다.
static func merge_items(arr: Array) -> Array:
	var ups: Array = []
	var again := true
	while again:
		again = false
		for i in arr.size():
			var t := Defs.item_tier(arr[i])
			if t >= Defs.ITEM_MAX_TIER:
				continue
			var j := arr.find(arr[i], i + 1)
			if j >= 0:
				arr.remove_at(j)
				arr[i] = Defs.item_id(Defs.item_base(arr[i]), t + 1)
				ups.append(arr[i])
				again = true
				break
	return ups

## 전리품 받기: 가방에 넣고 짝이 맞으면 바로 합친다
static func give_item(p: Dictionary, id: String) -> Array:
	p.items.append(id)
	return merge_items(p.items)

## 유닛이 이 아이템을 더 낄 수 있나: 빈 칸이 있거나, 같은 아이템과 합쳐질 때
static func can_equip(u: Dictionary, id: String) -> bool:
	return u.items.size() < 3 or (Defs.item_tier(id) < Defs.ITEM_MAX_TIER and id in u.items)

func _gain_item(p: Dictionary, id: String) -> void:
	var ups := give_item(p, id)
	if p.human:
		Audio.sfx("item_up" if not ups.is_empty() else "item_get")
		Records.see("item", Defs.item_base(id))
	if p.human and not ups.is_empty():
		item_upgraded.emit(p.idx, ups[-1])

## 그 플레이어가 끼운 스킨을 유닛에 입힌다 (보이는 것만)
static func _dress(p: Dictionary, u: Dictionary) -> void:
	var sk: String = p.get("skins", {}).get(u.def, "")
	if sk != "":
		u.skin = sk
	else:
		u.erase("skin")

static func _add_unit(p: Dictionary, def_id: String) -> bool:
	var slot: int = p.bench.find(null)
	var inst := make_unit(def_id)
	_dress(p, inst)
	if slot < 0:
		# 대기석이 가득 차도, 들어오자마자 합성돼 자리가 생기면 허용 (대기석·보드의 같은 ★1이 MERGE_COPIES-1 장 이상)
		var same := 0
		for u in p.bench:
			if u != null and u.def == def_id and u.star == 1: same += 1
		for b in p.board:
			if b.unit.def == def_id and b.unit.star == 1: same += 1
		if same < Defs.MERGE_COPIES - 1:
			return false
		p.bench.append(inst) # 잠깐 넘치는 칸에 두고 합성
		_merge_fx(p, _try_merge(p))
		# 넘친 칸 정리: 다른 유닛 자리는 그대로 두고, 남은 유닛이 있으면 빈 칸으로 옮긴다
		while p.bench.size() > Defs.BENCH_SIZE:
			var last = p.bench.pop_back()
			if last != null:
				var k: int = p.bench.find(null)
				if k < 0: # 일어나면 안 되지만, 유닛을 잃지 않게
					p.bench.append(last)
					break
				p.bench[k] = last
		return true
	p.bench[slot] = inst
	_merge_fx(p, _try_merge(p))
	return true

## 사람 플레이어의 합성 순간: 소리·진동 (★4 는 더 크게)
static func _merge_fx(p: Dictionary, merged: String) -> void:
	if merged == "" or not p.get("human", false):
		return
	# merged = 합쳐진 유닛의 uid
	var top := 2
	var def := ""
	for u in p.bench:
		if u != null and u.uid == merged:
			top = u.star
			def = u.def
	for b in p.board:
		if b.unit.uid == merged:
			top = b.unit.star
			def = b.unit.def
	Audio.sfx("merge4" if top >= 4 else "merge", 1.0 + 0.06 * (top - 2))
	if def != "":
		Audio.babble(def, "happy")
	Settings.vibrate(30 if top < 4 else 60)

static func _free_hex(p: Dictionary, prefer_front: bool) -> Variant:
	var rows := [0, 1, 2, 3] if prefer_front else [3, 2, 1, 0]
	for r in rows:
		for c in [3, 2, 4, 1, 5, 0, 6]:
			var taken := false
			for b in p.board:
				if b.hex == Vector2i(c, r):
					taken = true
					break
			if not taken:
				return Vector2i(c, r)
	return null

static func _is_front(def_id: String) -> bool:
	var role: String = Defs.unit(def_id).role
	return role == "tank" or role == "fighter"

# ───────────────────────── 봇 AI ─────────────────────────
static func _bot_value(p: Dictionary, def_id: String) -> float:
	var d: Dictionary = Defs.unit(def_id)
	var v: float = d.cost
	if d.suit == p.favor_suit: v += 3
	if d.sector == p.favor_sector: v += 3
	var owned := 0
	for u in p.bench:
		if u != null and u.def == def_id: owned += 1
	for b in p.board:
		if b.unit.def == def_id: owned += 1
	v += owned * 2.5
	if def_id == Defs.WILD_ID: v += 4
	return v

static func _bot_arrange(p: Dictionary) -> void:
	var all := _owned_units(p)
	var br := BotBrain.brain(p)
	var k := mini(int(p.level), all.size())
	var on: Array
	if br.smart and br.get("board", true):
		on = BotBrain.choose_board(all, k, p.get("augments", []))
	else:
		var score := func(u): return Defs.unit(u.def).cost * u.star * u.star + _bot_value(p, u.def) * 0.1
		all.sort_custom(func(a, b): return score.call(a) > score.call(b))
		on = all.slice(0, k)
	var rest: Array = all.filter(func(u): return not u in on)
	if br.smart and br.get("place", true):
		p.board = BotBrain.place_smart(on, int(BotBrain.ai(p).get("side", 0)))
	else:
		var loose: bool = BotBrain.diff(p) == "easy" # 쉬움: 역할 생각 없이 앞에서부터 채운다
		p.board = []
		for u in on:
			var hx = _free_hex(p, loose or _is_front(u.def))
			if hx != null:
				p.board.append({"unit": u, "hex": hx})
	p.bench = []
	for i in Defs.BENCH_SIZE:
		p.bench.append(rest[i] if i < rest.size() else null)
	merge_items(p.items)
	if br.smart and br.get("items", true):
		BotBrain.give_items_smart(p)
		return
	while p.items.size() > 0 and p.board.size() > 0:
		var id: String = p.items[0]
		var carriers: Array = p.board.filter(func(b): return can_equip(b.unit, id))
		if carriers.is_empty():
			break
		# 같은 아이템을 든 유닛이 있으면 그쪽에 합치고, 아니면 가장 비싼 유닛에게
		carriers.sort_custom(func(a, b):
			var sa: int = (1000 if id in a.unit.items else 0) + Defs.unit(a.unit.def).cost * a.unit.star
			var sb: int = (1000 if id in b.unit.items else 0) + Defs.unit(b.unit.def).cost * b.unit.star
			return sa > sb)
		carriers[0].unit.items.append(p.items.pop_front())
		merge_items(carriers[0].unit.items)

## 봇: 대기석 조커로 바로 합성이 되는 유닛이 있으면 바꾼다
func _bot_joker(p: Dictionary) -> void:
	for guard in 3:
		var done := false
		for u in p.bench:
			if u == null or u.def != Defs.WILD_ID:
				continue
			for tid in joker_targets(p, u.uid):
				var t := find_unit(p, tid)
				if int(t.unit.star) == int(u.star):
					joker_sub(u.uid, tid, p)
					done = true
					break
			if done:
				break
		if not done:
			return

func _bot_turn(p: Dictionary) -> void:
	var br := BotBrain.brain(p)
	var smart: bool = br.smart
	var target := BotBrain.target_level(p, stage)
	var keep := BotBrain.reserve(p, stage) if smart else 0
	if not BotBrain.hold_level(p, stage):
		while p.level < target and p.level < max_level(p) and p.gold >= Defs.XP_COST + maxi(2, keep):
			p.gold -= Defs.XP_COST
			_gain_xp(p, 4)
			keep = BotBrain.reserve(p, stage) if smart else 0
	var base_units: Array = []
	var base_score := 0.0
	var gains := {}
	var dirty := true # 산 게 없으면 지금 고를 수 있는 최선의 보드도 그대로
	for rolls in int(br.rolls) + 1:
		var buyable: Array = []
		for i in p.shop.size():
			var id = p.shop[i]
			if id != null and Defs.unit(id).cost <= p.gold:
				buyable.append({"id": id, "i": i})
		# 어려움 이상: 지금 고를 수 있는 최선의 보드에 이 유닛이 들어가면 얼마나 세지나도 따진다
		if smart and dirty and not buyable.is_empty():
			dirty = false
			gains = {}
			base_units = BotBrain.choose_board(_owned_units(p), p.level, p.augments)
			base_score = BotBrain.board_score(base_units, p.augments)
		var vals := {}
		for x in buyable:
			if not gains.has(x.id):
				gains[x.id] = BotBrain.buy_gain(p, x.id, base_units, base_score)
			vals[x.i] = BotBrain.value(p, x.id, gains[x.id])
		buyable.sort_custom(func(a, b): return vals[a.i] > vals[b.i])
		for x in buyable:
			var d: Dictionary = Defs.unit(x.id)
			var count: int = p.board.size() + p.bench.filter(func(u): return u != null).size()
			if p.gold < d.cost:
				continue
			if count >= p.level + 4 and vals[x.i] < 6:
				continue
			# 이자 구간을 지킨다: 합성이 되거나 보드가 비었거나 크게 세지는 유닛만 예외
			if smart and p.gold - d.cost < BotBrain.reserve(p, stage) and BotBrain._owned(p, x.id) == 0 and count >= p.level and vals[x.i] < 12:
				continue
			if _add_unit(p, d.id):
				p.gold -= d.cost
				p.shop[x.i] = null
				dirty = true
		if rolls >= int(br.rolls):
			break
		var reserve := BotBrain.reserve(p, stage)
		if p.gold >= reserve + Defs.REROLL_COST and stage >= int(BotBrain.style(p).roll_from):
			p.gold -= Defs.REROLL_COST
			p.rerolls = int(p.get("rerolls", 0)) + 1
			_return_shop(p.shop)
			p.shop = _roll_shop(p)
		else:
			break
	if br.joker:
		_bot_joker(p)
	_bot_arrange(p)
	if br.counter and p.get("scout", []).size() > 0 and me().get("next_opp", -1) == p.idx:
		var units: Array = p.board.map(func(b): return b.unit)
		var side := BotBrain.counter_side(p, units, p.scout, seed + stage * 100 + round)
		p.board = BotBrain.place_smart(units, side)
	p.erase("scout")

static func _owned_units(p: Dictionary) -> Array:
	var all: Array = []
	for b in p.board: all.append(b.unit)
	for u in p.bench:
		if u != null: all.append(u)
	return all

## 최대 레벨 (엔드리스 딜은 12, 선물로 더 올릴 수 있음)
static func max_level(p: Dictionary) -> int:
	return int(p.get("cap", Defs.MAX_LEVEL))

static func _gain_xp(p: Dictionary, n: int) -> void:
	if p.level >= max_level(p):
		return
	p.xp += n
	while p.level < max_level(p) and p.xp >= Defs.xp_need(p.level):
		p.xp -= Defs.xp_need(p.level)
		p.level += 1
	if p.level >= max_level(p):
		p.xp = 0

# ───────────────────────── PvE 구성 ─────────────────────────
static func creep_board(r: int) -> Array:
	var lineups := {2: ["slime", "goblin"], 3: ["slime", "goblin", "skink"], 4: ["mummy", "goblin", "skink", "orc_kid"]}
	var ids: Array = lineups.get(r, lineups[4])
	var out: Array = []
	var cols := [3, 2, 4, 3]
	for i in ids.size():
		out.append({"unit": make_unit(ids[i], 1, [], "c"), "hex": Vector2i(cols[i], 0 if i < 2 else 2)})
	return out

static func boss_board(b: Dictionary) -> Array:
	var out: Array = [{"unit": make_unit(b.unit, 2, [], "b"), "hex": Vector2i(3, 1)}]
	var spots := [Vector2i(1, 0), Vector2i(5, 0), Vector2i(2, 0), Vector2i(4, 0), Vector2i(0, 2), Vector2i(6, 2)]
	for i in b.minions.size():
		out.append({"unit": make_unit(b.minions[i], 2 if b.stage >= 4 else 1, [], "m"), "hex": spots[i % spots.size()]})
	return out

## 시작 칩: 1-1 셔플 게이트에는 전투(수입)가 없어서 0이면 1-2에서 아무것도 못 산다
const START_GOLD := 3

## 플레이어 얼굴 아이콘(GameIcon 이름). 예전 저장·예전 서버가 보낸 그림 이모지는 이름으로 바꿔 읽는다.
const _OLD_FACE := {"\U01F916": "face_bot", "\U01F98A": "face_fox", "\U01F430": "face_rabbit", "\U01F43B": "face_bear", "\U01F438": "face_frog", "\U01F984": "face_unicorn", "\U01F427": "face_penguin", "\U01F431": "face_cat"}
static func face(p: Dictionary) -> String:
	var ic := str(p.get("icon", ""))
	if GameIcon.has(ic):
		return ic
	return _OLD_FACE.get(ic, "face_bot")

func _make_player(idx: int) -> Dictionary:
	var prof: Dictionary
	if idx == 0:
		prof = {"key": "PLAYER_YOU", "icon": "face_bot", "color": "#ff5fa2"}
	else:
		prof = Defs.RIVALS[idx - 1]
	var bench: Array = []
	bench.resize(Defs.BENCH_SIZE)
	return {
		"idx": idx, "name_key": prof.key, "icon": prof.icon, "color": prof.color, "human": idx == 0,
		"hp": start_hp(), "gold": START_GOLD, "level": 1, "xp": 0, "bench": bench, "board": [], "items": [], "augments": [],
		"streak": 0, "alive": true, "place": 0, "shop": [], "locked": false,
		"favor_suit": Defs.SUITS[rng.randi_below(4)], "favor_sector": Defs.SECTORS[rng.randi_below(5)],
		"last_hand": "", "overload": 0, "last_result": "",
		"skins": Cosmetics.loadout() if idx == 0 else {},
		"ai": {} if idx == 0 else _bot_ai(idx),
		"lobby": lobby_diff(),
	}

## 이번 판 봇 난이도: 스토리는 늘 보통(스테이지 균형이 보통 봇 기준), 그 밖에는 설정값
func lobby_diff() -> String:
	if mode == "story":
		return "normal"
	var d := str(Settings.get_v("difficulty"))
	return d if d in BotBrain.DIFFS or d == "mixed" else "normal"

## 봇 머리(난이도·성격). 판 rng를 건드리지 않게 씨앗에서 정한다(같은 씨앗 = 같은 성격).
func _bot_ai(idx: int) -> Dictionary:
	if mode == "story":
		return BotBrain.DEFAULT.duplicate()
	var r := Rng.new(seed * 31 + idx * 1009 + set_no)
	var a := BotBrain.make(idx, lobby_diff(), r)
	a["side"] = 0 if r.randi_below(2) == 0 else 6
	return a

static func team_of(p: Dictionary, opposing_boss: Dictionary = {}) -> Dictionary:
	return {"placed": p.board, "augments": p.augments, "opposing_boss": opposing_boss, "overload": p.overload}

static func _income(p: Dictionary, st: int) -> int:
	var base := 3 if st == 1 else 5
	var interest := mini(5, int(p.gold / 10))
	var s := absi(p.streak)
	var streak := 3 if s >= 5 else (2 if s >= 4 else (1 if s >= 2 else 0))
	return base + interest + streak + (1 if p.last_result == "win" and st > 1 else 0)

func my_hand() -> Dictionary:
	var p := me()
	return Synergy.boost_hand(Synergy.compute_hand(p.board, {"merge_suits": "dyschromatopsia" in p.augments}), p.augments)

## 족보 띠 아래 글: 패턴 교란으로 올라갔으면 "원래 족보 → 지금 족보"를 먼저 보여 준다
func hand_banner_sub(hand: Dictionary) -> String:
	var desc := tr("HAND_" + hand.type + "_DESC")
	if hand.has("from"):
		return (tr("LBL_HAND_BOOST") % [tr("HAND_" + hand.from), tr("HAND_" + hand.type)]) + "  ·  " + desc
	return desc

func show_banner(title: String, sub := "", color := "", kind := "info", secs := 2.2) -> void:
	banner.emit({"title": title, "sub": sub, "color": color, "kind": kind, "secs": secs})

func set_paused(p: bool) -> void:
	if paused == p:
		return
	paused = p
	changed.emit()

## 판을 그만두고 타이틀로 (봇 판은 저장하지 않음)
func quit_to_menu() -> void:
	paused = false
	talking = false
	combat = null
	phase = "planning"
	selected = ""
	joker_pick = ""
	draft_sel = -1
	combat_end_wait = -1.0
	draft_wait = -1.0
	if is_story(): # 짧은 런은 라운드 시작마다 저장돼 있어 이어하기로 돌아올 수 있다
		set_screen("story")
		return
	set_screen("title")

func set_screen(s: String) -> void:
	screen = s
	screen_changed.emit(s)
	changed.emit()

# ───────────────────────── 액션 ─────────────────────────
func start_hp() -> int:
	return Defs.variant_hp(variant)

## 패배 피해(스테이지 기본값). 8스테이지부터는 판을 끝내는 큰 피해 = 시작 체력 × 1.5
func stage_damage(st: int) -> int:
	var last := Defs.STAGE_DAMAGE.size() - 1
	if st >= last:
		return roundi(start_hp() * 1.5)
	return Defs.STAGE_DAMAGE[st]

# ───────────────────────── 혼자 하기 자동 저장 ─────────────────────────
# 휴대폰 브라우저가 탭을 강제로 새로고침하면(메모리 부족) 판이 통째로 사라졌다.
# 단계가 바뀔 때마다(준비·증강·셔플 게이트·선물, 전투 직전) 판 전체를 저장하고, 타이틀에서 이어한다.
# 전투 중에 끊기면 그 전투 직전 준비 단계로 돌아온다. 판이 끝나면 지운다.
const RUN_SAVE_VERSION := 1
const RUN_KEYS := ["variant", "set_no", "set_winner", "seed", "stage", "round", "info", "players", "pool", "ban_suit",
	"lives", "gift_choices", "endless_new_best", "history", "unit_dmg", "unit_taken", "augment_choices", "aug_rerolls", "draft", "phase"]
static var run_save_enabled := true

## 지금 판을 저장용 사전으로 (phase 를 주면 그 단계로 저장: 전투 직전 저장은 "planning")
func run_state(p_phase := "") -> Dictionary:
	var d := {"v": RUN_SAVE_VERSION, "rng": rng._a, "uid": Rng._uid_counter, "s2": Defs.season2, "s3": Defs.season3}
	for k in RUN_KEYS:
		var val = get(k)
		d[k] = val.duplicate(true) if val is Dictionary or val is Array else val
	if p_phase != "":
		d.phase = p_phase
	return d

## 저장해 둔 판을 이어할 수 있는지 (버전·시즌이 맞고, 들어 있는 유닛을 지금 게임이 모두 아는지)
static func run_ok(d: Dictionary) -> bool:
	if d.is_empty() or int(d.get("v", 0)) != RUN_SAVE_VERSION:
		return false
	for k in RUN_KEYS:
		if not d.has(k):
			return false
	if not d.phase in ["planning", "augment", "draft", "gift"]:
		return false
	for id in (d.pool as Dictionary):
		if not Defs.unit_map.has(id):
			return false
	return true

## 저장해 둔 판으로 돌아간다
func restore_run(d: Dictionary) -> void:
	mode = "arena"
	story = {}
	talking = false
	me_idx = 0
	for k in RUN_KEYS:
		var val = d[k]
		set(k, val.duplicate(true) if val is Dictionary or val is Array else val)
	rng = Rng.new(0)
	rng._a = int(d.rng)
	Rng._uid_counter = maxi(Rng._uid_counter, int(d.uid)) # 새 유닛 번호가 저장된 유닛과 겹치지 않게
	combat = null
	opponent = null
	boss = {}
	enemy_board = []
	selected = ""
	joker_pick = ""
	draft_sel = -1
	combat_end_wait = -1.0
	draft_wait = -1.0
	paused = false
	hand_shown = ""
	Records.fresh = []
	speed = float(Settings.get_v("speed"))
	if phase == "planning":
		timer = 30.0 if stage == 1 else 40.0
	set_screen("game")
	changed.emit()

func _autosave(p_phase := "") -> void:
	if mode != "arena" or not run_save_enabled or DisplayServer.get_name() == "headless":
		return
	SaveFile.cfg().set_value("arena", "run", run_state(p_phase))
	SaveFile.save()

static func saved_run() -> Dictionary:
	if not run_save_enabled or DisplayServer.get_name() == "headless":
		return {}
	var d = SaveFile.val(SaveFile.cfg(), "arena", "run", {})
	return d if d is Dictionary and run_ok(d) else {}

static func clear_saved_run() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var c := SaveFile.cfg()
	if c.has_section_key("arena", "run"):
		c.erase_section_key("arena", "run")
		SaveFile.save()

## 타이틀의 [이어하기]
func continue_run() -> void:
	var d := saved_run()
	if d.is_empty():
		clear_saved_run()
		return
	restore_run(d)

func new_game(p_seed: int = -1, p_variant := "") -> void:
	mode = "arena"
	if p_variant != "":
		variant = p_variant
	story = {}
	talking = false
	seed = p_seed if p_seed >= 0 else randi()
	rng = Rng.new(seed)
	set_no = 1
	set_winner = -1
	_deal_table()
	unit_dmg = {}
	unit_taken = {}
	Records.fresh = []
	game_t0 = Time.get_ticks_msec()
	speed = float(Settings.get_v("speed"))
	set_screen("game")
	_begin_round()

## 새 판의 테이블: 금지 문양, 카드 더미, 8명, 1-1 라운드
func _deal_table() -> void:
	ban_suit = Defs.SUITS[rng.randi_below(4)]
	pool = _init_pool()
	players = []
	for i in (1 if variant == "endless" else 8):
		players.append(_make_player(i))
	if variant == "endless":
		players[0].cap = int(Defs.VARIANTS.endless.cap)
		lives = int(Defs.VARIANTS.endless.lives)
		gift_choices = []
		endless_new_best = false
	stage = 1
	round = 1
	info = round_at(1, 1)
	combat = null
	opponent = null
	boss = {}
	enemy_board = []
	augment_choices = []
	selected = ""
	combat_end_wait = -1.0
	draft_wait = -1.0
	paused = false
	hand_shown = ""
	history = []

# ───────────────────────── 트리플 크라운 ─────────────────────────
static func crowns(p: Dictionary) -> int:
	return int(p.get("crowns", 0))

## 세트 1등에게 왕관 하나. 끝까지 갈지(3개 모았거나 마지막 세트였는지) 돌려준다
func _crown_award(champ: Dictionary) -> bool:
	champ.crowns = crowns(champ) + 1
	set_winner = champ.idx
	var v: Dictionary = Defs.VARIANTS.crown
	return crowns(champ) >= int(v.crowns) or set_no >= int(v.sets)

## 최종 순위: 왕관이 많은 순, 같으면 마지막 세트 등수 순
func _crown_rank() -> void:
	var ps: Array = players.duplicate()
	ps.sort_custom(func(a, b): return crowns(a) > crowns(b) or (crowns(a) == crowns(b) and a.place < b.place))
	for k in ps.size():
		ps[k].place = k + 1

## 다음 세트로 넘어가도 남는 것 (온라인 서버는 이름·스킨·사람 여부도)
func _keep_between_sets(p: Dictionary) -> Dictionary:
	var k := {"crowns": crowns(p), "lobby": p.get("lobby", "normal")}
	if p.has("ai"):
		k["ai"] = p.ai
	return k

## 다음 세트: 체력·덱·골드는 처음부터, 왕관만 그대로
func next_set() -> void:
	if variant != "crown" or is_online():
		return
	var keep: Array = players.map(func(q): return _keep_between_sets(q))
	set_no += 1
	_deal_table()
	for i in players.size():
		players[i].merge(keep[i], true)
	set_screen("game")
	_begin_round()

## 그랜드 테이블의 모드 고르기 화면에서
func start_variant(v: String) -> void:
	if not Defs.VARIANTS.has(v):
		v = "classic"
	new_game(-1, v)


# ───────────────────────── 엔드리스 딜 ─────────────────────────
# 혼자서 끝없는 스테이지. 1스테이지는 평소처럼(셔플 게이트 + 야생 펫), 2스테이지부터는
# 1~6라운드 떠돌이 패거리(스테이지마다 세짐) · 4라운드 셔플 게이트 · 7라운드 땅의 보스(5땅을 돌며 점점 세짐).
# 체력 대신 목숨 3개(지면 하나씩), 3스테이지마다 선물 셋 중 하나.
const GIFTS := {
	"items": {"icon": "backpack"}, "augment": {"icon": "boon"}, "merge": {"icon": "star"},
	"rerolls": {"icon": "reroll"}, "cap": {"icon": "arrow_up"}, "gold": {"icon": "pouch"}, "life": {"icon": "heart"},
}
const ENDLESS_FREE_REROLLS := 5
var lives := 3
var gift_choices: Array = []

func is_endless() -> bool:
	return variant == "endless" and mode == "arena"

## 이번 판 규칙의 라운드 정보 (엔드리스 딜은 대전 라운드가 떠돌이 패거리, 3스테이지마다 선물)
func round_at(st: int, r: int) -> Dictionary:
	var inf := Defs.round_info(st, r)
	if is_endless() and st >= 2:
		if inf.kind == "pvp":
			inf.kind = "endless"
		inf.gift = r == 1 and st >= 4 and (st - 1) % 3 == 0
	return inf

## 엔드리스 딜 적 세기 배율 (스테이지가 오를수록 한없이)
## 엔드리스 딜에는 봇이 없어서 난이도가 떠돌이 패거리의 힘을 바꾼다
const ENDLESS_DIFF := {"easy": 0.85, "normal": 1.0, "hard": 1.15, "nightmare": 1.3, "mixed": 1.0}

static func endless_power(st: int) -> float:
	var k := maxi(0, st - 3)
	return 1.0 + 0.05 * k + 0.0025 * k * k

## 떠돌이 패거리: 스테이지가 오를수록 수·코스트·별·아이템이 늘어난다. 같은 라운드는 늘 같은 판(미리보기 = 실제)
func endless_board(st: int, r: int) -> Array:
	var g := Rng.new(seed * 131 + st * 977 + r * 7 + 3)
	var n := clampi(st + 2, 3, 9) + (1 if r >= 4 else 0) + clampi((st - 9) / 2, 0, 2)
	var max_cost := clampi(1 + st / 2, 1, 5)
	var min_cost := clampi((st - 5) / 3, 1, 4)
	var defs: Array = Defs.units.filter(func(d): return d.cost <= max_cost and d.cost >= min_cost and d.id != Defs.WILD_ID and d.id != Defs.IRRY_ID)
	var star2 := clampf(0.15 * (st - 2), 0.0, 1.0)
	var star3 := clampf(0.05 * (st - 8), 0.0, 0.7)
	var units: Array = []
	for i in n:
		var d: Dictionary = defs[g.randi_below(defs.size())]
		var x := g.next()
		var star := 3 if x < star3 else (2 if x < star3 + star2 else 1)
		units.append(make_unit(d.id, star, [], "e"))
	for k in maxi(0, (st - 1) * 3 / 2):
		var u: Dictionary = units[g.randi_below(units.size())]
		if u.items.size() < 3:
			u.items.append(Defs.ITEMS[g.randi_below(Defs.ITEMS.size())].id)
	var holder := {"board": []}
	for u in units:
		var hx = _free_hex(holder, _is_front(u.def))
		if hx == null:
			break
		holder.board.append({"unit": u, "hex": hx})
	return holder.board

## 엔드리스 딜의 보스: 2스테이지부터 다섯 땅의 보스가 차례로, 한 바퀴 돌 때마다 더 세게
func _endless_boss(st: int) -> Dictionary:
	var k := st - 2
	var b: Dictionary = Defs.BOSSES[k % Defs.BOSSES.size()].duplicate()
	var lap := k / Defs.BOSSES.size()
	b.power = float(b.power) * (0.8 + 0.25 * lap) * (1.0 + 0.03 * maxi(0, st - 6)) # 첫 바퀴는 목숨을 덜 잃게 조금 약하게
	b.stage = st
	return b

## 선물 고르기: 지금 상황에서 줄 수 있는 것 중 셋
func _roll_gifts() -> Array:
	var ok: Array = ["items", "augment", "rerolls", "cap", "gold"]
	var p := me()
	if p.board.any(func(b): return int(b.unit.star) < 3):
		ok.append("merge")
	if lives < int(Defs.VARIANTS.endless.lives):
		ok.append("life")
	return rng.shuffle(ok).slice(0, 3)

func choose_gift(id: String) -> void:
	if phase != "gift" or not id in gift_choices:
		return
	var p := me()
	Audio.sfx("augment")
	match id:
		"items":
			for i in 2:
				_gain_item(p, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)
		"augment": # 프리즘 은총 셋 중 하나를 고르게 (다시 뽑기 1번). 고르면 choose_augment 가 준비 시간으로 넘긴다
			var offer := Defs.augment_offer(p.augments, 3, rng)
			if not offer.is_empty():
				gift_choices = []
				info.gift = false
				augment_choices = offer
				aug_rerolls = 1
				phase = "augment"
				_autosave()
				changed.emit()
				return
		"merge": # 가장 값진 유닛 하나의 별 하나 올리기
			var best: Dictionary = {}
			var bv := -1.0
			for b in p.board:
				if int(b.unit.star) < 3:
					var v: float = Defs.unit(b.unit.def).cost * pow(Defs.MERGE_COPIES, int(b.unit.star) - 1)
					if v > bv:
						bv = v
						best = b.unit
			if not best.is_empty():
				best.star = int(best.star) + 1
				show_banner(Defs.unit_name(best.def), "★".repeat(best.star), "#ffb21e", "info", 1.6)
		"rerolls":
			p.free_rerolls = int(p.get("free_rerolls", 0)) + ENDLESS_FREE_REROLLS
		"cap":
			p.cap = max_level(p) + 1
		"gold":
			p.gold += 15
		"life":
			lives = mini(lives + 1, int(Defs.VARIANTS.endless.lives))
	gift_choices = []
	info.gift = false
	_begin_round()

## 엔드리스 딜 전투 끝: 지면 목숨 하나, 목숨이 다하면 끝
func _endless_end_combat(c: Combat, my_win: bool) -> void:
	var p := me()
	_apply_result(p, "win" if my_win else ("loss" if c.winner == 1 else "draw"), 0)
	p.hp = start_hp()
	p.gold += c.gold_earned
	if "overload" in p.augments:
		p.overload = p.overload + 1 if p.last_hand == c.hands[0].type else 0
	if my_win:
		if info.kind == "boss":
			for i in 2:
				_gain_item(p, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)
			p.gold += 5
		elif info.kind == "creep" or round in [3, 6]:
			_gain_item(p, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)
	elif c.winner == 1 and stage >= 2: # 1스테이지(몸풀기)는 져도 목숨이 그대로
		lives -= 1
	_track_history()
	combat = null
	combat_end_wait = -1.0
	combat_finished.emit()
	if lives <= 0:
		phase = "intro"
		p.alive = false
		p.place = 1
		var best_before := int(Records.stat("endless_best", 0))
		endless_new_best = stage * 100 + round > best_before
		Records.high("endless_best", float(stage * 100 + round))
		Records.high("endless_best_" + str(p.get("lobby", "normal")), float(stage * 100 + round))
		Records.add("endless_runs")
		Records.check_achievements()
		Telemetry.track("endless_end", {"diff": str(p.get("lobby", "normal")), "reached": stage * 100 + round, "secs": _game_secs()})
		Telemetry.flush(self)
		Records.flush()
		clear_saved_run()
		Audio.sfx("game_over")
		Settings.vibrate(120)
		set_screen("result")
		return
	p.gold += _income(p, stage)
	_gain_xp(p, 2)
	var nr := Defs.next_round(stage, round)
	stage = nr.x
	round = nr.y
	info = round_at(stage, round)
	boss = {}
	enemy_board = []
	Records.flush()
	_begin_round()

var endless_new_best := false

## 기록(스테이지×100 + 라운드) → "12-3"
static func endless_label(v: int) -> String:
	return "%d-%d" % [v / 100, v % 100] if v > 0 else "-"

## 셔플·증강을 고르는 동안은 상점을 닫는다(고른 뒤 새 상점이 열리므로 지금 상점은 곧 버려짐)
func shop_closed() -> bool:
	return phase in ["draft", "augment", "gift"]

func buy(slot: int, p: Dictionary = {}) -> void:
	if is_puzzle() or talking or shop_closed():
		return
	if p.is_empty() and is_online():
		var q := me()
		if q.shop[slot] != null and q.gold >= Defs.unit(q.shop[slot]).cost:
			Audio.sfx("buy")
			Audio.babble(q.shop[slot], "happy")
		else:
			Audio.sfx("error")
		Net.act("buy", [slot])
		return
	if p.is_empty():
		p = me()
	var id = p.shop[slot]
	if id == null:
		return
	var d: Dictionary = Defs.unit(id)
	if p.gold < d.cost:
		Audio.sfx("error")
		return
	if not _add_unit(p, id):
		Audio.sfx("error")
		show_banner(tr("MSG_BENCH_FULL"), "", "", "info", 1.2)
		return
	Audio.sfx("buy")
	Audio.babble(id, "happy")
	p.gold -= d.cost
	p.shop[slot] = null
	changed.emit()

func reroll(p: Dictionary = {}) -> void:
	if is_puzzle() or talking or shop_closed():
		return
	if p.is_empty() and is_online():
		Audio.sfx("reroll" if me().gold >= Defs.REROLL_COST else "error")
		Net.act("reroll", [])
		return
	if p.is_empty():
		p = me()
	var free: bool = "prob_warp" in p.augments and rng.next() < 0.25
	var gifted := not free and int(p.get("free_rerolls", 0)) > 0 # 엔드리스 딜 선물: 공짜 새로고침
	if gifted:
		p.free_rerolls -= 1
		free = true
	if not free and p.gold < Defs.REROLL_COST:
		Audio.sfx("error")
		return
	Audio.sfx("reroll")
	if not free:
		p.gold -= Defs.REROLL_COST
	p.rerolls = int(p.get("rerolls", 0)) + 1
	_return_shop(p.shop)
	p.shop = _roll_shop(p)
	_see_shop()
	if free and not gifted:
		show_banner(tr("AUG_prob_warp"), tr("MSG_FREE_REROLL"), "#8a7aff", "info", 1.0)
	changed.emit()

func buy_xp(p: Dictionary = {}) -> void:
	if is_puzzle() or talking:
		return
	if p.is_empty() and is_online():
		Audio.sfx("xp" if me().gold >= Defs.XP_COST else "error")
		Net.act("buy_xp", [])
		return
	if p.is_empty():
		p = me()
	if p.gold < Defs.XP_COST or p.level >= max_level(p):
		Audio.sfx("error")
		return
	p.gold -= Defs.XP_COST
	var lv0: int = p.level
	_gain_xp(p, 4)
	if p.level > lv0:
		Audio.sfx("levelup")
		Settings.vibrate(25)
	else:
		Audio.sfx("xp")
	changed.emit()

func toggle_lock(p: Dictionary = {}) -> void:
	if p.is_empty():
		p = me()
		if is_online():
			Net.act("lock", [])
	p.locked = not p.locked
	Audio.sfx("lock", 1.0 if p.locked else 0.85)
	changed.emit()

func sell(uid: String, p: Dictionary = {}) -> void:
	if p.is_empty():
		p = me()
		if is_online(): # 바로 보이게 내 쪽에서도 처리하고, 서버 결과가 오면 그걸로 덮는다
			Net.act("sell", [uid])
	var f := find_unit(p, uid)
	if f.is_empty():
		return
	if f.where == "board" and phase == "combat":
		return
	if is_puzzle():
		Audio.sfx("error")
		show_banner(tr("MSG_NO_SELL_PUZZLE"), "", "", "info", 1.4)
		return
	p.gold += sell_value(f.unit)
	Audio.sfx("sell")
	for it in f.unit.items:
		_gain_item(p, it)
	_return_unit(f.unit)
	if f.where == "bench":
		p.bench[f.index] = null
	else:
		p.board.remove_at(f.index)
	if selected == uid:
		selected = ""
	changed.emit()

## dest: {"kind":"board","hex":Vector2i} | {"kind":"bench","i":int}
func move(uid: String, dest: Dictionary, p: Dictionary = {}) -> void:
	if p.is_empty():
		p = me()
		if is_online():
			Net.act("move", [uid, dest])
	var f := find_unit(p, uid)
	if f.is_empty():
		return
	var in_combat := phase == "combat"
	if in_combat and (f.where == "board" or dest.kind == "board"):
		return
	if dest.kind == "board":
		var hx: Vector2i = dest.hex
		if hx.y < 0 or hx.y >= Defs.BOARD_ROWS or hx.x < 0 or hx.x >= Defs.BOARD_COLS:
			return
		var occ := -1
		for i in p.board.size():
			if p.board[i].hex == hx:
				occ = i
		if f.where == "board":
			var mine: Dictionary = p.board[f.index]
			if occ >= 0:
				p.board[occ].hex = mine.hex
			mine.hex = hx
		else:
			if occ >= 0:
				var other: Dictionary = p.board[occ]
				p.board[occ] = {"unit": f.unit, "hex": other.hex}
				p.bench[f.index] = other.unit
			else:
				if p.board.size() >= p.level:
					show_banner(tr("MSG_BOARD_LIMIT") % p.level, tr("MSG_BOARD_LIMIT_SUB"), "", "info", 1.4)
					return
				p.bench[f.index] = null
				p.board.append({"unit": f.unit, "hex": hx})
	else:
		var i: int = dest.i
		var target = p.bench[i]
		if f.where == "bench":
			p.bench[i] = f.unit
			p.bench[f.index] = target
		else:
			var mine: Dictionary = p.board[f.index]
			if target != null:
				p.board[f.index] = {"unit": target, "hex": mine.hex}
			else:
				p.board.remove_at(f.index)
			p.bench[i] = mine.unit
	changed.emit()

func equip(item_idx: int, uid: String, p: Dictionary = {}) -> void:
	if phase == "combat": # 전투 중에는 아이템을 끼울 수 없다
		if p.is_empty():
			Audio.sfx("error")
			show_banner(tr("MSG_NO_EQUIP_COMBAT"), "", "#7a6d8f", "info", 1.4)
		return
	if p.is_empty():
		p = me()
		if is_online():
			Net.act("equip", [item_idx, uid])
	var f := find_unit(p, uid)
	if f.is_empty() or item_idx < 0 or item_idx >= p.items.size():
		return
	var id: String = p.items[item_idx]
	if not can_equip(f.unit, id):
		show_banner(tr("LBL_ITEM_FULL"), "", "#7a6d8f", "round", 1.4)
		return
	f.unit.items.append(id)
	p.items.remove_at(item_idx)
	var ups := merge_items(f.unit.items)
	if not ups.is_empty():
		item_upgraded.emit(p.idx, ups[-1])
		show_banner(tr("LBL_ITEM_UP"), Defs.item_name(ups[-1]), "#ffb21e", "round", 1.8)
	changed.emit()

## 셔플 게이트: 유닛을 눌러 상세정보를 띄운다(바로 데려오지 않음). -1 = 닫기
func select_draft(i: int) -> void:
	var ok := phase == "draft" and i >= 0 and i < draft.size() and draft[i].taken_by == null and draft_wait < 0.0
	draft_sel = i if ok else -1
	if ok:
		selected = ""
	changed.emit()

func select(uid: String) -> void:
	if joker_pick != "": # 조커 합성 대체: 다음에 누른 유닛으로 바꾼다(빈 곳·조커 자신 = 취소 → 조커 정보창 다시)
		var j := joker_pick
		if uid != "" and uid != j:
			var err := joker_sub_error(me(), j, uid)
			if err != "": # 못 바꾸는 유닛: 고르기는 그대로 두고 이유만 알려 줌
				Audio.sfx("error")
				show_banner(tr(err), "", "#7a6d8f", "info", 1.4)
				return
			joker_pick = ""
			joker_sub(j, uid)
			selected = "" # 바꾸고 나면 정보창은 닫는다
			changed.emit()
			return
		cancel_joker_pick()
		return
	selected = uid
	changed.emit()

## 조커 정보창의 [합성 대체]: 누르면 바꿀 유닛 고르기 시작(다시 누르면 취소)
func start_joker_pick(joker_uid: String) -> void:
	joker_pick = "" if joker_pick == joker_uid else joker_uid
	Audio.sfx("ui_click")
	changed.emit()

## 대체 고르기 취소: 조커 정보창을 다시 띄운다
func cancel_joker_pick() -> void:
	if joker_pick == "":
		return
	var j := joker_pick
	joker_pick = ""
	selected = j if not find_unit(me(), j).is_empty() else ""
	Audio.sfx("ui_click")
	changed.emit()

func set_speed(v: float) -> void:
	if is_online():
		return
	speed = v
	changed.emit()

func start_combat() -> void:
	if phase != "planning" or talking:
		return
	if is_online(): # 온라인: [전투!] = 준비 끝. 모두 준비되거나 시간이 다 되면 서버가 시작
		if not me().get("ready", false):
			me().ready = true
			Audio.sfx("ui_click")
			Net.send_ready()
			changed.emit()
		return
	_autosave("planning") # 전투 중에 끊기면 이 준비 단계로 돌아온다(내가 놓은 배치 그대로)
	for q in players:
		if not q.human and q.alive and not q.get("acted", false):
			_bot_turn(q)
		q.erase("acted")
	var p := me()
	# 보드가 비면 벤치에서 자동 배치
	while p.board.size() < p.level and p.bench.any(func(u): return u != null):
		var i: int = -1
		for k in p.bench.size():
			if p.bench[k] != null:
				i = k
				break
		var u: Dictionary = p.bench[i]
		var hx = _free_hex(p, _is_front(u.def))
		if hx == null:
			break
		p.board.append({"unit": u, "hex": hx})
		p.bench[i] = null
	var enemy_setup: Dictionary
	boss = {}
	if is_story():
		var r: Dictionary = story.spec.rounds[story.round]
		enemy_board = story.enemy
		if r.has("boss"):
			boss = Story.boss_def(r)
			opponent = "boss"
			enemy_setup = {"placed": enemy_board, "augments": [], "boss": boss, "npc": Story.npc_share(story.spec)}
		else:
			opponent = "story"
			enemy_setup = {"placed": enemy_board, "augments": [], "power": r.get("power", 1.0), "npc": Story.npc_share(story.spec)}
	elif info.kind == "creep":
		enemy_board = creep_board(info.round)
		opponent = "creep"
		enemy_setup = {"placed": enemy_board, "augments": [], "creep": true}
	elif info.kind == "endless":
		enemy_board = endless_board(stage, round)
		opponent = "endless"
		enemy_setup = {"placed": enemy_board, "augments": [], "power": endless_power(stage) * float(ENDLESS_DIFF.get(p.get("lobby", "normal"), 1.0))}
	elif info.kind == "boss":
		boss = boss_at(stage)
		enemy_board = boss_board(boss)
		opponent = "boss"
		enemy_setup = {"placed": enemy_board, "augments": [], "boss": boss}
	else:
		var others: Array = players.filter(func(q): return q.alive and not q.human)
		var nxt := int(p.get("next_opp", -1))
		var opp: Dictionary = players[nxt] if nxt >= 0 and nxt < players.size() and players[nxt].alive and not players[nxt].human else others[rng.randi_below(others.size())]
		opponent = opp.idx
		var met: Array = p.get("met", [])
		if not opp.idx in met:
			met.append(opp.idx)
		p.met = met
		enemy_board = opp.board
		enemy_setup = team_of(opp)
	combat = Combat.create(team_of(p, boss), enemy_setup, rng.randi_below(1000000000))
	p.last_hand = combat.hands[0].type
	_track_combat_start(p)
	if is_story():
		var defs: Array = []
		for b in p.board:
			defs.append(b.unit.def)
		story.snap = {"hand": combat.hands[0].type if p.board.size() > 0 else "HIGH_CARD", "traits": Synergy.compute_traits(p.board), "units": defs}
	phase = "combat"
	joker_pick = ""
	selected = ""
	combat_end_wait = -1.0
	_accum = 0.0
	Audio.sfx("fight_start")
	combat_started.emit()
	changed.emit()
	if not boss.is_empty():
		show_banner(tr("MSG_BOSS") % Defs.unit_name(boss.unit), boss_rule_text(boss), "#ff5f6d", "boss", 2.6)
	elif p.board.size() > 0:
		var ht: String = combat.hands[0].type
		show_banner(tr("HAND_" + ht), hand_banner_sub(combat.hands[0]), Defs.HAND_BONUS[ht].color, "hand", 2.2)

func _apply_result(p: Dictionary, r: String, survivors: int) -> void:
	p.last_result = r
	if r == "win":
		p.streak = p.streak + 1 if p.streak > 0 else 1
	else:
		p.streak = p.streak - 1 if p.streak < 0 else -1
		p.hp -= stage_damage(stage) + survivors

func end_combat() -> void:
	var c := combat
	if c == null:
		return
	var p := me()
	var my_win := c.winner == 0
	_track_combat_end(c, my_win)
	if is_story():
		_story_end_combat(c, my_win)
		return
	if is_endless():
		_endless_end_combat(c, my_win)
		return
	_apply_result(p, "win" if my_win else ("loss" if c.winner == 1 else "draw"), 0 if my_win else c.survivors_damage(1))
	p.gold += c.gold_earned
	if info.kind == "pvp" and opponent is int:
		var opp: Dictionary = players[opponent]
		_apply_result(opp, "win" if c.winner == 1 else ("loss" if c.winner == 0 else "draw"), 0 if c.winner == 1 else c.survivors_damage(0))
	if info.kind != "pvp" and my_win:
		var drops := 2 if info.kind == "boss" else 1
		for i in drops:
			_gain_item(p, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)
		if info.kind == "boss":
			p.gold += 5
	if "overload" in p.augments:
		p.overload = p.overload + 1 if p.last_hand == c.hands[0].type else 0
	# 나머지 봇 헤드리스 전투
	var fought := {0: true}
	if opponent is int:
		fought[opponent] = true
	_bot_fights(rng.shuffle(players.filter(func(q): return q.alive and not fought.has(q.idx))))
	var living := _eliminate()
	var over: bool = not p.alive or living.size() <= 1
	if over and variant == "crown" and living.size() > 1:
		living = _sim_bots_to_end() # 트리플 크라운: 내가 떨어져도 이번 판의 1등은 가려야 한다
	if over:
		living.sort_custom(func(a, b): return a.hp > b.hp or (a.hp == b.hp and a.idx < b.idx))
		for k in living.size():
			living[k].place = k + 1
	_track_history()
	combat = null
	combat_end_wait = -1.0
	combat_finished.emit()
	if over and variant == "crown":
		phase = "intro"
		var final := _crown_award(players.filter(func(q): return q.place == 1)[0])
		if not final:
			Audio.sfx("game_win" if set_winner == me_idx else "game_over")
			Records.flush()
			set_screen("crown")
			return
		_crown_rank()
	if over:
		phase = "intro"
		_record_game()
		clear_saved_run()
		Audio.sfx("game_win" if p.place == 1 else "game_over")
		Settings.vibrate(120)
		set_screen("result")
		return
	for q in living:
		q.gold += _income(q, stage)
		_gain_xp(q, 2)
	var nr := Defs.next_round(stage, round)
	stage = nr.x
	round = nr.y
	info = round_at(stage, round)
	boss = {}
	enemy_board = []
	Records.flush()
	_begin_round()

## 화면 밖 전투들(봇끼리 / 봇 대 크립·보스)을 한꺼번에 돌린다
func _bot_fights(rest: Array) -> void:
	if info.kind == "pvp":
		var i := 0
		while i < rest.size():
			var a: Dictionary = rest[i]
			var b: Dictionary
			var paired := i + 1 < rest.size()
			if paired:
				b = rest[i + 1]
			else:
				b = players.filter(func(q): return q.alive and q.idx != a.idx)[0]
			var r := Combat.create(team_of(a), team_of(b), rng.randi_below(1000000000)).quiet().run_to_end()
			_apply_result(a, "win" if r.winner == 0 else ("loss" if r.winner == 1 else "draw"), 0 if r.winner == 0 else r.survivors_damage(1))
			if paired:
				_apply_result(b, "win" if r.winner == 1 else ("loss" if r.winner == 0 else "draw"), 0 if r.winner == 1 else r.survivors_damage(0))
			i += 2
	else:
		var bs: Dictionary = boss if info.kind == "boss" else {}
		if info.kind == "boss" and bs.is_empty():
			bs = boss_at(stage)
		for a in rest:
			var enemy: Dictionary
			if info.kind == "boss":
				enemy = {"placed": boss_board(bs), "augments": [], "boss": bs}
			else:
				enemy = {"placed": creep_board(info.round), "augments": [], "creep": true}
			var r := Combat.create(team_of(a, bs), enemy, rng.randi_below(1000000000)).quiet().run_to_end()
			if r.winner != 0:
				a.hp -= stage_damage(stage) + r.survivors_damage(1)
			else:
				give_item(a, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)

## 체력이 바닥난 사람 탈락 처리 → 아직 살아 있는 사람들
func _eliminate() -> Array:
	var alive_n: int = players.filter(func(q): return q.alive and q.hp > 0).size()
	var dying: Array = players.filter(func(q): return q.alive and q.hp <= 0)
	dying.sort_custom(func(a, b): return a.hp < b.hp)
	for k in dying.size():
		var q: Dictionary = dying[k]
		q.alive = false
		q.place = alive_n + dying.size() - k
		q.hp = 0
		for b in q.board: _return_unit(b.unit)
		for u in q.bench:
			if u != null: _return_unit(u)
	return players.filter(func(q): return q.alive)

## 내가 탈락한 뒤 남은 봇들의 판을 화면 없이 끝까지 돌린다 (트리플 크라운에서 이번 판 1등을 가리려고)
func _sim_bots_to_end() -> Array:
	var living: Array = players.filter(func(q): return q.alive)
	var guard := 0
	while living.size() > 1 and guard < 120:
		guard += 1
		living = _sim_bots_round(living)
	return living

## 남은 봇끼리 한 라운드 (서버는 프레임마다 하나씩 나눠 돌린다: 한 방 때문에 서버 전체가 1초 넘게 멈추지 않게)
func _sim_bots_round(living: Array) -> Array:
	if info.kind != "draft": # 방금 싸운 라운드의 수입
		for q in living:
			q.gold += _income(q, stage)
			_gain_xp(q, 2)
	var nr := Defs.next_round(stage, round)
	stage = nr.x
	round = nr.y
	info = Defs.round_info(stage, round)
	boss = {}
	for q in living:
		_settle_merges(q)
	if info.kind == "draft":
		var cands: Array = Defs.units.filter(func(d): return d.cost <= mini(5, stage + 1))
		for q in living:
			_add_unit(q, cands[rng.randi_below(cands.size())].id)
			give_item(q, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)
		return living
	for q in living:
		if info.augment:
			_gain_augment(q, BotBrain.pick_augment(q, stage, rng))
		_return_shop(q.shop)
		q.shop = _roll_shop(q)
		_bot_turn(q)
	_bot_fights(rng.shuffle(living.duplicate()))
	living = _eliminate()
	_track_history()
	return living

## 은총을 얻는다: 목록에 넣고, 고를 때 한 번 받는 것(칩·경험치·와일드 봇)을 준다 (서버도 이것을 쓴다)
func _gain_augment(p: Dictionary, id: String) -> void:
	p.augments.append(id)
	var g: Dictionary = Defs.AUG_ON_GAIN.get(id, {})
	p.gold += int(g.get("gold", 0))
	if g.has("xp"):
		_gain_xp(p, int(g.xp))
	for i in int(g.get("wild", 0)):
		_add_unit(p, Defs.WILD_ID)

## 은총 다시 뽑기 (고를 때마다 무료 1번): 방금 본 셋은 빼고 새로 셋
func reroll_augment() -> void:
	if phase != "augment" or aug_rerolls <= 0 or augment_wait:
		return
	Audio.sfx("reroll")
	if is_online():
		aug_rerolls = 0 # 서버 답이 올 때까지 두 번 누르지 않게
		Net.act("aug_reroll", [])
		changed.emit()
		return
	aug_rerolls -= 1
	augment_choices = Defs.augment_offer(me().augments + augment_choices, Defs.aug_tier_for(stage), rng)
	_autosave()
	changed.emit()

func choose_augment(id: String) -> void:
	if is_online():
		if augment_wait or not id in augment_choices:
			return
		Audio.sfx("augment")
		Records.see("augment", id)
		augment_wait = true
		Net.act("augment", [id])
		changed.emit()
		return
	var p := me()
	Audio.sfx("augment")
	_gain_augment(p, id)
	Records.see("augment", id)
	for q in players:
		if not q.human and q.alive:
			_gain_augment(q, BotBrain.pick_augment(q, stage, rng))
	augment_choices = []
	_to_planning()

func pick_draft(i: int) -> void:
	if phase != "draft" or i < 0 or i >= draft.size() or draft[i].taken_by != null or draft_wait >= 0.0:
		return
	if is_online():
		if draft.any(func(d): return d.taken_by == me_idx):
			return
		draft_sel = -1
		Audio.sfx("draft_pick")
		Audio.babble(draft[i].def, "happy")
		draft[i].taken_by = me_idx # 바로 보이게. 서버가 다른 사람이 먼저 가져갔다고 하면 덮어씀
		Net.act("draft", [i])
		changed.emit()
		return
	var opt: Dictionary = draft[i]
	draft_sel = -1
	Audio.sfx("draft_pick")
	Audio.babble(opt.def, "happy")
	opt.taken_by = 0
	var p := me()
	if _add_unit(p, opt.def):
		pool[opt.def] = maxi(0, pool.get(opt.def, 0) - 1)
	_gain_item(p, opt.item)
	var bots: Array = players.filter(func(q): return not q.human and q.alive)
	bots.sort_custom(func(a, b): return a.hp < b.hp)
	for b in bots:
		var free: Array = draft.filter(func(d): return d.taken_by == null)
		if free.is_empty():
			break
		free.sort_custom(func(x, y): return BotBrain.value(b, x.def) > BotBrain.value(b, y.def))
		free[0].taken_by = b.idx
		_add_unit(b, free[0].def)
		give_item(b, free[0].item)
	draft_wait = 1.4
	changed.emit()

func _finish_draft() -> void:
	draft_wait = -1.0
	var nr := Defs.next_round(stage, round)
	stage = nr.x
	round = nr.y
	info = round_at(stage, round)
	_begin_round()

func _to_planning() -> void:
	for p in players:
		if not p.alive or (p.human and p.locked):
			continue
		_return_shop(p.shop)
		p.shop = _roll_shop(p)
	me().locked = false
	_see_shop()
	_pick_next_opp()
	phase = "planning"
	timer = 30.0 if stage == 1 else 40.0
	_autosave()
	changed.emit()
	Audio.sfx("round_start")
	var label := tr("ROUND_BOSS") if info.kind == "boss" else (tr("ROUND_CREEP") if info.kind == "creep" else tr("ROUND_PVP"))
	show_banner(tr("ROUND_N") % ["%d-%d" % [stage, round]], label, "#ff5f6d" if info.kind == "boss" else "#5ac8e0", "round", 1.6)

## 봇은 준비 시간 동안 한 프레임에 한 명씩 둔다(전투 시작 순간 일곱 봇을 한꺼번에 계산하면 폰에서 멈칫해서).
## 다 못 둔 봇은 start_combat 이 마저 둔다.
func _bot_step() -> void:
	if not mode in ["arena", "story"]:
		return
	for q in players:
		if not q.human and q.alive and not q.get("acted", false):
			_bot_turn(q)
			q.acted = true
			return

## 다음 대전 상대를 준비 단계가 시작될 때 미리 정한다(순위표에 강조). 악몽 봇은 이때 내 보드를 봐 둔다.
func _pick_next_opp() -> void:
	var p := me()
	p.erase("next_opp")
	if info.kind != "pvp" or not mode in ["arena", "story"] or players.size() < 2:
		return
	var others: Array = players.filter(func(q): return q.alive and not q.human)
	if others.is_empty():
		return
	var opp: Dictionary = others[rng.randi_below(others.size())]
	p.next_opp = opp.idx
	if BotBrain.brain(opp).counter and not p.board.is_empty():
		opp.scout = p.board.duplicate(true)

func _begin_round() -> void:
	for p in players: # 지난 라운드에 합성한 유닛도 이제 판매 보너스를 받는다 + 합성 보너스 골드
		var g := _settle_merges(p)
		if g > 0 and p.idx == me_idx:
			show_banner(tr("MSG_MERGE_GOLD") % g, "", "#ffb21e", "info", 1.4)
	if info.kind == "draft":
		var cands: Array = rng.shuffle(Defs.units.filter(func(d): return d.cost <= mini(5, stage + 1)))
		draft = []
		draft_sel = -1
		for d in cands.slice(0, 9):
			draft.append({"def": d.id, "item": Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id, "taken_by": null})
		phase = "draft"
		for d in draft:
			Records.see("unit", d.def)
		_autosave()
		changed.emit()
		show_banner(tr("ROUND_DRAFT"), tr("ROUND_DRAFT_SUB"), "#ffb21e", "gate", 2.0)
		return
	if info.get("gift", false): # 엔드리스 딜: 3스테이지마다 선물
		gift_choices = _roll_gifts()
		phase = "gift"
		_autosave()
		changed.emit()
		Audio.sfx("round_start")
		return
	if info.augment:
		augment_choices = Defs.augment_offer(me().augments, Defs.aug_tier_for(stage), rng)
		aug_rerolls = 1
		phase = "augment"
		_autosave()
		changed.emit()
		return
	_to_planning()

# ───────────────────────── 기록 ─────────────────────────
func _see_shop() -> void:
	for id in me().shop:
		if id != null:
			Records.see("unit", id)

func _track_combat_start(p: Dictionary) -> void:
	for b in p.board:
		Records.see("unit", b.unit.def)
		Records.high("max_star", b.unit.star)
		if b.unit.star >= 3:
			Records.see("star3", b.unit.def)
	for b in enemy_board:
		Records.see("unit", b.unit.def)
	if not boss.is_empty():
		Records.see("boss", boss.unit)
	var ht: String = combat.hands[0].type
	if p.board.size() > 0:
		Records.see("hand", ht)
		Records.high("best_hand", Defs.HAND_ORDER.find(ht))
	for t in Synergy.compute_traits(p.board):
		if int(t.get("level", 0)) > 0:
			Records.see("trait", t.id)
	Records.high("max_gold", p.gold)

func _track_combat_end(c: Combat, my_win: bool) -> void:
	for f in c.fighters:
		if f.team == 0:
			unit_dmg[f.def] = float(unit_dmg.get(f.def, 0.0)) + f.total_damage
			unit_taken[f.def] = float(unit_taken.get(f.def, 0.0)) + f.total_taken
	var p := me()
	if my_win:
		Records.high("max_streak", p.streak + 1 if p.streak > 0 else 1)
		if info.kind == "boss" and not boss.is_empty():
			var bb: Dictionary = Records.stat("bosses_beaten", {})
			bb[boss.sector] = true
			Records.stats["bosses_beaten"] = bb
	Records.check_achievements()

## 라운드가 끝날 때마다 모두의 등수(살아 있으면 체력 순, 탈락했으면 탈락 등수)와 체력을 남긴다
func _track_history() -> void:
	var alive: Array = players.filter(func(q): return q.alive)
	alive.sort_custom(func(a, b): return a.hp > b.hp or (a.hp == b.hp and a.idx < b.idx))
	var place: Array = []
	var hp: Array = []
	for q in players:
		place.append(q.place if not q.alive else alive.find(q) + 1)
		hp.append(maxi(0, q.hp))
	history.append({"label": "%d-%d" % [stage, round], "place": place, "hp": hp})

## 이번 판 MVP: 준 피해가 가장 큰 내 유닛 종류
func mvp() -> Dictionary:
	var best := ""
	var v := -1.0
	for k in unit_dmg:
		if unit_dmg[k] > v:
			v = unit_dmg[k]
			best = k
	return {} if best == "" else {"def": best, "dmg": v, "taken": unit_taken.get(best, 0.0)}

func _record_game() -> void:
	var p := me()
	var defs: Array = []
	for b in p.board:
		if not b.unit.def in defs:
			defs.append(b.unit.def)
	var total := 0.0
	for k in unit_dmg:
		total += unit_dmg[k]
	Records.record_game({"place": p.place, "units": defs, "damage": total, "round_n": history.size(), "diff": str(p.get("lobby", "normal")), "variant": variant, "crown": variant == "crown" and p.place == 1})
	Telemetry.track("game_end", {"variant": variant, "diff": str(p.get("lobby", "normal")), "place": int(p.place), "rounds": history.size(), "secs": _game_secs()})
	Telemetry.flush(self)

func _game_secs() -> int:
	return int((Time.get_ticks_msec() - game_t0) / 1000) if game_t0 > 0 else 0

# ───────────────────────── 프레임 진행 ─────────────────────────
func _process(dt: float) -> void:
	if screen != "game" or freeze or (paused and not is_online()):
		return
	if is_online():
		_net_advance(dt)
		return
	advance(dt)

## 실시간 진행 (테스트에서도 직접 호출 가능)
func advance(dt: float) -> void:
	timer_held = maxf(0.0, timer_held - dt)
	if talking:
		return
	if phase == "planning":
		_bot_step()
	if phase == "planning" and is_story():
		pass # 스토리: 준비 시간 제한 없음 (직접 [전투!])
	elif phase == "planning":
		var before := ceili(timer)
		timer -= dt
		if ceili(timer) < before and before <= 5 and timer > 0.0:
			Audio.sfx("timer_tick", 1.0 + (5 - before) * 0.05)
		if timer <= 0.0:
			start_combat()
	elif phase == "combat" and combat != null:
		if hitstop > 0.0:
			hitstop -= dt
		elif not combat.over:
			_accum += dt * speed
			while _accum >= Combat.TICK and not combat.over:
				combat.step()
				_accum -= Combat.TICK
		else:
			if combat_end_wait < 0.0:
				combat_end_wait = 2.6
				var won := combat.winner == 0
				Audio.sfx("win" if won else ("lose" if combat.winner == 1 else "draw"))
				Settings.vibrate(40 if won else 80)
				# 살아남은 아군 두 마리가 신나서 옹알, 졌으면 내 유닛 하나가 시무룩
				var mine: Array = combat.fighters.filter(func(f): return f.team == 0 and f.alive)
				if won:
					for f in mine.slice(0, 2):
						Audio.babble(f.def, "happy")
				elif not me().board.is_empty():
					Audio.babble(me().board[0].unit.def, "sad")
				var sub := tr("MSG_TIEBREAK") if combat.judged else ""
				if is_endless() and combat.winner == 1 and stage >= 2:
					sub = tr("MSG_LIFE_LEFT") % maxi(0, lives - 1)
				show_banner(tr("MSG_WIN") if won else (tr("MSG_LOSE") if combat.winner == 1 else tr("MSG_DRAW")), sub, "#3fbf7f" if won else ("#6f7fa0" if combat.winner == 1 else "#9a86c8"), "win" if won else ("lose" if combat.winner == 1 else "draw"), 2.2)
			combat_end_wait -= dt
			if combat_end_wait <= 0.0:
				end_combat()
	elif phase == "draft" and draft_wait >= 0.0:
		draft_wait -= dt
		if draft_wait <= 0.0:
			_finish_draft()

# ───────────────────────── 스토리 ─────────────────────────
## 스토리 스테이지 시작. resume = 저장된 짧은 런 이어하기
func start_story(id: String, resume := false) -> void:
	var spec: Dictionary = Story.stage(id)
	if spec.is_empty():
		return
	mode = "story"
	variant = "classic"
	set_no = 1
	seed = randi()
	rng = Rng.new(seed)
	pool = {}
	for d in Defs.units:
		pool[d.id] = Defs.pool_size(d) if Story.is_unlocked(d.id) else 0
	pool[Defs.WILD_ID] = 4 if Story.is_unlocked(Defs.WILD_ID) else 0
	players = [_make_player(0)]
	var p := me()
	p.level = int(spec.get("level", 3))
	p.gold = int(spec.get("gold", 0))
	var squad: Array = spec.get("squad", [])
	for i in mini(squad.size(), Defs.BENCH_SIZE):
		var u := Story.squad_unit(squad[i])
		_dress(p, u)
		p.bench[i] = u
		Records.see("unit", u.def)
	story = {"id": id, "ch": Story.chapter_of(id), "spec": spec, "round": 0, "lives": int(spec.get("lives", 1)),
		"losses": 0, "enemy": [], "snap": {}, "met": [], "result": {}}
	var resumed := false
	if resume and Story.has_run(id):
		var sv: Dictionary = Story.run
		players = [sv.me.duplicate(true)]
		me().skins = Cosmetics.loadout()
		pool = sv.pool.duplicate()
		story.round = int(sv.round)
		story.lives = int(sv.lives)
		story.losses = int(sv.losses)
		rng = Rng.new(1)
		rng._a = int(sv.rng)
		resumed = true
	else:
		Story.clear_run()
	stage = story.ch
	round = story.round + 1
	combat = null
	opponent = null
	boss = {}
	enemy_board = []
	augment_choices = []
	draft = []
	selected = ""
	combat_end_wait = -1.0
	draft_wait = -1.0
	paused = false
	talking = false
	hand_shown = ""
	history = []
	unit_dmg = {}
	unit_taken = {}
	Records.fresh = []
	speed = float(Settings.get_v("speed"))
	set_screen("game")
	_story_round_begin(resumed)
	var scenes: Array = []
	if id in ["c0s1", "c1s1"] and not Story.talk_seen("prologue"):
		scenes.append("prologue")
	if not resumed and spec.has("talk_pre") and not Story.talk_seen(spec.talk_pre):
		scenes.append(spec.talk_pre)
	if not scenes.is_empty():
		play_talk(scenes)

## 대화 장면 재생 (UI 가 다 읽으면 done 을 부른다)
func play_talk(scenes: Array, done := Callable()) -> void:
	talking = true
	changed.emit()
	talk_requested.emit(scenes, func():
		talking = false
		for sc in scenes:
			Story.mark_talk(sc)
		Story.flush()
		changed.emit()
		if done.is_valid():
			done.call())

func _story_round_begin(resumed := false) -> void:
	var spec: Dictionary = story.spec
	var r: Dictionary = spec.rounds[story.round]
	stage = story.ch
	round = story.round + 1
	info = {"stage": stage, "round": round, "kind": "boss" if r.has("boss") else "story", "augment": false}
	boss = Story.boss_def(r)
	story.enemy = Story.enemy_board(r)
	var p := me()
	var mg := _settle_merges(p)
	if mg > 0 and not Story.is_battle_only(spec):
		show_banner(tr("MSG_MERGE_GOLD") % mg, "", "#ffb21e", "info", 1.4)
	if Story.is_battle_only(spec):
		p.shop = [null, null, null, null, null]
	elif not resumed:
		if not p.locked or p.shop.is_empty():
			_return_shop(p.shop)
			p.shop = _roll_shop(p)
		p.locked = false
	_see_shop()
	if not Story.is_battle_only(spec):
		Story.save_run({"id": story.id, "round": story.round, "lives": story.lives, "losses": story.losses,
			"me": p.duplicate(true), "pool": pool.duplicate(), "rng": rng._a})
	phase = "planning"
	timer = 0.0
	selected = ""
	changed.emit()
	Audio.sfx("round_start")
	var n: int = spec.rounds.size()
	if not boss.is_empty():
		show_banner(tr("ROUND_BOSS"), boss_rule_text(boss), "#ff5f6d", "round", 1.8)
	elif n > 1:
		show_banner(tr("STORY_ROUND") % [round, n], tr("STG_" + story.id), Defs.SECTOR_INFO[sector()].color, "round", 1.6)
	else:
		show_banner(tr("STG_" + story.id), tr("STORY_KIND_" + spec.get("label", spec.kind)), Defs.SECTOR_INFO[sector()].color, "round", 1.8)

func _story_end_combat(c: Combat, won: bool) -> void:
	var p := me()
	var spec: Dictionary = story.spec
	var r: Dictionary = spec.rounds[story.round]
	var last: bool = story.round >= spec.rounds.size() - 1
	p.last_result = "win" if won else ("loss" if c.winner == 1 else "draw")
	if won:
		p.streak = p.streak + 1 if p.streak > 0 else 1
		if not Story.is_battle_only(spec) and not last and story.round % 2 == 0:
			_gain_item(p, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)
	else:
		p.streak = p.streak - 1 if p.streak < 0 else -1
		story.losses += 1
		story.lives -= 1
	p.gold += c.gold_earned
	combat = null
	combat_end_wait = -1.0
	combat_finished.emit()
	var decisive: bool = Story.is_battle_only(spec) or r.has("boss")
	if decisive:
		if not won:
			_story_finish(false)
			return
		story.met = []
		for g in spec.goals:
			story.met.append(Story.goal_met(g, story.snap, c, story.losses))
		if last:
			_story_finish(true)
			return
	elif story.lives <= 0:
		_story_finish(false)
		return
	elif last:
		story.met = []
		for g in spec.goals:
			story.met.append(Story.goal_met(g, story.snap, c, story.losses))
		_story_finish(true)
		return
	p.gold += _income(p, 2)
	_gain_xp(p, 2)
	story.round += 1
	_story_round_begin()

func _story_finish(cleared: bool) -> void:
	var spec: Dictionary = story.spec
	var met: Array = story.met if cleared else [false, false]
	var n := 0
	if cleared:
		n = 1
		for m in met:
			if m: n += 1
	var prev := Story.stars_of(story.id)
	var had_skins := Cosmetics.owned_ids()
	var fresh: Array = []
	if cleared:
		Story.record(story.id, n)
		if story.id == "c0s3": # 훈련장을 마치면 기본 안내(첫 판 튜토리얼)는 끝난 것으로
			Tutorial.mark_seen("main")
		fresh = Story.unlock(spec.get("unlock", []))
		for u in fresh:
			Records.see("unit", u)
		Records.add("story_clears")
		Telemetry.track("story_clear", {"stage": str(story.id), "stars": n})
		Telemetry.flush(self)
		var chs := 0
		for chd in Story.CHAPTERS:
			if Story.cleared(chd.stages[-1].id):
				chs += 1
		Records.high("story_chapters", chs)
		Records.high("story_stars", Story.total_stars())
	Story.clear_run()
	Records.check_achievements()
	var new_skins: Array = Cosmetics.owned_ids().filter(func(id): return not id in had_skins)
	story.result = {"cleared": cleared, "stars": n, "met": met, "prev": prev, "new_units": fresh, "new_skins": new_skins}
	Records.flush()
	phase = "intro"
	Audio.sfx("game_win" if cleared else "game_over")
	Settings.vibrate(120)
	var post: String = spec.get("talk_post", "")
	if cleared and post != "" and not Story.talk_seen(post):
		play_talk([post], set_screen.bind("story_result"))
	else:
		set_screen("story_result")

## 결과 화면에서: 다시 / 다음 스테이지
func story_retry() -> void:
	start_story(story.id)

func story_next() -> void:
	var nx := Story.next_stage(story.id)
	if nx != "" and Story.is_open(nx):
		start_story(nx)
	else:
		set_screen("story")

# ───────────────────────── 온라인(클라이언트) ─────────────────────────
# 규칙은 서버(scripts/net/server_game.gd)가 돌리고, 여기서는 받은 상태를 그대로 보여 준다.
# 전투만은 서버가 보낸 (양 팀 구성 + 시드)로 내 기기에서 똑같이 다시 돌려서 애니메이션한다. 결과는 서버 것이 정답.

## 서버가 방을 시작함: 내 자리와 함께 첫 상태가 곧 온다
func net_begin(idx: int) -> void:
	mode = "online"
	story = {}
	talking = false
	me_idx = idx
	my_team = 0
	Hex.flip = false
	players = []
	combat = null
	opponent = null
	boss = {}
	enemy_board = []
	augment_choices = []
	draft = []
	selected = ""
	draft_sel = -1
	combat_end_wait = -1.0
	draft_wait = -1.0
	paused = false
	hand_shown = ""
	history = []
	unit_dmg = {}
	unit_taken = {}
	Records.fresh = []
	speed = ONLINE_SPEED
	variant = String(Net.lobby.get("variant", "classic"))
	set_no = 1
	set_winner = -1
	phase = "intro"

## 방 전체 상태 (라운드·단계가 바뀔 때, 전투가 끝날 때)
func net_state(s: Dictionary) -> void:
	if not is_online():
		return
	var prev_phase := phase
	var prev_round := "%d-%d" % [stage, round]
	if combat != null and s.phase != "combat":
		_net_finish_combat()
	players = s.players
	ban_suit = String(s.get("ban_suit", ban_suit))
	variant = String(s.get("variant", variant))
	set_no = int(s.get("set_no", 1))
	set_winner = int(s.get("set_winner", -1))
	stage = int(s.stage)
	round = int(s.round)
	info = s.info
	history = s.get("history", history)
	draft = s.get("draft", [])
	draft_wait = float(s.get("draft_wait", -1.0))
	augment_choices = s.get("augment_choices", [])
	aug_rerolls = int(s.get("aug_rerolls", 0))
	augment_wait = bool(s.get("augment_done", false))
	timer = float(s.timer)
	var now_round := "%d-%d" % [stage, round]
	phase = s.phase
	# 트리플 크라운: 세트가 끝났거나 이번 세트에서 내가 떨어졌으면 왕관 화면에서 다음 세트를 기다린다
	var crown_wait: bool = variant == "crown" and (phase == "set_over" or (not me().alive and phase != "over"))
	if screen != "game" and phase != "over" and phase != "set_over" and me().alive:
		set_screen("game")
	if phase == "planning" and (prev_phase != "planning" or prev_round != now_round):
		_see_shop()
		Audio.sfx("round_start")
		var label := tr("ROUND_BOSS") if info.kind == "boss" else (tr("ROUND_CREEP") if info.kind == "creep" else tr("ROUND_PVP"))
		show_banner(tr("ROUND_N") % [now_round], label, "#ff5f6d" if info.kind == "boss" else "#5ac8e0", "round", 1.6)
	elif phase == "draft" and prev_phase != "draft":
		for d in draft:
			Records.see("unit", d.def)
		show_banner(tr("ROUND_DRAFT"), tr("ROUND_DRAFT_SUB"), "#ffb21e", "gate", 2.0)
	if crown_wait:
		if screen == "game" or (screen == "crown" and phase != prev_phase):
			if screen == "game" and phase == "set_over":
				Audio.sfx("game_win" if set_winner == me_idx else "game_over")
			set_screen("crown")
		return
	if (not me().alive or phase == "over") and screen in ["game", "crown"]:
		_net_game_over()
		return
	changed.emit()

## 내 플레이어만 바뀜 (내가 사고팔고 옮긴 결과)
func net_me(p: Dictionary) -> void:
	if not is_online() or players.is_empty():
		return
	var old: Dictionary = players[me_idx]
	players[me_idx] = p
	if p.level > old.level:
		Audio.sfx("levelup")
		Settings.vibrate(25)
	# 합성 순간 소리: 별 합계가 늘었으면
	if _star_sum(p) > _star_sum(old):
		Audio.sfx("merge")
		Settings.vibrate(30)
	changed.emit()

static func _star_sum(p: Dictionary) -> int:
	var n := 0
	for u in p.bench:
		if u != null: n += int(u.star) - 1
	for b in p.board:
		n += int(b.unit.star) - 1
	return n

## 내 전투: 서버가 짝을 정해 준 양 팀 + 시드. my_team = 1 이면 내가 위쪽 팀
func net_combat(m: Dictionary) -> void:
	if not is_online():
		return
	my_team = int(m.team)
	Hex.flip = my_team == 1
	boss = m.get("boss", {})
	opponent = m.opp
	var opp_setup: Dictionary = m.b if my_team == 0 else m.a
	enemy_board = opp_setup.placed
	# 내 보드는 서버가 자동 배치한 그대로 (벤치에서 올라간 유닛 포함)
	var mine: Dictionary = m.a if my_team == 0 else m.b
	me().board = mine.placed
	combat = Combat.create(m.a, m.b, int(m.seed))
	var w := int(m.winner)
	net_winner = w if w < 0 else (0 if w == my_team else 1)
	net_done_sent = false
	me().last_hand = combat.hands[my_team].type
	_track_combat_start(me())
	phase = "combat"
	joker_pick = ""
	selected = ""
	combat_end_wait = -1.0
	_accum = 0.0
	Audio.sfx("fight_start")
	combat_started.emit()
	changed.emit()
	if not boss.is_empty():
		show_banner(tr("MSG_BOSS") % Defs.unit_name(boss.unit), boss_rule_text(boss), "#ff5f6d", "boss", 2.6)
	elif me().board.size() > 0:
		var ht: String = combat.hands[my_team].type
		show_banner(tr("HAND_" + ht), hand_banner_sub(combat.hands[my_team]), Defs.HAND_BONUS[ht].color, "hand", 2.2)

func _net_advance(dt: float) -> void:
	timer_held = maxf(0.0, timer_held - dt)
	match phase:
		"planning", "augment":
			var before := ceili(timer)
			timer = maxf(0.0, timer - dt)
			if phase == "planning" and ceili(timer) < before and before <= 5 and timer > 0.0:
				Audio.sfx("timer_tick", 1.0 + (5 - before) * 0.05)
		"draft":
			timer = maxf(0.0, timer - dt)
			if draft_wait >= 0.0:
				draft_wait = maxf(-1.0, draft_wait - dt)
		"combat":
			if combat == null:
				return
			if hitstop > 0.0:
				hitstop -= dt
			elif not combat.over:
				_accum += dt * speed
				while _accum >= Combat.TICK and not combat.over:
					combat.step()
					_accum -= Combat.TICK
			else:
				if combat_end_wait < 0.0:
					combat_end_wait = 2.6
					# 결과 문구는 서버 판정을 따른다 (기기마다 소수점 차이로 화면이 살짝 달라도 결과는 같게)
					var won := net_winner == 0 if net_winner > -2 else combat.winner == my_team
					var lost := net_winner == 1 if net_winner > -2 else combat.winner == their_team()
					if net_winner > -2:
						var local_w: int = combat.winner if combat.winner < 0 else (0 if combat.winner == my_team else 1)
						print("[net] combat check ", "ok" if local_w == net_winner else "DESYNC", " local=", local_w, " server=", net_winner)
					Audio.sfx("win" if won else ("lose" if lost else "draw"))
					Settings.vibrate(40 if won else 80)
					var mine: Array = combat.fighters.filter(func(f): return f.team == my_team and f.alive)
					if won:
						for f in mine.slice(0, 2):
							Audio.babble(f.def, "happy")
					show_banner(tr("MSG_WIN") if won else (tr("MSG_LOSE") if lost else tr("MSG_DRAW")), tr("MSG_TIEBREAK") if combat.judged else "", "#3fbf7f" if won else ("#6f7fa0" if lost else "#9a86c8"), "win" if won else ("lose" if lost else "draw"), 2.2)
				combat_end_wait -= dt
				if combat_end_wait <= 0.0 and not net_done_sent:
					net_done_sent = true
					Net.combat_done()

## 서버가 다음 단계로 넘어감 → 내 전투 화면 정리
func _net_finish_combat() -> void:
	var c := combat
	if c == null:
		return
	var won := net_winner == 0 if net_winner > -2 else c.winner == my_team
	for f in c.fighters:
		if f.team == my_team:
			unit_dmg[f.def] = float(unit_dmg.get(f.def, 0.0)) + f.total_damage
			unit_taken[f.def] = float(unit_taken.get(f.def, 0.0)) + f.total_taken
	if won:
		Records.high("max_streak", me().streak + 1 if me().streak > 0 else 1)
	Records.check_achievements()
	combat = null
	combat_end_wait = -1.0
	net_winner = -2
	my_team = 0
	Hex.flip = false
	combat_finished.emit()

func _net_game_over() -> void:
	if combat != null:
		_net_finish_combat()
	phase = "intro"
	_record_game()
	Records.add("online_games")
	Records.flush()
	Audio.sfx("game_win" if me().place == 1 else "game_over")
	Settings.vibrate(120)
	set_screen("result")

## 온라인 판에서 나가기 (서버에는 봇이 대신 이어서 함)
func net_leave() -> void:
	combat = null
	Hex.flip = false
	my_team = 0
	me_idx = 0
	mode = "arena"
	players = []
	phase = "intro"
	set_screen("online")
