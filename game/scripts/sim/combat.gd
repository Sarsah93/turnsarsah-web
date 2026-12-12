# 결정론적 자동 전투 시뮬레이터 (고정 틱 20Hz)
# 렌더러와 완전히 분리 → 헤드리스(봇끼리 전투, 테스트, 향후 서버 검증)로 동작한다.
class_name Combat
extends RefCounted

const TICK := 0.05
const MAX_TIME := 32.0
# 밸런스 실험용 스위치 (게임에서는 기본값)
static var time_limit := MAX_TIME
const TEMPER_TIME := 4.0 # 용암 '단조' 지속 시간
const BELLOWS_SPLASH := 0.6 # 풀무 두꺼비: 곁의 아군은 자기 회복량의 이만큼
const HOT_ANVIL_EVERY := 8.0 # 살라 보스 규칙 '달아오른 모루': 이 간격마다 아군 하나에 화상
const HOT_ANVIL_BURN := [3.0, 0.03] # 화상 시간 · 초당 최대 체력 비율
static var tiebreak := "hp" # "" = 시간 초과 시 무승부 / "hp" = 남은 체력 비율이 높은 쪽 승
const MOVE_TIME := 0.45

# ── 밸런스·이동 실험용 손잡이 (기본값 = 지금 게임 그대로) ──
static var X_SECTOR_MULT := 1.0          # 진영 효과 수치 배율 (확률·흡혈·둔화)
static var X_SECTOR_STAT := [0.0, 0.0, 0.0, 0.0] # 진영 단계별 체력·공격력 공통 보너스 (비율)
static var X_HAND_MULT := 1.0            # 족보 보너스 배율
static var X_HAND_TEAM := -1.0           # 족보 밖 유닛 몫 덮어쓰기 (음수 = Defs.HAND_TEAM_SHARE)
static var MOVE_MODE := 1                # 0 예전(가까워지는 칸만) / 1 길찾기(막히면 돌아감) / 2 막히면 다른 적으로 + 옆걸음
static var X_RANGE := {}                 # 역할별 사거리 덮어쓰기 {"tank": 2, ...} / "big" = 큰 근접 유닛
var idle_time := [0.0, 0.0]              # 팀별: 살아 있고 멀쩡한데 때리지도 걷지도 못한 시간 합

class Status:
	var kind: String
	var t: float
	var power: float
	var age := 0.0
	func _init(k: String, tt: float, p: float) -> void:
		kind = k
		t = tt
		power = p

class Fighter:
	var id: int
	var uid: String
	var def: String
	var skin := ""             # 꾸미기(보이는 것만)
	var team: int
	var star: int
	var cell: Vector2i
	var from_cell := Vector2i(-1, -1)
	var move_t := 1.0
	var hp: float
	var max_hp: float
	var ad: float
	var ap: float
	var base_as: float
	var range: int
	var armor: float
	var mr: float
	var mana: float
	var max_mana: float
	var mana_regen: float
	var crit: float
	var cd: float
	var target := -1
	var statuses: Array = []
	var shield := 0.0
	var shield_t := 0.0
	var alive := true
	var lifesteal := 0.0
	var bleed_chance := 0.0
	var poison_chance := 0.0
	var poison_power := 0.01
	var echo_chance := 0.0
	var slow_on_hit := 0.0
	var regen_pct := 0.0
	var dodge := 0.0
	var dmg_taken := 1.0
	var dmg_dealt := 1.0
	var double_cast := false
	var invuln_t := 0.0
	var is_boss := false
	var berserk := false
	var scoring := false
	var cast_flash := 0.0
	var hit_flash := 0.0
	var attack_anim := 0.0
	var total_damage := 0.0
	var total_taken := 0.0
	var execute_bonus := 0.0
	var reborn := false        # 하나: 이번 판에 이미 다시 일어났나
	var temper := 0.0          # 용암 '단조': 처음 체력 절반 아래가 되면 이만큼 방어력·공격 속도가 오른다
	var tempered := false      # 이번 판에 단조가 이미 터졌나

	func has_status(k: String) -> bool:
		for s in statuses:
			if s.kind == k:
				return true
		return false

	func get_status(k: String) -> Status:
		for s in statuses:
			if s.kind == k:
				return s
		return null

	## 렌더용 보간 위치 (x, z)
	func world_pos() -> Vector2:
		var p1 := Hex.cell_to_world(cell)
		if from_cell.x < 0 or move_t >= 1.0:
			return p1
		var p0 := Hex.cell_to_world(from_cell)
		var t := move_t * move_t * (3.0 - 2.0 * move_t)
		return p0.lerp(p1, t)

# ── 전투 상태 ──
const MIMIC_POWER := 0.7 # 조커가 따라 하는 스킬 위력 배율

