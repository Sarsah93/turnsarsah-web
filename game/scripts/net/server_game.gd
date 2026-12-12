# 서버의 한 판(방 하나). 혼자 하기(game.gd)와 같은 규칙·헬퍼를 그대로 쓰고,
# "사람이 한 명(0번)"이라고 가정한 흐름(라운드 시작·전투·증강·셔플 게이트)만 여러 사람용으로 바꿔 쓴다.
# 사람 자리 = human true. 접속이 끊기면 human false → 그 자리는 봇이 이어서 한다.
extends "res://scripts/state/game.gd"

const PLAN_TIME := [30.0, 40.0]   # 1단계 / 그 뒤
const AUGMENT_TIME := 25.0
const DRAFT_TIME := 15.0
const COMBAT_SLACK := 4.5         # 결과 문구(2.6초)를 보고 넘어갈 여유
const COMBAT_CAP := 60.0
const SET_GAP := 9.0              # 트리플 크라운: 세트 결과를 보여 주고 다음 세트까지

var fights: Array = []            # 이번 전투들 [{a, b, ghost, seed, sa, sb, c(Combat), winner, pve}]
var ready_set := {}               # 준비 끝(전투!) 누른 사람
var done_set := {}                # 내 전투 애니메이션을 다 본 사람
var combat_t := 0.0
var combat_deadline := 0.0
var aug_choices := {}             # 자리 → [증강 id 3개]
var aug_done := {}
var seat_rerolls := {}            # 자리 → 남은 무료 은총 다시 뽑기
var draft_done := {}
var dirty_all := true             # 모두에게 전체 상태를 다시 보내야 함
var dirty_me := {}                # 자리 → 그 사람에게 내 플레이어만 다시 보내기
var over := false

func _ready() -> void:
	set_process(false) # 서버 방이 tick() 으로 직접 돌린다

## humans: [{name, skins}] → 앞자리부터 사람, 나머지는 봇
func setup(humans: Array, p_seed: int, p_variant := "classic") -> void:
	mode = "server"
	variant = p_variant if p_variant in Defs.ONLINE_VARIANTS else "classic"
	set_no = 1
	set_winner = -1
	seed = p_seed
	rng = Rng.new(seed)
	ban_suit = Defs.SUITS[rng.randi_below(4)]
	pool = _init_pool()
	players = []
	for i in 8:
		var p := _make_player(i)
		p.human = i < humans.size()
		p.skins = {}
		if p.human:
			var h: Dictionary = humans[i]
			p.name = String(h.get("name", "")).left(14)
			p.skins = _valid_skins(h.get("skins", {}))
			p.ready = false
		players.append(p)
	stage = 1
	round = 1
	info = Defs.round_info(1, 1)
	_begin_round()

## 스킨은 보이는 것만이라 서버는 "그 유닛의 스킨이 맞는지"만 본다
static func _valid_skins(sk: Dictionary) -> Dictionary:
	var out := {}
	for def_id in sk:
		var s := Cosmetics.skin(String(sk[def_id]))
		if not s.is_empty() and s.unit == def_id:
			out[def_id] = s.id
	return out

func humans() -> Array:
	return players.filter(func(q): return q.human and q.alive)

func _see_shop() -> void:
	pass

func _mark(p: Dictionary) -> void:
	dirty_me[p.idx] = true

# ───────────────────────── 라운드 흐름 ─────────────────────────
func _begin_round() -> void:
	for p in players:
		_settle_merges(p)
	fights = []
	if info.kind == "draft":
		var cands: Array = rng.shuffle(Defs.units.filter(func(d): return d.cost <= mini(5, stage + 1)))
		draft = []
		for d in cands.slice(0, 9):
			draft.append({"def": d.id, "item": Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id, "taken_by": null})
		draft_done = {}
		draft_wait = -1.0
		phase = "draft"
		timer = DRAFT_TIME
		dirty_all = true
		return
	if info.augment:
		var tier := Defs.aug_tier_for(stage)
		aug_choices = {}
		aug_done = {}
		seat_rerolls = {}
		for p in players:
			if not p.alive:
				continue
			var ch := Defs.augment_offer(p.augments, tier, rng)
			aug_choices[p.idx] = ch
			seat_rerolls[p.idx] = 1
			if not p.human:
				_take_augment(p, ch[rng.randi_below(ch.size())])
		phase = "augment"
		timer = AUGMENT_TIME
		dirty_all = true
		if _all_humans(aug_done):
			_to_planning()
		return
	_to_planning()

func _take_augment(p: Dictionary, id: String) -> void:
	if aug_done.has(p.idx):
		return
	aug_done[p.idx] = true
	_gain_augment(p, id)

