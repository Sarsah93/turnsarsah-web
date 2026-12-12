# 기록: 도감(만난 것), 누적 통계, 업적. user://gapday.cfg 의 [codex] [stats] [achievements] 구역에 저장.
# 메모리에 들고 있다가 라운드/판이 끝날 때 flush() 로 한 번에 쓴다 (설정 저장과 섞이지 않게 매번 파일을 새로 읽어 해당 구역만 덮어씀).
class_name Records
extends RefCounted

const CFG_PATH := "user://gapday.cfg"
const KINDS := ["unit", "item", "hand", "trait", "boss", "augment", "star3"]

# 업적: id, 아이콘, 조건(통계 키, 목표값). once = 한 번에 되는 업적 → 진행 막대 없이 표시
const ACHIEVEMENTS := [
	{"id": "first_game", "icon": "confetti", "stat": "games", "goal": 1, "once": true},
	{"id": "top4", "icon": "medal", "stat": "top4", "goal": 1, "once": true},
	{"id": "champion", "icon": "crown", "stat": "wins", "goal": 1, "once": true},
	{"id": "champion5", "icon": "trophy", "stat": "wins", "goal": 5},
	{"id": "veteran", "icon": "dice", "stat": "games", "goal": 10},
	{"id": "star3", "icon": "star", "stat": "max_star", "goal": 3},
	{"id": "star4", "icon": "star_glow", "stat": "max_star", "goal": 4},
	{"id": "hand_straight", "icon": "stairs", "stat": "best_hand", "goal": 4, "once": true},
	{"id": "hand_four", "icon": "cards", "stat": "best_hand", "goal": 7, "once": true},
	{"id": "hand_royal", "icon": "gem", "stat": "best_hand", "goal": 9, "once": true},
	{"id": "champ_hard", "icon": "swords", "stat": "win_tier", "goal": 3, "once": true},
	{"id": "champ_nightmare", "icon": "bolt", "stat": "win_tier", "goal": 4, "once": true},
	{"id": "top4_nightmare", "icon": "shield", "stat": "top4_tier", "goal": 4, "once": true},
	{"id": "crown_hard", "icon": "crown", "stat": "crown_tier", "goal": 3, "once": true},
	{"id": "endless_nightmare", "icon": "infinity", "stat": "endless_best_nightmare", "goal": 1001, "once": true},
	{"id": "rich", "icon": "pouch", "stat": "max_gold", "goal": 50},
	{"id": "streak5", "icon": "fire", "stat": "max_streak", "goal": 5},
	{"id": "joker", "icon": "card", "stat": "joker_games", "goal": 1, "once": true},
	{"id": "boss_all", "icon": "map", "stat": "bosses", "goal": 5},
	{"id": "codex_half", "icon": "book", "stat": "units_seen", "goal": 20},
	{"id": "codex_all", "icon": "books", "stat": "units_seen", "goal": 41},
	{"id": "story_ch1", "icon": "compass", "stat": "story_chapters", "goal": 1, "once": true},
	{"id": "story_all", "icon": "rainbow", "stat": "story_chapters", "goal": 6},
	{"id": "story_stars", "icon": "sparkle", "stat": "story_stars", "goal": 63},
]

static var codex := {}         # kind → {id: true}
static var stats := {}         # 누적 수치 + unit_use{def:n} + bosses_beaten{sector:true}
static var achieved := {}      # id → 달성 시각(unix)
static var fresh: Array = []   # 이번 판에 새로 딴 업적 (결과 화면에 표시)
static var _loaded := false
static var save_enabled := true

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	# 테스트·시뮬(헤드리스)은 진짜 기록에 섞이지 않게 메모리에서만
	if DisplayServer.get_name() == "headless":
		save_enabled = false
		return
	var c := SaveFile.cfg()
	for k in KINDS:
		codex[k] = SaveFile.val(c, "codex", k, {})
	stats = SaveFile.val(c, "stats", "all", {})
	achieved = SaveFile.val(c, "achievements", "all", {})