var time := 0.0
var fighters: Array[Fighter] = []
var events: Array = []          # Dictionary {t, type, ...}
var record := true              # false: 화면에 안 그리는 전투(서버·봇끼리·시뮬)는 사건 기록을 남기지 않음(지속 피해가 매 틱 쌓여 수십 MB)
var over := false
var winner := -1                # 0, 1, -1(무승부)
var judged := false             # 시간 초과 → 남은 체력으로 판정승
var rng: Rng
var revived := [false, false]
var hands := [{}, {}]
var augments := [[], []]
var gold_earned := 0             # 0팀이 전투 중 번 칩
var gold_team := [0, 0]         # 팀별 (온라인: 1팀 플레이어 몫)
var hot_anvil := false          # 보스 규칙 HOT_ANVIL (스토리 살라전)
var anvil_t := 0.0

## setup: {placed:Array, augments:Array, boss:Dictionary?, opposing_boss:Dictionary?, overload:int, creep:bool}
static func hand_options(setup: Dictionary) -> Dictionary:
	var b: Dictionary = setup.get("opposing_boss", {})
	return {
		"merge_suits": "dyschromatopsia" in setup.get("augments", []),
		"ban_suit": String(b.get("ban", "H")) if b.get("rule", "") == "BAN_SUIT" else "",
	}

static func create(a: Dictionary, b: Dictionary, seed: int) -> Combat:
	var s := Combat.new()
	s.rng = Rng.new(seed)
	var A := _build(a, 0, 0)
	var B := _build(b, 1, 100)
	s.fighters.append_array(A.fighters)
	s.fighters.append_array(B.fighters)
	s.hands = [A.hand, B.hand]
	s.augments = [a.get("augments", []), b.get("augments", [])]
	var boss: Dictionary = b.get("boss", {})
	if boss.get("rule", "") == "ECHO":
		for f in B.fighters:
			f.echo_chance += 0.4
	s.hot_anvil = boss.get("rule", "") == "HOT_ANVIL"
	if boss.get("rule", "") == "MUD":
		var pool: Array = A.fighters.duplicate()
		for k in 2:
			if pool.is_empty():
				break
			var f: Fighter = pool.pop_at(s.rng.randi_below(pool.size()))
			f.statuses.append(Status.new("stun", 3.0, 0.0))
	for team_fs in [A.fighters, B.fighters]:
		s._reunion(team_fs)
	if A.fighters.is_empty() or B.fighters.is_empty():
		s.over = true
		s.winner = 1 if A.fighters.is_empty() and not B.fighters.is_empty() else (0 if B.fighters.is_empty() and not A.fighters.is_empty() else -1)
	return s