func _to_planning() -> void:
	for p in players:
		if not p.alive or (p.human and p.locked):
			continue
		_return_shop(p.shop)
		p.shop = _roll_shop(p)
	for p in players:
		p.locked = false
		p.ready = false
	ready_set = {}
	phase = "planning"
	timer = PLAN_TIME[0] if stage == 1 else PLAN_TIME[1]
	dirty_all = true

func _all_humans(d: Dictionary) -> bool:
	for p in humans():
		if not d.has(p.idx):
			return false
	return true

# ───────────────────────── 사람의 조작 ─────────────────────────
## 클라이언트가 보낸 조작. 잘못된 값은 조용히 무시한다.
func act(pi: int, action: String, args: Array) -> void:
	if pi < 0 or pi >= players.size():
		return
	var p: Dictionary = players[pi]
	if not p.alive:
		return
	match action:
		"buy":
			if phase in ["planning", "combat"] and args.size() == 1 and args[0] is int and args[0] >= 0 and args[0] < p.shop.size():
				buy(args[0], p)
		"reroll":
			if phase in ["planning", "combat"]:
				reroll(p)
		"buy_xp":
			if phase in ["planning", "augment", "combat"]:
				buy_xp(p)
		"lock":
			toggle_lock(p)
		"sell":
			if args.size() == 1 and args[0] is String:
				sell(args[0], p)
		"move":
			if args.size() == 2 and args[0] is String and args[1] is Dictionary and _dest_ok(args[1]):
				move(args[0], args[1], p)
		"equip":
			if args.size() == 2 and args[0] is int and args[1] is String:
				equip(args[0], args[1], p)
		"joker":
			if args.size() == 2 and args[0] is String and args[1] is String:
				joker_sub(args[0], args[1], p)
		"augment":
			if phase == "augment" and args.size() == 1 and args[0] in aug_choices.get(pi, []):
				_take_augment(p, args[0])
				dirty_all = true
				if _all_humans(aug_done):
					_to_planning()
		"aug_reroll":
			if phase == "augment" and args.is_empty() and not aug_done.has(pi) and int(seat_rerolls.get(pi, 0)) > 0:
				seat_rerolls[pi] = int(seat_rerolls[pi]) - 1
				aug_choices[pi] = Defs.augment_offer(p.augments + aug_choices.get(pi, []), Defs.aug_tier_for(stage), rng)
				dirty_all = true
		"draft":
			if phase == "draft" and draft_wait < 0.0 and args.size() == 1 and args[0] is int:
				_draft_pick(p, args[0])
				if _all_humans(draft_done):
					_draft_finish_picks()
	_mark(p)

static func _dest_ok(d: Dictionary) -> bool:
	if d.get("kind", "") == "board":
		return d.get("hex") is Vector2i
	if d.get("kind", "") == "bench":
		var i = d.get("i")
		return i is int and i >= 0 and i < Defs.BENCH_SIZE
	return false

func set_ready(pi: int) -> void:
	if phase != "planning" or pi < 0 or pi >= players.size():
		return
	ready_set[pi] = true
	players[pi].ready = true
	dirty_all = true
	if _all_humans(ready_set):
		_start_combats()

func set_done(pi: int) -> void:
	if phase == "combat":
		done_set[pi] = true

## 접속이 끊김 → 그 자리는 봇이 이어서
func drop(pi: int) -> void:
	if pi >= 0 and pi < players.size():
		players[pi].human = false
		dirty_all = true

## 끊겼던 사람이 돌아옴: 다시 사람 자리(준비는 새로)
func undrop(pi: int) -> void:
	if pi >= 0 and pi < players.size():
		players[pi].human = true
		players[pi].ready = false
		dirty_all = true

# ───────────────────────── 셔플 게이트 ─────────────────────────
func _draft_pick(p: Dictionary, i: int) -> void:
	if draft_done.has(p.idx) or i < 0 or i >= draft.size() or draft[i].taken_by != null:
		return
	var opt: Dictionary = draft[i]
	opt.taken_by = p.idx
	draft_done[p.idx] = true
	if _add_unit(p, opt.def):
		pool[opt.def] = maxi(0, pool.get(opt.def, 0) - 1)
	give_item(p, opt.item)
	dirty_all = true

## 시간이 다 됐거나 사람이 다 골랐다 → 안 고른 사람은 알아서 골라 주고, 봇은 체력 낮은 순서로
func _draft_finish_picks() -> void:
	if draft_wait >= 0.0:
		return
	var order: Array = players.filter(func(q): return q.alive and not draft_done.has(q.idx))
	order.sort_custom(func(a, b): return a.hp < b.hp)
	for b in order:
		var free: Array = []
		for i in draft.size():
			if draft[i].taken_by == null:
				free.append(i)
		if free.is_empty():
			break
		free.sort_custom(func(x, y): return _bot_value(b, draft[x].def) > _bot_value(b, draft[y].def))
		_draft_pick(b, free[0])
	draft_wait = 1.6
	dirty_all = true

