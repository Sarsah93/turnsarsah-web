# 꾸미기(코스메틱): 유닛 스킨. 보이는 것만 바꾸고 능력치·판정은 같다.
# 스킨을 가졌는지는 진행 기록(원정 별·챕터, 업적)에서 바로 계산한다 → 저장이 꼬여도 잃지 않음.
# 저장하는 것: 끼운 스킨(equipped {unit: skin}), 이미 본 스킨(seen) → 새 스킨 알림용.
class_name Cosmetics
extends RefCounted

const CFG_PATH := "user://gapday.cfg"

## src: {"chapter": n} 원정 n장 클리어 / {"stars": n} 원정 별 n개 / {"ach": id} 업적 / {"premium": true} 추후 유료
## model: 유닛 모델 spec 위에 덮어쓰는 값 (acc = 추가 장식 목록)
const SKINS := [
	# ── 펫: 보드 왼쪽에 서 있는 내 와일디 (unit = PET) ──
	{"id": "pet_cadet", "unit": "pet", "src": {"chapter": 0},
		"model": {"skin": "#e6fbf1", "accent": "#ff8a3d", "acc": ["cadet_cap"], "acc_color": "#3fbf8f"}},
	{"id": "goblin_festival", "unit": "goblin", "src": {"chapter": 1},
		"model": {"skin": "#a6e07a", "accent": "#ff8fb8", "acc": ["flowers"], "eyes": "big"}},
	{"id": "mummy_sundial", "unit": "mummy", "src": {"chapter": 2},
		"model": {"skin": "#f7e7b4", "accent": "#4a7fd1", "bandage_color": "#ffd35c", "acc": ["sparkles"], "acc_color": "#ffe9a0"}},
	{"id": "orc_kid_drummer", "unit": "orc_kid", "src": {"chapter": 3},
		"model": {"skin": "#8cc87a", "accent": "#ffb627", "weapon": "drumstick", "acc": ["headband"], "acc_color": "#ff5f6d"}},
	{"id": "bat_crystal", "unit": "bat", "src": {"chapter": 4},
		"model": {"skin": "#8f9fe0", "accent": "#a0e0ff", "acc": ["gems"], "acc_color": "#a0e0ff"}},
	{"id": "turtle_lotus", "unit": "turtle", "src": {"chapter": 5},
		"model": {"skin": "#8cc8a0", "accent": "#ff9ec4", "acc": ["lotus"]}},
	{"id": "wild_joker", "unit": "wild_bot", "src": {"chapter": 6},
		"model": {"accent": "#7f5aa8", "acc": ["jester"]}},
	{"id": "slime_berry", "unit": "slime", "src": {"stars": 21},
		"model": {"skin": "#ff6f8e", "accent": "#ffd1dc", "acc": ["leaf", "seeds"]}},
	{"id": "golden_goblin_midnight", "unit": "golden_goblin", "src": {"stars": 42},
		"model": {"skin": "#8a78d8", "accent": "#c8d2ff", "crown_color": "#e8eeff", "acc": ["sparkles"], "acc_color": "#c8d2ff"}},
	{"id": "sphinx_starry", "unit": "sphinx", "src": {"stars": 63},
		"model": {"skin": "#8f9cf0", "accent": "#ffd35c", "pharaoh_color": "#3a3a8a", "belly": "#e8ecff", "acc": ["sparkles"], "acc_color": "#fff3a0"}},
	{"id": "goblin_lord_gold", "unit": "goblin_lord", "src": {"ach": "champion"},
		"model": {"skin": "#6cc06a", "accent": "#8a5ad8", "belly": "#ffe9a0", "crown_color": "#ffe066", "acc": ["sparkles"], "acc_color": "#ffe066"}},
	{"id": "hobgoblin_knight", "unit": "hobgoblin", "src": {"ach": "hand_royal"},
		"model": {"skin": "#f0b070", "accent": "#ffd35c", "helmet_color": "#ffd35c"}},
	{"id": "troll_snow", "unit": "troll", "src": {"ach": "streak5"},
		"model": {"skin": "#e4eefa", "accent": "#8fb8e0", "belly": "#ffffff", "acc": ["beanie"], "acc_color": "#ff6b8a"}},
	{"id": "wolf_rider_arctic", "unit": "wolf_rider", "src": {"ach": "codex_all"},
		"model": {"skin": "#8fd1c0", "accent": "#5a7fc8", "mount": "#f4f6ff", "acc": ["beanie"], "acc_color": "#5ac8e0"}},
	# ── 시즌 한정 (시안 전체는 scripts/dev/season_skin_sheet.gd) ──
	{"id": "goblin_archer_rudolph", "unit": "goblin_archer", "src": {"season": "christmas"},
		"model": {"hood": "", "skin": "#a8dd88", "acc": ["antlers", "rednose"], "eyes": "big"}},
	{"id": "sand_golem_tree", "unit": "sand_golem", "src": {"season": "christmas"},
		"model": {"skin": "#3f8a52", "accent": "#2f6a3a", "acc": ["lights", "star_top"]}},
	{"id": "cave_bear_santa", "unit": "cave_bear", "src": {"season": "christmas"},
		"model": {"accent": "#e0404a", "acc": ["santa", "beard"]}},
	{"id": "mummy_franken", "unit": "mummy", "src": {"season": "halloween"},
		"model": {"skin": "#a8d890", "bandage_color": "#e8e0c8", "eyes": "half", "acc": ["bolts", "stitches"]}},
	{"id": "bat_vampire", "unit": "bat", "src": {"season": "halloween"},
		"model": {"skin": "#3a2a4a", "accent": "#d0304a", "eyes": "glow", "mouth": "fang", "acc": ["collar"]}},
	{"id": "wraith_wisp", "unit": "wraith", "src": {"season": "halloween"},
		"model": {"skin": "#e0d4ff", "hood": "#b48cff", "acc": ["wisps"]}},
	{"id": "slime_choco_berry", "unit": "slime", "src": {"season": "valentine"},
		"model": {"skin": "#ffb3cf", "accent": "#fff0f6", "acc": ["choco_drip", "cherry"]}},
	{"id": "vulture_cupid", "unit": "vulture", "src": {"season": "valentine"},
		"model": {"skin": "#fff0f6", "accent": "#ffb3d1", "acc": ["halo", "heart_clip"]}},
	{"id": "slann_heart_king", "unit": "slann", "src": {"season": "valentine"},
		"model": {"crown_color": "#ff8fb8", "weapon": "heart_wand", "acc": ["hearts_orbit"]}},
	{"id": "wild_macaron", "unit": "wild_bot", "src": {"season": "whiteday"},
		"model": {"skin": "#fff0f6", "accent": "#b8e8d0", "acc": ["macaron"]}},
	{"id": "sand_snake_marshmallow", "unit": "sand_snake", "src": {"season": "whiteday"},
		"model": {"skin": "#fff8f0", "accent": "#ffd6e6", "eyes": "happy", "marks": ["blush"], "acc": ["cherry"]}},
	{"id": "skink_lollipop", "unit": "skink", "src": {"season": "whiteday"},
		"model": {"skin": "#ffb3d1", "accent": "#ffffff", "weapon": "lollipop"}},
]