static func _build(setup: Dictionary, team: int, start_id: int) -> Dictionary:
	var placed: Array = setup.get("placed", [])
	var traits := Synergy.compute_traits(placed)
	var mask: Array = setup.get("trait_mask", []) # 밸런스 실험: 특정 특성 끄기
	if not mask.is_empty():
		traits = traits.filter(func(t): return not (t.id in mask))
	var joker_suit := Synergy.joker_suit(placed)
	var aug: Array = setup.get("augments", [])
	var hand := Synergy.boost_hand(Synergy.compute_hand(placed, hand_options(setup)), aug)
	var hand_type: String = hand.type
	var hb: Dictionary = Defs.HAND_BONUS[hand_type]
	var opp_boss: Dictionary = setup.get("opposing_boss", {})
	var half := 0.5 if opp_boss.get("rule", "") == "BLIND_HAND" else 1.0
	var scoring_set := {}
	for u in hand.scoring:
		scoring_set[u] = true
	var overload := 1.0 + 0.1 * mini(3, setup.get("overload", 0))
	var deck_suits := 0 # 풀 덱: 보드 위 서로 다른 무늬 수 (조커 제외)
	if "full_deck" in aug:
		var seen_suits := {}
		for p in placed:
			var sd: String = Defs.unit(p.unit.def).suit
			if sd != "W":
				seen_suits[sd] = true
		deck_suits = seen_suits.size()
	var boss: Dictionary = setup.get("boss", {})
	var TV := Defs.TRAIT_VALUES
	var out: Array[Fighter] = []
	for i in placed.size():
		var p: Dictionary = placed[i]
		var d: Dictionary = Defs.unit(p.unit.def)
		var sm: float = Defs.STAR_MULT[p.unit.star]
		var lv := func(id: String) -> int: return Synergy.trait_level(traits, id)
		var hp: float = d.hp * sm
		var ad: float = d.ad * sm
		var ap := 1.0
		var as_: float = d["as"]
		var armor: float = d.armor
		var mr: float = d.mr
		var crit := 0.2
		var start_mana: float = d.start_mana
		var regen := 0.0
		var mana_regen := 0.0
		var suit: String = joker_suit if d.suit == "W" else d.suit # 조커는 흉내 낸 문양의 시너지 효과도 받는다
		match suit:
			"S":
				ad *= 1.0 + TV.S.ad[lv.call("S")]
				crit += TV.S.crit[lv.call("S")]
			"H":
				hp += TV.H.hp[lv.call("H")]
				regen += TV.H.regen[lv.call("H")]
			"D":
				ap += TV.D.ap[lv.call("D")]
				mana_regen += TV.D.mana_regen[lv.call("D")]
			"C":
				armor += TV.C.def[lv.call("C")]
				mr += TV.C.def[lv.call("C")]
		for it in p.unit.items:
			var st: Dictionary = Defs.item_def(it).get("stats", {})
			ad *= 1.0 + st.get("ad", 0.0)
			ap += st.get("ap", 0.0)
			hp += st.get("hp", 0.0)
			armor += st.get("armor", 0.0)
			mr += st.get("mr", 0.0)
			as_ *= 1.0 + st.get("as", 0.0)
			start_mana += st.get("mana", 0.0)
			crit += st.get("crit", 0.0)
		var is_scoring: bool = scoring_set.has(p.unit.uid)
		var share: float = Defs.HAND_TEAM_SHARE if X_HAND_TEAM < 0.0 else X_HAND_TEAM
		share *= float(setup.get("npc", 1.0)) # 원정 적: 스테이지 난이도를 맞춰 둔 기준이라 새 족보 공유·진영 스탯은 일부만
		var hk := half * X_HAND_MULT * (1.0 if is_scoring else share)
		if setup.get("x_no_hand", false): # 밸런스 실험: 족보 끄기
			hk = 0.0
		if hk > 0.0:
			hp *= 1.0 + hb.hp * hk
			ad *= 1.0 + hb.ad * hk
			as_ *= 1.0 + hb["as"] * hk
			start_mana += hb.start_mana * hk
		if TV.has(d.sector):
			var sl: int = lv.call(d.sector)
			var sst: float = TV[d.sector].get("stat", [0, 0, 0, 0])[sl] * float(setup.get("npc", 1.0)) + X_SECTOR_STAT[sl]
			if sst > 0.0:
				hp *= 1.0 + sst
				ad *= 1.0 + sst
		if "prepper" in aug: hp += 150
		if "sharp_cards" in aug: ad *= 1.15
		if "biorhythm" in aug: regen += 0.015
		if "thick_hide" in aug:
			armor += 20
			mr += 20
		if "quick_hands" in aug: as_ *= 1.12
		if "mana_tea" in aug: start_mana += 20
		if "magnifier" in aug: crit += 0.2
		if "royal_seal" in aug and is_scoring:
			hp *= 1.3
			ad *= 1.3
		if "full_deck" in aug:
			hp *= 1.0 + 0.08 * deck_suits
			ad *= 1.0 + 0.08 * deck_suits
		if setup.get("creep", false):
			hp *= 0.55
			ad *= 0.6
		if setup.has("power"): # 스토리 적 진영 세기 조절 (스킬 위력 포함)
			hp *= setup.power
			ad *= setup.power
			ap *= setup.power
		if boss.has("ap_mult"): # 스토리 보스: 스킬 위력도 함께 조절
			ap *= boss.ap_mult
		if not boss.is_empty(): # 보스 팀 전체 세기 조절(보스별)
			hp *= boss.get("power", 1.0)
			ad *= boss.get("power", 1.0)
		var is_boss: bool = not boss.is_empty() and boss.unit == d.id and i == 0
		if is_boss:
			hp *= 3.2
			ad *= 1.6
			armor += 30
			mr += 30
		var f := Fighter.new()
		f.id = start_id + i
		f.uid = p.unit.uid
		f.def = d.id
		f.skin = p.unit.get("skin", "")
		f.team = team
		f.star = p.unit.star
		var hx: Vector2i = p.hex
		f.cell = Hex.player_cell(hx.x, hx.y) if team == 0 else Hex.enemy_cell(hx.x, hx.y)
		f.hp = hp
		f.max_hp = hp
		f.ad = ad
		f.ap = ap
		f.base_as = minf(as_, 2.5)
		f.range = d.range
		if not X_RANGE.is_empty():
			f.range = int(X_RANGE.get(d.role, d.range))
			if X_RANGE.has("big") and d.role in ["tank", "fighter"] and d.cost >= 4:
				f.range = int(X_RANGE.big)
		f.armor = armor
		f.mr = mr
		f.mana = minf(start_mana, d.mana - 1)
		f.max_mana = d.mana
		if setup.get("x_no_skill", false): # 밸런스 실험: 스킬 끄기
			f.max_mana = 1.0e9
		f.mana_regen = mana_regen
		f.crit = minf(crit, 0.9)
		f.cd = 0.15 + ((start_id + i) % 5) * 0.07
		var sector: String = d.sector
		var xm := X_SECTOR_MULT
		f.lifesteal = (TV.forest.lifesteal[lv.call("forest")] * xm if sector == "forest" else 0.0) + (0.12 if "vampire_chip" in aug else 0.0)
		f.bleed_chance = (minf(1.0, TV.meadow.chance[lv.call("meadow")] * xm) if sector == "meadow" else 0.0) + (0.1 if "utilization" in aug else 0.0)
		f.poison_chance = (minf(1.0, TV.desert.chance[lv.call("desert")] * xm) if sector == "desert" else 0.0) + (0.1 if "utilization" in aug else 0.0)
		f.poison_power = TV.desert.power[lv.call("desert")] * xm if sector == "desert" else 0.01
		f.echo_chance = minf(1.0, TV.cave.chance[lv.call("cave")] * xm) if sector == "cave" else 0.0
		f.slow_on_hit = minf(0.7, TV.swamp.slow[lv.call("swamp")] * xm) if sector == "swamp" else 0.0
		f.temper = TV.lava.temper[lv.call("lava")] * xm if sector == "lava" else 0.0
		f.regen_pct = regen
		f.dodge = 0.12 if "oneness" in aug else 0.0
		f.dmg_taken = 0.88 if "gear" in aug else 1.0
		f.dmg_dealt = overload if "overload" in aug else 1.0
		f.double_cast = is_scoring and hb.get("double_cast", false)
		f.invuln_t = maxf(hb.get("invuln", 0.0) if is_scoring else 0.0, 2.0 if "opening_guard" in aug else 0.0)
		f.is_boss = is_boss
		f.scoring = is_scoring
		f.execute_bonus = 0.2 if "unstable_sync" in aug else 0.0
		out.append(f)
	return {"fighters": out, "hand": hand}