# ───────────────────────── 전투 ─────────────────────────
func _start_combats() -> void:
	if phase != "planning":
		return
	for p in players:
		if not p.alive:
			continue
		if not p.human:
			_bot_turn(p)
		else:
			# 사람도 보드가 비어 있으면 벤치에서 자동 배치 (혼자 하기와 같음)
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
	fights = []
	boss = {}
	var alive: Array = players.filter(func(q): return q.alive)
	if info.kind == "pvp":
		var order: Array = rng.shuffle(alive)
		var i := 0
		while i < order.size():
			var a: Dictionary = order[i]
			var ghost := i + 1 >= order.size()
			var b: Dictionary
			if ghost: # 홀수면 한 명은 다른 사람의 복제(유령)와 싸운다
				var others: Array = alive.filter(func(q): return q.idx != a.idx)
				b = others[rng.randi_below(others.size())]
			else:
				b = order[i + 1]
			_add_fight(a, team_of(a), b.idx, team_of(b), ghost, false)
			i += 2
	else:
		if info.kind == "boss":
			boss = boss_at(stage)
		for a in alive:
			var enemy: Dictionary
			if not boss.is_empty():
				enemy = {"placed": boss_board(boss), "augments": [], "boss": boss}
			else:
				enemy = {"placed": creep_board(info.round), "augments": [], "creep": true}
			_add_fight(a, team_of(a, boss), "boss" if not boss.is_empty() else "creep", enemy, false, true)
	var longest := 0.0
	for f in fights:
		if players[f.a].human or (f.b is int and not f.ghost and players[f.b].human):
			longest = maxf(longest, f.c.time)
	combat_t = 0.0
	# 사람들은 x2(ONLINE_SPEED)로 보므로 기다릴 시간도 그만큼 줄인다
	combat_deadline = minf(COMBAT_CAP, longest / ONLINE_SPEED + COMBAT_SLACK)
	done_set = {}
	phase = "combat"
	dirty_all = true

func _add_fight(a: Dictionary, sa: Dictionary, b: Variant, sb: Dictionary, ghost: bool, pve: bool) -> void:
	var s := rng.randi_below(1000000000)
	# 보낼 구성은 깊은 복사 (이후 벤치를 만져도 전투 기록은 그대로)
	var A := sa.duplicate(true)
	var B := sb.duplicate(true)
	var c := Combat.create(A, B, s).quiet().run_to_end()
	a.last_hand = c.hands[0].type
	if b is int and not ghost:
		players[b].last_hand = c.hands[1].type
	fights.append({"a": a.idx, "b": b, "ghost": ghost, "pve": pve, "seed": s, "sa": A, "sb": B, "c": c})

## 이 사람에게 보낼 전투 정보 (자기가 낀 전투)
func fight_msg(pi: int) -> Dictionary:
	for f in fights:
		var team := -1
		if f.a == pi:
			team = 0
		elif f.b is int and f.b == pi and not f.ghost:
			team = 1
		if team < 0:
			continue
		var opp: Variant = f.b if team == 0 else f.a
		return {"a": f.sa, "b": f.sb, "seed": f.seed, "team": team, "opp": opp, "winner": f.c.winner,
			"boss": boss if f.pve and not boss.is_empty() else {}}
	return {}

func _end_combats() -> void:
	for f in fights:
		var c: Combat = f.c
		var a: Dictionary = players[f.a]
		if f.pve:
			var won := c.winner == 0
			_apply_result(a, "win" if won else ("loss" if c.winner == 1 else "draw"), 0 if won else c.survivors_damage(1))
			a.gold += c.gold_team[0]
			if won:
				var drops := 2 if info.kind == "boss" else 1
				for k in drops:
					_gain_item(a, Defs.ITEMS[rng.randi_below(Defs.ITEMS.size())].id)
				if info.kind == "boss":
					a.gold += 5
		else:
			_apply_result(a, "win" if c.winner == 0 else ("loss" if c.winner == 1 else "draw"), 0 if c.winner == 0 else c.survivors_damage(1))
			a.gold += c.gold_team[0]
			if not f.ghost:
				var b: Dictionary = players[f.b]
				_apply_result(b, "win" if c.winner == 1 else ("loss" if c.winner == 0 else "draw"), 0 if c.winner == 1 else c.survivors_damage(0))
				b.gold += c.gold_team[1]
		for side in ([a] if f.ghost or f.pve else [a, players[f.b]]):
			if "overload" in side.augments:
				var t: int = 0 if side.idx == f.a else 1
				side.overload = side.overload + 1 if side.last_hand == c.hands[t].type else 0
	fights = []
	var living: Array = _eliminate() # 탈락 처리 (혼자 하기와 같음)
	_track_history()
	# 끝: 한 명 남음, 또는 사람이 모두 탈락(더 볼 사람이 없음 → 남은 봇끼리 순위만 정함)
	if living.size() <= 1 or humans().is_empty():
		if variant == "crown" and living.size() > 1: # 왕관 주인은 끝까지 가려야 한다 → 프레임마다 한 라운드씩(tick)
			_sim_living = living
			_sim_guard = 0
			phase = "crown_sim"
			dirty_all = true
			return
		_finish_set(living)
		return
	for q in living:
		q.gold += _income(q, stage)
		_gain_xp(q, 2)
	var nr := Defs.next_round(stage, round)
	stage = nr.x
	round = nr.y
	info = Defs.round_info(stage, round)
	boss = {}
	_begin_round()
	dirty_all = true