## 펫(보드 옆 내 와일디)은 유닛이 아니라서 따로 기본 모델을 둔다
const PET := "pet"
const PET_BASE := {"body": "bot", "skin": "#f4f1ff", "accent": "#ff5fa2", "eyes": "glow", "scale": 1.0}

static func base_model(def_id: String) -> Dictionary:
	return PET_BASE if def_id == PET else Defs.unit(def_id).model

## 시즌 한정 스킨을 지금 누구에게나 열어 둘지. 잠글 때 false 로 (개발 빌드 "dev" 에서는 계속 무료)
const SEASON_SKINS_OPEN := true

static var equipped := {}   # unit def → skin id
static var seen := {}       # skin id → true (알림 끔)
static var _loaded := false
static var save_enabled := true
static var _by_id := {}

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if DisplayServer.get_name() == "headless":
		save_enabled = false
		return
	var c := SaveFile.cfg()
	equipped = SaveFile.val(c, "cosmetics", "equipped", {})
	seen = SaveFile.val(c, "cosmetics", "seen", {})

static func reload() -> void:
	_loaded = false
	equipped = {}
	seen = {}
	_ensure()

static func flush() -> void:
	if not save_enabled or not _loaded:
		return
	var c := SaveFile.cfg()
	c.set_value("cosmetics", "equipped", equipped)
	c.set_value("cosmetics", "seen", seen)
	SaveFile.save()