# ───────────────────────── 유틸 ─────────────────────────
func by_id(id: int) -> Fighter:
	if id < 0:
		return null
	for f in fighters:
		if f.id == id:
			return f
	return null

func enemies_of(f: Fighter) -> Array[Fighter]:
	var out: Array[Fighter] = []
	for o in fighters:
		if o.alive and o.team != f.team:
			out.append(o)
	return out

func allies_of(f: Fighter) -> Array[Fighter]:
	var out: Array[Fighter] = []
	for o in fighters:
		if o.alive and o.team == f.team:
			out.append(o)
	return out

func occupied(c: Vector2i) -> bool:
	for f in fighters:
		if f.alive and f.cell == c:
			return true
	return false

static func _star_pow(f: Fighter) -> float:
	return Defs.SPELL_STAR_MULT[f.star]

static func add_status(f: Fighter, kind: String, t: float, power: float = 0.0) -> void:
	var ex := f.get_status(kind)
	if ex:
		ex.t = maxf(ex.t, t)
		ex.power = maxf(ex.power, power)
	else:
		f.statuses.append(Status.new(kind, t, power))

static func current_as(f: Fighter) -> float:
	var v := f.base_as
	var slow := f.get_status("slow")
	if slow: v *= 1.0 - slow.power
	var rally := f.get_status("rally")
	if rally: v *= 1.0 + rally.power
	var tmp := f.get_status("temper")
	if tmp: v *= 1.0 + tmp.power
	if f.berserk: v *= 2.0
	return maxf(0.2, v)

func _ev(type: String, data: Dictionary) -> void:
	if not record:
		return
	data["t"] = time
	data["type"] = type
	events.append(data)

func deal_damage(src: Fighter, dst: Fighter, raw: float, magic: bool, crit := false, dot := false) -> float:
	if not dst.alive or dst.invuln_t > 0.0:
		return 0.0
	if not dot and src and dst.dodge > 0.0 and rng.next() < dst.dodge:
		_ev("miss", {"dst": dst.id})
		return 0.0
	var amt := raw
	if not dot:
		var tmp := dst.get_status("temper")
		amt *= 100.0 / (100.0 + maxf(0.0, dst.mr if magic else dst.armor) * (1.0 + (tmp.power if tmp else 0.0)))
	amt *= dst.dmg_taken
	if src:
		amt *= src.dmg_dealt
		if src.execute_bonus > 0.0 and dst.hp < dst.max_hp * 0.5:
			amt *= 1.0 + src.execute_bonus
	amt = maxf(1.0, amt)
	if dst.shield > 0.0:
		var absorbed := minf(dst.shield, amt)
		dst.shield -= absorbed
		amt -= absorbed
	dst.hp -= amt
	dst.total_taken += amt
	dst.hit_flash = 0.15
	if not dot:
		dst.mana = minf(dst.max_mana, dst.mana + minf(12.0, amt * 0.035))
	if src:
		src.total_damage += amt
		if src.lifesteal > 0.0 and not dot:
			heal(src, amt * src.lifesteal, true)
	_ev("dmg", {"dst": dst.id, "amount": roundi(amt), "crit": crit, "magic": magic, "dot": dot})
	if dst.hp <= 0.0:
		_kill(dst, src)
	elif dst.temper > 0.0 and not dst.tempered and dst.hp < dst.max_hp * 0.5: # 용암 '단조': 두드릴수록 단단해진다
		dst.tempered = true
		add_status(dst, "temper", TEMPER_TIME, dst.temper)
		_ev("temper", {"dst": dst.id})
	return amt