## 진행 기록을 지웠을 때(설정 → 기록 초기화) 다시 읽기
static func reload() -> void:
	_loaded = false
	codex = {}
	stats = {}
	achieved = {}
	fresh = []
	_ensure()

static func flush() -> void:
	if not save_enabled or not _loaded:
		return
	var c := SaveFile.cfg()
	for k in KINDS:
		c.set_value("codex", k, codex.get(k, {}))
	c.set_value("stats", "all", stats)
	c.set_value("achievements", "all", achieved)
	SaveFile.save()

# ───────────────────────── 도감 ─────────────────────────
static func see(kind: String, id: String) -> void:
	_ensure()
	var d: Dictionary = codex.get(kind, {})
	if d.has(id):
		return
	d[id] = true
	codex[kind] = d
	if kind == "unit":
		stats["units_seen"] = d.size()

static func seen(kind: String, id: String) -> bool:
	_ensure()
	return (codex.get(kind, {}) as Dictionary).has(id)

static func seen_count(kind: String) -> int:
	_ensure()
	return (codex.get(kind, {}) as Dictionary).size()

# ───────────────────────── 통계 ─────────────────────────
static func stat(key: String, def: Variant = 0) -> Variant:
	_ensure()
	return stats.get(key, def)

static func add(key: String, n := 1) -> void:
	_ensure()
	stats[key] = int(stats.get(key, 0)) + n

static func high(key: String, v: float) -> void:
	_ensure()
	if v > float(stats.get(key, 0)):
		stats[key] = v

static func low(key: String, v: int) -> void:
	_ensure()
	if not stats.has(key) or v < int(stats[key]):
		stats[key] = v

static func bump_in(key: String, id: String, n := 1) -> void:
	_ensure()
	var d: Dictionary = stats.get(key, {})
	d[id] = int(d.get(id, 0)) + n
	stats[key] = d

## 판이 끝났을 때 한 번: 등수·사용 유닛 등을 쌓고 업적 확인
static func record_game(summary: Dictionary) -> void:
	_ensure()
	var place: int = summary.place
	add("games")
	add("place_sum", place)
	if place <= 4:
		add("top4")
	if place == 1:
		add("wins")
	low("best_place", place)
	for def in summary.get("units", []):
		bump_in("unit_use", def)
	if "wild_bot" in summary.get("units", []):
		add("joker_games")
	_record_diff(summary)
	add("damage", int(summary.get("damage", 0)))
	high("best_round", float(summary.get("round_n", 0)))
	check_achievements()
	flush()

## 난이도별 기록: games_/wins_/top4_/best_place_<난이도>, 그리고 이긴 가장 높은 난이도(쉬움 1 … 악몽 4, 골고루 0)
const DIFF_TIER := {"easy": 1, "normal": 2, "hard": 3, "nightmare": 4}
static func _record_diff(summary: Dictionary) -> void:
	var d := str(summary.get("diff", ""))
	if d == "":
		return
	var place: int = summary.place
	add("games_" + d)
	low("best_place_" + d, place)
	var tier: int = DIFF_TIER.get(d, 0)
	if place <= 4:
		add("top4_" + d)
		high("top4_tier", tier)
	if place == 1:
		add("wins_" + d)
		high("win_tier", tier)
	if summary.get("crown", false):
		add("crowns_" + d)
		high("crown_tier", tier)

static func check_achievements() -> void:
	_ensure()
	var bb: Dictionary = stats.get("bosses_beaten", {})
	stats["bosses"] = bb.size()
	for a in ACHIEVEMENTS:
		if achieved.has(a.id):
			continue
		if float(stats.get(a.stat, 0)) >= float(a.goal):
			achieved[a.id] = int(Time.get_unix_time_from_system())
			fresh.append(a.id)

static func progress(a: Dictionary) -> float:
	_ensure()
	return clampf(float(stats.get(a.stat, 0)) / float(a.goal), 0.0, 1.0)