var _sim_living: Array = []
var _sim_guard := 0

## 판(세트) 끝: 남은 순서대로 등수, 트리플 크라운이면 왕관
func _finish_set(living: Array) -> void:
	living.sort_custom(func(a, b): return a.hp > b.hp or (a.hp == b.hp and a.idx < b.idx))
	for k in living.size():
		living[k].place = 1 + k
	if variant == "crown":
		if not _crown_award(players.filter(func(q): return q.place == 1)[0]):
			phase = "set_over"
			timer = SET_GAP
			dirty_all = true
			return
		_crown_rank()
	phase = "over"
	over = true
	dirty_all = true

# ───────────────────────── 시간 진행 ─────────────────────────
func tick(dt: float) -> void:
	if over:
		return
	match phase:
		"set_over":
			timer -= dt
			if timer <= 0.0:
				_next_set()
		"crown_sim":
			_sim_guard += 1
			_sim_living = _sim_bots_round(_sim_living)
			if _sim_living.size() <= 1 or _sim_guard >= 120:
				_finish_set(_sim_living)
		"planning":
			timer -= dt
			if timer <= 0.0:
				_start_combats()
		"combat":
			combat_t += dt
			var watchers: Array = humans().filter(func(q): return _in_fight(q.idx))
			var all_done := watchers.all(func(q): return done_set.has(q.idx))
			if (all_done and combat_t > 1.0) or combat_t >= combat_deadline:
				_end_combats()
		"augment":
			timer -= dt
			if timer <= 0.0:
				for p in humans():
					if not aug_done.has(p.idx):
						_take_augment(p, aug_choices[p.idx][0])
				_to_planning()
		"draft":
			if draft_wait >= 0.0:
				draft_wait -= dt
				if draft_wait <= 0.0:
					draft_wait = -1.0
					var nr := Defs.next_round(stage, round)
					stage = nr.x
					round = nr.y
					info = Defs.round_info(stage, round)
					_begin_round()
			else:
				timer -= dt
				if timer <= 0.0:
					_draft_finish_picks()

## 트리플 크라운 다음 세트: 자리·이름·스킨·사람 여부·왕관은 그대로
func _keep_between_sets(p: Dictionary) -> Dictionary:
	return {"crowns": crowns(p), "human": p.human, "name": p.get("name", ""), "skins": p.get("skins", {}), "ready": false}

func _next_set() -> void:
	var keep: Array = players.map(func(q): return _keep_between_sets(q))
	set_no += 1
	_deal_table()
	for i in players.size():
		players[i].merge(keep[i], true)
	ready_set = {}
	done_set = {}
	_begin_round()
	dirty_all = true

func _in_fight(pi: int) -> bool:
	return not fight_msg(pi).is_empty()

## 이 사람에게 보낼 방 전체 상태
func snapshot(pi: int) -> Dictionary:
	# 남의 상점(다음에 뭘 살 수 있는지)은 숨김 정보 → 본인 것만 보낸다
	var ps: Array = []
	for q in players:
		if q.idx == pi:
			ps.append(q)
		else:
			var c: Dictionary = q.duplicate()
			c.shop = []
			ps.append(c)
	return {"phase": phase, "timer": timer, "stage": stage, "round": round, "info": info, "players": ps, "ban_suit": ban_suit, "variant": variant, "set_no": set_no, "set_winner": set_winner,
		"history": history, "draft": draft, "draft_wait": draft_wait,
		"augment_choices": aug_choices.get(pi, []) if phase == "augment" else [], "augment_done": aug_done.has(pi), "aug_rerolls": int(seat_rerolls.get(pi, 0))}