func heal(f: Fighter, amount: float, silent := false) -> void:
	if not f.alive:
		return
	var before := f.hp
	f.hp = minf(f.max_hp, f.hp + amount)
	if not silent and f.hp - before > 1.0:
		_ev("heal", {"dst": f.id, "amount": roundi(f.hp - before)})

func _kill(f: Fighter, by: Fighter = null) -> void:
	var team := f.team
	if f.def == "hana" and not f.reborn: # 하나: "넘어지면, 처음부터 다시." 한 판에 한 번
		f.reborn = true
		f.hp = f.max_hp * Defs.HANA_REBIRTH
		f.statuses.clear()
		f.invuln_t = maxf(f.invuln_t, 0.6)
		_ev("revive", {"dst": f.id, "why": "rebirth"})
		return
	if not revived[team] and "phase_shift" in augments[team]:
		revived[team] = true
		f.hp = f.max_hp * 0.5
		f.statuses.clear()
		_ev("revive", {"dst": f.id})
		return
	f.alive = false
	f.hp = 0.0
	_ev("death", {"dst": f.id, "src": by.id if by else -1})

func _find_target(f: Fighter) -> Fighter:
	var best: Fighter = null
	var bd := 1e9
	for e in enemies_of(f):
		var d := Hex.dist(f.cell, e.cell) + e.hp / (e.max_hp * 50.0)
		if d < bd:
			bd = d
			best = e
	return best

func _on_hit(f: Fighter, t: Fighter) -> void:
	if f.bleed_chance > 0.0 and rng.next() < f.bleed_chance: add_status(t, "bleed", 3.0, 0.025)
	if f.poison_chance > 0.0 and rng.next() < f.poison_chance: add_status(t, "poison", 4.0, f.poison_power)
	if f.slow_on_hit > 0.0: add_status(t, "slow", 3.0, f.slow_on_hit)

func _basic_attack(f: Fighter, t: Fighter) -> void:
	f.attack_anim = 0.3
	_ev("attack", {"src": f.id, "dst": t.id, "ranged": f.range >= 3}) # 사거리 2 전사·큰 탱커는 찌르기(투사체 없음)
	if f.has_status("dazzle") and rng.next() < 0.5: # 미라주의 아지랑이: 거울에 비친 쪽을 때린다
		_ev("miss", {"dst": t.id})
		f.mana = minf(f.max_mana, f.mana + 10.0)
		return
	var crit := rng.next() < f.crit
	deal_damage(f, t, f.ad * (1.5 if crit else 1.0), false, crit)
	_on_hit(f, t)
	if f.echo_chance > 0.0 and t.alive and rng.next() < f.echo_chance:
		deal_damage(f, t, f.ad * 0.7, false)
	f.mana = minf(f.max_mana, f.mana + 10.0)

# ───────────────────────── 스킬 ─────────────────────────
## 조커의 '흉내': 살아 있는 아군 중 가장 비싼(같으면 별이 높은) 유닛
func _mimic_source(f: Fighter) -> Fighter:
	var best: Fighter = null
	var bs := -1
	for a in allies_of(f):
		if a == f or a.def == Defs.WILD_ID:
			continue
		var s: int = Defs.unit(a.def).cost * 10 + a.star
		if s > bs:
			bs = s
			best = a
	return best