static func skin(id: String) -> Dictionary:
	if _by_id.is_empty():
		for s in SKINS:
			_by_id[s.id] = s
	return _by_id.get(id, {})

## 옷장 순서: 같은 유닛의 스킨끼리 붙여서(그 유닛이 처음 나온 자리 기준), 안에서는 정의 순서대로
static func ordered() -> Array:
	var first := {}
	for i in SKINS.size():
		if not first.has(SKINS[i].unit):
			first[SKINS[i].unit] = i
	var idx := range(SKINS.size())
	idx.sort_custom(func(a, b):
		var fa: int = first[SKINS[a].unit]
		var fb: int = first[SKINS[b].unit]
		return fa < fb or (fa == fb and a < b))
	return idx.map(func(i): return SKINS[i])

static func skins_of(def_id: String) -> Array:
	return SKINS.filter(func(s): return s.unit == def_id)

## 모델 spec: 기본 모델 + 스킨 덮어쓰기 (없는 스킨이면 기본 그대로)
static func model_of(def_id: String, skin_id := "") -> Dictionary:
	var base: Dictionary = base_model(def_id)
	var s := skin(skin_id)
	if skin_id == "" or s.is_empty() or s.unit != def_id:
		return base
	var m := base.duplicate()
	m.merge(s.model, true)
	return m

static func owned(id: String) -> bool:
	var s := skin(id)
	if s.is_empty():
		return false
	var src: Dictionary = s.src
	if src.has("chapter"):
		return _chapter_cleared(int(src.chapter))
	if src.has("stars"):
		return Story.total_stars() >= int(src.stars)
	if src.has("ach"):
		Records._ensure()
		return Records.achieved.has(src.ach)
	if src.has("season"):
		return SEASON_SKINS_OPEN or BuildInfo.BUILD == "dev"
	return false

static func _chapter_cleared(n: int) -> bool:
	var st: Array = Story.chapter(n).get("stages", [])
	return not st.is_empty() and Story.cleared(st[-1].id)

static func owned_ids() -> Array:
	return SKINS.filter(func(s): return owned(s.id)).map(func(s): return s.id)

## 얻었지만 아직 옷장에서 못 본 스킨 수 (지도 화면 배지)
static func unseen_count() -> int:
	_ensure()
	var n := 0
	for s in SKINS:
		if owned(s.id) and not seen.has(s.id):
			n += 1
	return n

static func mark_seen(id: String) -> void:
	_ensure()
	if seen.has(id):
		return
	seen[id] = true
	flush()

## 끼운 스킨 (가진 것만 인정)
static func equipped_of(def_id: String) -> String:
	_ensure()
	var id: String = equipped.get(def_id, "")
	return id if id != "" and owned(id) else ""

static func equip(def_id: String, skin_id: String) -> void:
	_ensure()
	if skin_id == "":
		equipped.erase(def_id)
	elif owned(skin_id) and skin(skin_id).unit == def_id:
		equipped[def_id] = skin_id
	else:
		return
	flush()

## 판에 들고 가는 스킨 목록 {def: skin} (온라인 대전에서 서버로도 보냄)
static func loadout() -> Dictionary:
	_ensure()
	var out := {}
	for def_id in equipped:
		if def_id == PET:
			continue # 펫은 보드 유닛이 아님
		var id := equipped_of(def_id)
		if id != "":
			out[def_id] = id
	return out

## 얻는 방법 문구
static func source_text(id: String) -> String:
	var src: Dictionary = skin(id).get("src", {})
	if src.has("chapter"):
		var n := int(src.chapter)
		if n == 0:
			return TranslationServer.translate("SKIN_SRC_TRAINING")
		return TranslationServer.translate("SKIN_SRC_FINAL") if n == 6 else TranslationServer.translate("SKIN_SRC_CHAPTER") % n
	if src.has("stars"):
		return TranslationServer.translate("SKIN_SRC_STARS") % int(src.stars)
	if src.has("ach"):
		return TranslationServer.translate("SKIN_SRC_ACH") % TranslationServer.translate("ACH_" + src.ach)
	if src.has("season"):
		return TranslationServer.translate("SKIN_SRC_SEASON") % TranslationServer.translate("SEASON_" + src.season)
	return TranslationServer.translate("SKIN_SRC_PREMIUM")