func _cast(f: Fighter) -> void:
	var d: Dictionary = Defs.unit(f.def)
	var ab: Dictionary = d.ability
	if d.id == Defs.WILD_ID:
		var src := _mimic_source(f)
		if src:
			ab = (Defs.unit(src.def).ability as Dictionary).duplicate()
			ab.power = ab.power * MIMIC_POWER
			_ev("mimic", {"src": f.id, "of": src.id})
	var target := by_id(f.target)
	var sp: float = _star_pow(f) * Defs.SPELL_COST_MULT[Defs.unit(f.def).cost]
	var power: float = ab.power
	var is_magic := power >= 10.0
	var status: String = ab.get("status", "")
	var duration: float = ab.get("duration", 3.0)
	var radius: int = ab.get("radius", 0)
	var mag := func(v: float) -> float: return v * sp * f.ap
	var val := func(p: float) -> float: return f.ad * p * (0.85 + 0.15 * f.ap) if p < 10.0 else p * sp * f.ap
	var apply_status := func(e: Fighter) -> void:
		if status == "": return
		var pw := 0.0
		match status:
			"slow": pw = 0.3
			"bleed": pw = 0.03
			"poison": pw = 0.012
			"burn": pw = 0.03
		add_status(e, "stun" if status == "petrify" else status, duration, pw)
	_ev("cast", {"src": f.id, "dst": target.id if target else -1, "kind": ab.kind, "radius": radius})
	f.cast_flash = 0.6
	match ab.kind:
		"strike":
			if target == null: return
			var dealt := deal_damage(f, target, val.call(power), is_magic)
			apply_status.call(target)
			if d.id == "bat": heal(f, dealt * 0.5)
			if d.id == "lizard_king" and not target.alive: f.mana = f.max_mana * 0.5
		"cleave":
			if target == null: return
			var r := maxi(1, radius)
			for e in enemies_of(f):
				if Hex.dist(e.cell, target.cell) <= r:
					deal_damage(f, e, val.call(power), is_magic)
					apply_status.call(e)
		"bolt":
			var n := radius if radius >= 3 else 1
			var es := enemies_of(f)
			es.sort_custom(func(x, y): return Hex.dist(f.cell, x.cell) < Hex.dist(f.cell, y.cell))
			var splash := radius if radius > 0 and radius < 3 else 0
			for e in es.slice(0, n):
				deal_damage(f, e, val.call(power), true)
				apply_status.call(e)
				if splash > 0:
					for o in enemies_of(f):
						if o != e and Hex.dist(o.cell, e.cell) <= splash:
							deal_damage(f, o, val.call(power) * 0.5, true)
		"heal":
			if d.id == "crocodile" and target:
				deal_damage(f, target, mag.call(180.0), true)
			var tgt := f
			if d.id == Defs.WILD_ID:
				var allies := allies_of(f)
				allies.sort_custom(func(x, y): return x.hp / x.max_hp < y.hp / y.max_hp)
				tgt = allies[0] if allies.size() > 0 else null
			if tgt:
				heal(tgt, tgt.max_hp * power * (0.8 + 0.2 * sp) * f.ap)
				if status == "regen": add_status(tgt, "regen", duration, 0.04)
		"shield":
			f.shield += mag.call(power)
			f.shield_t = duration
		"stun":
			if target == null: return
			var hits: Array = []
			if radius > 0:
				for e in enemies_of(f):
					if Hex.dist(e.cell, target.cell) <= radius:
						hits.append(e)
			else:
				hits = [target]
			for e in hits:
				deal_damage(f, e, mag.call(power), true)
				add_status(e, "stun", duration)
				if status != "" and status != "petrify":
					apply_status.call(e)
		"dot":
			if target == null: return
			for e in enemies_of(f):
				if Hex.dist(e.cell, target.cell) <= radius:
					deal_damage(f, e, mag.call(power), true)
					apply_status.call(e)
		"rally":
			for a in allies_of(f):
				if Hex.dist(a.cell, f.cell) <= maxi(2, radius):
					add_status(a, "rally", duration, power * (0.8 + 0.2 * sp))
		"gold":
			if target: deal_damage(f, target, mag.call(power), true)
			if rng.next() < 0.5:
				gold_team[f.team] += 1
				gold_earned = gold_team[0]
				_ev("gold", {"src": f.id})
		"leap":
			var es := enemies_of(f)
			if es.is_empty(): return
			es.sort_custom(func(x, y): return Hex.dist(f.cell, x.cell) > Hex.dist(f.cell, y.cell))
			var far: Fighter = es[0]
			var spots: Array = []
			for c in Hex.neighbors(far.cell):
				if not occupied(c):
					spots.append(c)
			spots.sort_custom(func(x, y): return Hex.dist(f.cell, x) < Hex.dist(f.cell, y))
			if spots.size() > 0:
				f.from_cell = f.cell
				f.cell = spots[0]
				f.move_t = 0.4
			f.target = far.id
			deal_damage(f, far, val.call(power), is_magic)
			if status == "stun": add_status(far, "stun", duration)
			elif status != "" and far.alive: apply_status.call(far)
		"ambush": # 쉬쉬: 눈 속에 숨었다가(잠깐 무적) 체력이 가장 낮은 적 뒤에서 한 번에
			var es := enemies_of(f)
			if es.is_empty(): return
			es.sort_custom(func(x, y): return x.hp < y.hp or (x.hp == y.hp and x.id < y.id))
			var prey: Fighter = es[0]
			var spots: Array = []
			for c in Hex.neighbors(prey.cell):
				if not occupied(c):
					spots.append(c)
			spots.sort_custom(func(x, y): return Hex.dist(f.cell, x) > Hex.dist(f.cell, y) or (Hex.dist(f.cell, x) == Hex.dist(f.cell, y) and (x.x < y.x or (x.x == y.x and x.y < y.y))))
			if spots.size() > 0:
				f.from_cell = f.cell
				f.cell = spots[0]
				f.move_t = 0.4
			f.invuln_t = maxf(f.invuln_t, 0.6)
			f.target = prey.id
			deal_damage(f, prey, val.call(power), false)
			if prey.alive: add_status(prey, "stun", duration)
		"mirror": # 미라주: 가까운 적 셋에게 거울빛 + 아지랑이(평타 절반이 빗나감)
			var es := enemies_of(f)
			es.sort_custom(func(x, y): return Hex.dist(f.cell, x.cell) < Hex.dist(f.cell, y.cell) or (Hex.dist(f.cell, x.cell) == Hex.dist(f.cell, y.cell) and x.id < y.id))
			for e in es.slice(0, maxi(1, radius)):
				deal_damage(f, e, mag.call(power), true)
				if e.alive: add_status(e, "dazzle", duration)
		"hoard": # 모아: 모아 둔 도토리로 자기 방패 + 곁의 아군에게 나눠 주기
			var amt: float = mag.call(power)
			f.shield += amt
			f.shield_t = duration
			for a in allies_of(f):
				if a != f and Hex.dist(a.cell, f.cell) <= maxi(1, radius):
					a.shield += amt * 0.4
					a.shield_t = maxf(a.shield_t, duration)
					_ev("ward", {"src": f.id, "dst": a.id})
		"bellows": # 풀무 두꺼비: 따뜻한 바람으로 자기와 곁의 아군 회복
			var amt: float = f.max_hp * power * (0.8 + 0.2 * sp) * f.ap
			heal(f, amt)
			for a in allies_of(f):
				if a != f and Hex.dist(a.cell, f.cell) <= maxi(1, radius):
					heal(a, a.max_hp * power * BELLOWS_SPLASH * (0.8 + 0.2 * sp) * f.ap)
					_ev("warm", {"src": f.id, "dst": a.id})
		"mint": # 화로장 살라: 조폐 망치 — 세게 내려치고 기절, 이 한 방으로 쓰러뜨리면 칩 하나를 찍어 낸다
			if target == null: return
			deal_damage(f, target, val.call(power), is_magic)
			if target.alive:
				add_status(target, "stun", duration)
			else:
				gold_team[f.team] += 1
				gold_earned = gold_team[0]
				_ev("gold", {"src": f.id, "mint": true})
		"fold": # 이레: 가장 다친 아군을 카드처럼 접어 잠깐 지키고 조금 회복
			var allies := allies_of(f)
			allies.sort_custom(func(x, y): return x.hp / x.max_hp < y.hp / y.max_hp or (x.hp / x.max_hp == y.hp / y.max_hp and x.id < y.id))
			var tgt: Fighter = allies[0] if allies.size() > 0 else f
			tgt.invuln_t = maxf(tgt.invuln_t, duration + 0.2 * (f.star - 1))
			heal(tgt, tgt.max_hp * power * (0.8 + 0.2 * sp) * f.ap)
			_ev("fold", {"src": f.id, "dst": tgt.id})

## 숨은 반응: 이레와 전설 넷이 한 팀에 모두 있으면 서로를 알아보는 듯 잠깐 빨라진다 (본인들은 이유를 모른다)
func _reunion(fs: Array) -> void:
	var need := {Defs.IRRY_ID: null}
	for id in Defs.LEGEND_IDS:
		need[id] = null
	for f in fs:
		if need.has(f.def) and need[f.def] == null:
			need[f.def] = f
	if need.values().has(null):
		return
	var ids: Array = []
	for id in need:
		var f: Fighter = need[id]
		add_status(f, "rally", 5.0, 0.2)
		ids.append(f.id)
	_ev("reunion", {"ids": ids})

# ───────────────────────── 메인 틱 ─────────────────────────
## 달아오른 모루: 보스가 살아 있는 동안 HOT_ANVIL_EVERY 초마다 아군(0팀) 하나가 화상
func _tick_hot_anvil(dt: float) -> void:
	anvil_t += dt
	if anvil_t < HOT_ANVIL_EVERY:
		return
	anvil_t -= HOT_ANVIL_EVERY
	if not fighters.any(func(f): return f.alive and f.is_boss):
		return
	var pool := fighters.filter(func(f): return f.alive and f.team == 0)
	if pool.is_empty():
		return
	var f: Fighter = pool[rng.randi_below(pool.size())]
	add_status(f, "burn", HOT_ANVIL_BURN[0], HOT_ANVIL_BURN[1])
	_ev("anvil", {"dst": f.id})

func step(dt: float = TICK) -> void:
	if over:
		return
	time += dt
	if hot_anvil:
		_tick_hot_anvil(dt)
	for f in fighters:
		if not f.alive:
			continue
		f.cast_flash = maxf(0.0, f.cast_flash - dt)
		f.hit_flash = maxf(0.0, f.hit_flash - dt)
		f.attack_anim = maxf(0.0, f.attack_anim - dt)
		f.invuln_t = maxf(0.0, f.invuln_t - dt)
		if f.shield_t > 0.0:
			f.shield_t -= dt
			if f.shield_t <= 0.0:
				f.shield = 0.0
		if f.regen_pct > 0.0: heal(f, f.max_hp * f.regen_pct * dt, true)
		if f.mana_regen > 0.0: f.mana = minf(f.max_mana, f.mana + f.mana_regen * dt)
		for st in f.statuses:
			st.t -= dt
			st.age += dt
			if st.kind == "bleed" or st.kind == "burn":
				deal_damage(null, f, f.max_hp * st.power * dt, true, false, true)
			elif st.kind == "poison":
				deal_damage(null, f, f.max_hp * (st.power + 0.006 * st.age) * dt, true, false, true)
			elif st.kind == "regen":
				heal(f, f.max_hp * st.power * dt, true)
		f.statuses = f.statuses.filter(func(s): return s.t > 0.0)
		if not f.alive:
			continue
		if f.is_boss and not f.berserk and f.hp < f.max_hp * 0.5 and f.def == "orc_lord":
			f.berserk = true
		if f.move_t < 1.0:
			f.move_t = minf(1.0, f.move_t + dt / MOVE_TIME)
			if f.move_t >= 1.0:
				f.from_cell = Vector2i(-1, -1)
			continue
		if f.has_status("stun"):
			continue
		var t := by_id(f.target)
		if t == null or not t.alive:
			t = _find_target(f)
			f.target = t.id if t else -1
		if t == null:
			continue
		var dist := Hex.dist(f.cell, t.cell)
		if f.mana >= f.max_mana and dist <= maxi(f.range, 4):
			f.mana = 0.0
			_cast(f)
			if f.double_cast:
				_cast(f)
			continue
		if dist <= f.range:
			f.cd -= dt
			if f.cd <= 0.0:
				_basic_attack(f, t)
				f.cd = 1.0 / current_as(f)
		else:
			var best := _next_step(f, t) if MOVE_MODE == 1 else Vector2i(-1, -1)
			if MOVE_MODE != 1:
				var bd := dist
				for c in Hex.neighbors(f.cell):
					if occupied(c):
						continue
					var d2 := Hex.dist(c, t.cell)
					if d2 < bd:
						bd = d2
						best = c
			if best.x < 0 and MOVE_MODE == 2:
				best = _sidestep_or_retarget(f, t)
			if best.x >= 0:
				f.from_cell = f.cell
				f.cell = best
				f.move_t = 0.0
			else:
				f.target = -1
				idle_time[f.team] += dt
	var a := false
	var b := false
	for f in fighters:
		if f.alive:
			if f.team == 0: a = true
			else: b = true
	if not a or not b or time >= time_limit:
		over = true
		winner = 0 if a and not b else (1 if b and not a else -1)
		if winner == -1 and tiebreak == "hp":
			var r0 := hp_ratio(0)
			var r1 := hp_ratio(1)
			winner = 0 if r0 > r1 else (1 if r1 > r0 else -1)
			judged = winner != -1

## 길찾기: 빈칸만 지나 대상을 칠 수 있는 가장 가까운 칸까지의 첫걸음 (없으면 다른 적 중 닿을 수 있는 쪽)
func _next_step(f: Fighter, t: Fighter) -> Vector2i:
	var order: Array = [t]
	for e in enemies_of(f):
		if e != t:
			order.append(e)
	order.sort_custom(func(x, y): return (x == t and y != t) or (x != t and y != t and Hex.dist(f.cell, x.cell) < Hex.dist(f.cell, y.cell)))
	for tgt in order:
		var step := _bfs_step(f, tgt)
		if step.x >= 0:
			if tgt != t:
				f.target = tgt.id
			return step
	return Vector2i(-1, -1)

func _bfs_step(f: Fighter, t: Fighter) -> Vector2i:
	var prev := {f.cell: f.cell}
	var q: Array[Vector2i] = [f.cell]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		if c != f.cell and Hex.dist(c, t.cell) <= f.range:
			var s := c
			while prev[s] != f.cell:
				s = prev[s]
			return s
		for n in Hex.neighbors(c):
			if prev.has(n) or occupied(n):
				continue
			prev[n] = c
			q.append(n)
	return Vector2i(-1, -1)

## 막혔을 때: 거리가 같은 옆칸으로 비켜서거나, 바로 칠 수 있는 다른 적이 있으면 그쪽으로
func _sidestep_or_retarget(f: Fighter, t: Fighter) -> Vector2i:
	for e in enemies_of(f):
		if e != t and Hex.dist(f.cell, e.cell) <= f.range:
			f.target = e.id
			return Vector2i(-1, -1)
	var dist := Hex.dist(f.cell, t.cell)
	var opts: Array[Vector2i] = []
	for c in Hex.neighbors(f.cell):
		if not occupied(c) and Hex.dist(c, t.cell) == dist and c != f.from_cell:
			opts.append(c)
	if not opts.is_empty():
		return opts[rng.randi_below(opts.size())]
	return Vector2i(-1, -1)

## 팀의 남은 체력 비율(시작 체력 합 대비)
func hp_ratio(team: int) -> float:
	var cur := 0.0
	var mx := 0.0
	for f in fighters:
		if f.team == team:
			mx += f.max_hp
			if f.alive: cur += maxf(0.0, f.hp)
	return cur / maxf(1.0, mx)

## 결과만 필요한 전투: 사건 기록 없이 끝까지
func quiet() -> Combat:
	record = false
	events.clear()
	return self

func run_to_end() -> Combat:
	var guard := 0
	while not over and guard < 2000:
		step()
		guard += 1
	return self

func survivors_damage(team: int) -> int:
	var s := 0
	for f in fighters:
		if f.alive and f.team == team:
			s += 2 if f.star >= 2 else 1
	return s
