# 첫 판 튜토리얼 + 상황별 한 번짜리 팁.
# 실제 게임 진행을 따라가며 와일디가 말풍선으로 해당 UI를 짚어 준다.
#  - "해 보기" 단계: 행동하면 저절로 다음으로(상점에서 사기, 보드에 올리기…)
#  - "설명" 단계: [다음] 버튼
# 화면을 막지 않는다(어두운 막은 그림일 뿐, 입력은 그대로 통과). 언제든 [건너뛰기].
# 설명이 떠 있는 동안 준비 시간 타이머는 멈춘다.
class_name Tutorial
extends Control

const CFG_PATH := "user://gapday.cfg"
const HOLD_TIMER := 12.0

var hud: Hud
var world: World

var active := false
var _set := "main"          # 지금 단계 묶음: main 첫 판(처음) / vet 첫 판(해 봄) / c0s1~c0s3 훈련장
var _steps: Array = []
var _i := 0
var _tip := ""              # 지금 떠 있는 상황별 팁 id ("" = 없음)
var _mark := 0              # 단계 시작 시점의 유닛 수 등
var _t := 0.0
var _bubble: PanelContainer
var _text: Label
var _who: Label
var _next: Button
var _skip: Button
var _hole := Rect2()        # 강조 영역(없으면 size 0)
var _dim := false
var _corner := false        # 말풍선을 왼쪽 아래 구석에 (강조 영역이 화면 가운데를 넓게 차지할 때)
var _shown_key := ""
var _tip_round := ""        # 마지막 팁을 띄운 라운드: 한 라운드에 팁은 하나만

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bubble()
	Game.screen_changed.connect(_on_screen)

# ───────────────────────── 저장 ─────────────────────────
static func _cfg() -> ConfigFile:
	var c := SaveFile.cfg()
	return c

static func seen(key: String) -> bool:
	return bool(_cfg().get_value("tutorial", key, false))

static func mark_seen(key: String) -> void:
	var c := _cfg()
	c.set_value("tutorial", key, true)
	SaveFile.save()

static func reset_all() -> void:
	var c := _cfg()
	if c.has_section("tutorial"):
		c.erase_section("tutorial")
	SaveFile.save()
	Settings.set_v("exp", "") # 첫 화면에서 "오토배틀러 해 봤어?"부터 다시

## 목업 촬영(SNAP_OUT) 중에는 기본으로 끔. --tutorial=1 이면 강제로 켬, 0 이면 끔.
func _enabled() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--tutorial=1":
			return true
		if a == "--tutorial=0":
			return false
	return OS.get_environment("SNAP_OUT") == ""

func _forced() -> bool:
	return "--tutorial=1" in OS.get_cmdline_user_args()

# ───────────────────────── 시작 ─────────────────────────
func _on_screen(s: String) -> void:
	if s != "game":
		if active and not _steps.is_empty() and _i >= _steps.size() - 1:
			_finish() # 마지막 안내(전투 구경)까지 왔으면 끝난 것으로
		_hide()
		active = false
		return
	if not _enabled():
		return
	# 새 판의 첫 라운드(1-1 셔플 게이트)에서만 본 튜토리얼 시작. 오토배틀러를 해 봤다면 다른 점만 짧게
	if Game.mode == "arena" and Game.stage == 1 and Game.round == 1 and (_forced() or not seen("main")):
		start("vet" if str(Settings.get_v("exp")) == "vet" else "main")
	# 훈련장(0장): 스테이지마다 그 스테이지에서 익힐 것만
	elif Game.mode == "story" and Story.is_training(str(Game.story.get("id", ""))) and (_forced() or not seen(Game.story.id)):
		start(Game.story.id)

func start(set_id := "main") -> void:
	_set = set_id
	_steps = _steps_for(set_id)
	active = true
	_i = 0
	_tip = ""
	_enter_step()

func _can_buy() -> bool:
	var me := Game.me()
	for id in me.shop:
		if id != null and Defs.unit(id).cost <= me.gold:
			return true
	return false

func _units() -> int:
	var me := Game.me()
	var n: int = me.board.size()
	for u in me.bench:
		if u != null:
			n += 1
	return n

func _steps_for(set_id: String) -> Array:
	match set_id:
		"vet": return _vet_steps()
		"c0s1", "c0s2", "c0s3": return _training_steps(set_id)
	return _main_steps()

func _board_count(f: Callable) -> int:
	return Game.me().board.filter(func(b): return f.call(b.unit)).size()

## 오토배틀러를 해 본 사람: 이 게임만의 다른 점(족보·문양·2장 합성·이자)만. 롤체 용어(리롤·연승·레벨링) 그대로
func _vet_steps() -> Array:
	return [
		{"key": "TUT_V_WELCOME", "phase": "draft", "target": Callable()},
		{"key": "TUT_DRAFT", "phase": "draft", "target": _draft_rect,
			"done": func(): return Game.draft.any(func(d): return d.taken_by == 0)},
		{"key": "TUT_HAND", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.hand_panel)},
		{"key": "TUT_V_TRAITS", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.traits_panel)},
		{"key": "TUT_V_MERGE", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_cards), "args": func(): return [Defs.MERGE_COPIES]},
		{"key": "TUT_V_ECON", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_right), "args": func(): return [Defs.REROLL_COST]},
		{"key": "TUT_V_LEVEL", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_left)},
		{"key": "TUT_V_DONE", "phase": "planning", "hold": true, "target": Callable(), "last": true},
	]

## 훈련장 0장: 스테이지 하나에 익힐 것 하나씩 (배치 → 족보·문양 → 상점·합성·레벨)
func _training_steps(id: String) -> Array:
	var fight := {"key": "TUT_FIGHT", "phase": "planning", "target": func(): return _rect_of(hud.tracker),
		"done": func(): return Game.phase == "combat", "done_any_phase": true}
	match id:
		"c0s1":
			return [
				{"key": "TUT0_PLACE", "phase": "planning", "hold": true, "target": _board_rect,
					"done": func(): return Game.me().board.size() >= mini(3, Game.me().level)},
				{"key": "TUT0_ROLES", "phase": "planning", "hold": true, "target": _board_rect},
				fight,
				{"key": "TUT_COMBAT", "phase": "combat", "light": true, "target": Callable(),
					"done": func(): return Game.phase != "combat", "done_any_phase": true, "last": true},
			]
		"c0s2":
			return [
				{"key": "TUT_HAND", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.hand_panel)},
				{"key": "TUT0_PAIR", "phase": "planning", "hold": true, "target": _board_rect,
					"done": func(): return _board_count(func(u): return u.def == "goblin") >= 2},
				{"key": "TUT0_SUIT", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.traits_panel),
					"done": func(): return _board_count(func(u): return Defs.unit(u.def).suit == "D") >= 2},
				fight,
			]
		"c0s3":
			return [
				{"key": "TUT0_RUN", "phase": "planning", "hold": true, "target": Callable()},
				{"key": "TUT_SHOP", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_cards),
					"done": func(): return _units() > _mark or not _can_buy()},
				{"key": "TUT_STARS", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_cards)},
				{"key": "TUT_GOLD", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_right)},
				{"key": "TUT_LEVEL", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_left)},
				fight,
				{"key": "TUT0_DONE", "phase": "planning", "hold": true, "target": Callable(), "last": true},
			]
	return []

# 단계 정의: phase = 보일 단계, target = 강조할 영역을 돌려주는 함수, done = 끝났는지(없으면 [다음] 버튼)
func _main_steps() -> Array:
	return [
		{"key": "TUT_WELCOME", "phase": "draft", "target": Callable()},
		{"key": "TUT_DRAFT", "phase": "draft", "target": _draft_rect,
			"done": func(): return Game.draft.any(func(d): return d.taken_by == 0)},
		{"key": "TUT_SHOP", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_cards),
			"done": func(): return _units() > _mark or not _can_buy()},
		{"key": "TUT_PLACE", "phase": "planning", "hold": true, "target": _board_rect,
			"done": func(): return Game.me().board.size() >= mini(2, Game.me().level) and Game.me().board.size() > 0},
		{"key": "TUT_HAND", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.hand_panel)},
		{"key": "TUT_TRAITS", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.traits_panel)},
		{"key": "TUT_FIGHT", "phase": "planning", "target": func(): return _rect_of(hud.tracker),
			"done": func(): return Game.phase == "combat", "done_any_phase": true},
		{"key": "TUT_COMBAT", "phase": "combat", "light": true, "target": Callable(),
			"done": func(): return Game.phase != "combat", "done_any_phase": true},
		{"key": "TUT_GOLD", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_right)},
		{"key": "TUT_LEVEL", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_left)},
		{"key": "TUT_STARS", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.shop_cards)},
		{"key": "TUT_PLAYERS", "phase": "planning", "hold": true, "target": func(): return _rect_of(hud.players_panel)},
		{"key": "TUT_DONE", "phase": "planning", "hold": true, "target": Callable(), "last": true},
	]

# 상황별 팁: 본 튜토리얼이 끝난 뒤(또는 건너뛴 뒤) 처음 마주칠 때 한 번씩
func _tips() -> Array:
	return [
		{"id": "augment", "key": "TIP_AUGMENT", "when": func(): return Game.phase == "augment"},
		{"id": "boss", "key": "TIP_BOSS", "when": func(): return Game.phase == "planning" and Game.info.kind == "boss"},
		{"id": "loot", "key": "TIP_LOOT", "when": func(): return Game.phase == "planning" and not Game.me().items.is_empty(),
			"target": func(): return _rect_of(hud.inventory)},
		{"id": "draft", "key": "TIP_DRAFT", "when": func(): return Game.phase == "draft" and Game.stage >= 2,
			"target": _draft_rect},
		# 상점: 이미 가진 슈틀링이 떴을 때 / 사면 시너지 단계가 오르는 카드가 떴을 때
		{"id": "owned", "key": "TIP_OWNED", "when": func(): return _shop_ok() and _shop_card_where(func(me, id): return hud._owned_star(me, id) > 0) >= 0,
			"target": func(): return _shop_card_rect(func(me, id): return hud._owned_star(me, id) > 0)},
		{"id": "synergy", "key": "TIP_SYNERGY", "when": func(): return _shop_ok() and _shop_card_where(_synergy_card) >= 0,
			"target": func(): return _shop_card_rect(_synergy_card)},
		{"id": "joker", "key": "TIP_JOKER", "when": func(): return Game.phase == "planning" and _has_unit(func(u): return u.def == Defs.WILD_ID),
			"target": _board_rect, "args": func(): return [Defs.JOKER_SUB_MAX_COST]},
		# 조커 대체를 처음 눌렀을 때: 빨간 취소 버튼을 짚어 줌(라운드당 팁 한 개 제한과 상관없이 바로)
		{"id": "joker_cancel", "key": "TIP_JOKER_CANCEL", "now": true, "when": func(): return Game.joker_pick != "" and hud.joker_bar.visible,
			"target": func(): return _rect_of(hud.joker_bar)},
		{"id": "merge_gold", "key": "TIP_MERGE_GOLD", "when": func(): return Game.phase == "planning" and _has_unit(func(u): return int(u.get("pend", 0)) > 0),
			"target": _board_rect, "args": func(): return [Defs.MERGE_GOLD]},
	]

func _shop_ok() -> bool:
	return Game.phase == "planning" and not Game.shop_closed() and hud.shop_cards != null and is_instance_valid(hud.shop_cards)

func _synergy_card(me: Dictionary, id: String) -> bool:
	return hud._owned_star(me, id) == 0 and not hud._synergy_hits(me, id, true).is_empty()

## 조건에 맞는 첫 상점 카드 번호 (없으면 -1)
func _shop_card_where(f: Callable) -> int:
	var me := Game.me()
	for i in me.shop.size():
		if me.shop[i] != null and f.call(me, me.shop[i]):
			return i
	return -1

func _shop_card_rect(f: Callable) -> Rect2:
	var i := _shop_card_where(f)
	if i < 0 or i >= hud.shop_cards.get_child_count():
		return Rect2()
	return _rect_of(hud.shop_cards.get_child(i))

func _has_unit(f: Callable) -> bool:
	var me := Game.me()
	for b in me.board:
		if f.call(b.unit):
			return true
	for u in me.bench:
		if u != null and f.call(u):
			return true
	return false

func _enter_step() -> void:
	_mark = _units()
	_t = 0.0
	_held = 0.0

## 안내를 읽는 동안 준비 시간을 붙잡아 둔다. 단, 한 안내당 최대 HOLD_MAX 초까지만
## (안내를 못 보고 지나치면 시간이 영영 멈춘 것처럼 보이던 문제). 붙잡는 동안 HUD 타이머에 ⏸ 표시.
const HOLD_MAX := 25.0
var _held := 0.0
func _hold_timer() -> void:
	if _held >= HOLD_MAX or not _bubble.visible:
		return
	_held += get_process_delta_time()
	if Game.timer <= HOLD_TIMER:
		Game.timer = HOLD_TIMER
		Game.timer_held = 0.25

func _advance() -> void:
	var st: Dictionary = _steps[_i]
	if st.get("last", false) or _i + 1 >= _steps.size():
		_finish()
		return
	_i += 1
	_enter_step()

func _finish() -> void:
	active = false
	mark_seen(_set)
	if _set in ["main", "vet"]:
		mark_seen("main")
	_hide()

## 첫 실행 질문에서 [안내 없이 시작]: 첫 판 튜토리얼·훈련장 안내·팁을 모두 본 것으로
static func skip_everything() -> void:
	var c := _cfg()
	for k in ["main", "c0s1", "c0s2", "c0s3"]:
		c.set_value("tutorial", k, true)
	for id in ["augment", "boss", "loot", "draft", "owned", "synergy", "joker", "joker_cancel", "merge_gold"]:
		c.set_value("tutorial", "tip_" + id, true)
	SaveFile.save()

func _skip_all() -> void:
	# 본 튜토리얼과 팁, 훈련장 안내 모두 그만
	mark_seen("main")
	for k in ["c0s1", "c0s2", "c0s3"]:
		mark_seen(k)
	for t in _tips():
		mark_seen("tip_" + t.id)
	active = false
	_tip = ""
	_hide()

# ───────────────────────── 매 프레임 ─────────────────────────
func _process(dt: float) -> void:
	_t += dt
	if Game.screen != "game" or not _enabled() or Game.talking:
		_hide()
		return
	if active:
		_run_main()
	else:
		_run_tips()
	queue_redraw()

func _run_main() -> void:
	var st: Dictionary = _steps[_i]
	var done: Callable = st.get("done", Callable())
	# 아직 그 단계(phase)가 아니면 기다림(기다리는 동안 기준 유닛 수를 계속 갱신: 셔플 게이트 유닛이 늦게 도착함).
	# 단, '전투 시작'처럼 다른 단계로 넘어가는 것 자체가 끝인 단계는 여기서 끝 처리.
	if Game.phase != st.phase:
		if st.get("done_any_phase", false) and done.call():
			_advance()
			return
		_mark = _units()
		_hide()
		return
	if done.is_valid() and done.call():
		_advance()
		return
	if st.get("hold", false):
		_hold_timer()
	var tgt: Callable = st.target
	if st.key == "TUT_DRAFT" and Game.draft_sel >= 0 and hud.unit_info.visible:
		# 유닛을 눌러 정보 창이 뜬 뒤: 창(과 [데려오기])을 비추고, 말풍선은 왼쪽 아래로 비켜 선다
		_corner = true
		_show("TUT_DRAFT_TAKE", _rect_of(hud.unit_info), false, true, false)
		return
	_corner = false
	var ag: Callable = st.get("args", Callable())
	_show(st.key, tgt.call() if tgt.is_valid() else Rect2(), not done.is_valid(), not st.get("light", false), st.get("last", false), ag.call() if ag.is_valid() else [])

func _run_tips() -> void:
	if not _enabled():
		return
	if _tip != "":
		var cur: Dictionary = {}
		for t in _tips():
			if t.id == _tip:
				cur = t
		if cur.is_empty() or not cur.when.call():
			_tip = ""
			_hide()
			return
		if Game.phase == "planning":
			_hold_timer()
		var tg: Callable = cur.get("target", Callable())
		var ag: Callable = cur.get("args", Callable())
		_show(cur.key, tg.call() if tg.is_valid() else Rect2(), true, tg.is_valid(), false, ag.call() if ag.is_valid() else [])
		return
	for t in _tips(): # 바로 알려 줘야 하는 팁(행동 중 안내)은 다른 제한 없이
		if t.get("now", false) and not seen("tip_" + t.id) and t.when.call():
			_tip = t.id
			_held = 0.0
			mark_seen("tip_" + t.id)
			return
	if not seen("main"):
		return   # 본 튜토리얼을 아직 안 봤으면(이어하기 등) 팁은 보류
	var rk := "%s:%d-%d" % [Game.mode, Game.stage, Game.round]
	if rk == _tip_round:
		return   # 이번 라운드에 이미 팁을 하나 보여 줌 → 다음 라운드에
	for t in _tips():
		if not seen("tip_" + t.id) and t.when.call():
			_tip = t.id
			_tip_round = rk
			_held = 0.0
			mark_seen("tip_" + t.id)
			return

# ───────────────────────── 말풍선 ─────────────────────────
func _build_bubble() -> void:
	_bubble = Style.panel(Style.PAPER, 20)
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	_bubble.custom_minimum_size.x = 440
	_bubble.visible = false
	add_child(_bubble)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_bubble.add_child(h)
	var av := Style.icon_chip("face_bot", "", Color("#ffd6e8"), 36, Style.INK)
	av.custom_minimum_size = Vector2(62, 62)
	av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(av)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	h.add_child(v)
	_who = Style.label("", 16, Style.PINK)
	v.add_child(_who)
	_text = Style.label("", 19, Style.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 340
	v.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	_skip = Button.new()
	_skip.flat = true
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 15)
	_skip.add_theme_color_override("font_color", Style.INK_SOFT)
	_skip.add_theme_color_override("font_hover_color", Style.INK)
	_skip.pressed.connect(_skip_all)
	row.add_child(_skip)
	_next = Style.button("", Style.PINK, 17, _on_next)
	_next.custom_minimum_size = Vector2(110, 44)
	row.add_child(_next)
	v.add_child(row)

func _on_next() -> void:
	if active:
		_advance()
	else:
		_tip = ""
		_held = 0.0
		_hide()

func _show(key: String, hole: Rect2, with_next: bool, dim: bool, last: bool, args: Array = []) -> void:
	_hole = hole
	_dim = dim
	if _shown_key != key:
		_shown_key = key
		_text.text = tr(key) % args if not args.is_empty() else tr(key)
		_who.text = tr("TUT_SPEAKER")
		_next.text = tr("BTN_TUT_START") if last else tr("BTN_NEXT")
		_skip.text = tr("BTN_SKIP_TUTORIAL")
		_bubble.reset_size()
	_next.visible = with_next
	_skip.visible = active or _tip != ""
	_bubble.visible = true
	_place_bubble()

func _hide() -> void:
	_bubble.visible = false
	_hole = Rect2()
	_dim = false
	_shown_key = ""

## 강조 영역을 가리지 않게: 아래 공간이 넓으면 아래, 아니면 위. 영역이 없으면 화면 위쪽 가운데.
func _place_bubble() -> void:
	_bubble.reset_size()
	var bs := _bubble.size
	var vs := size
	var p := Vector2((vs.x - bs.x) / 2, vs.y * 0.16)
	if _corner:
		p = Vector2(16, vs.y - bs.y - 16)
	elif not _dim and _hole.size.x == 0:
		# 막 없이 띄우는 말(전투 중 등): 화면 가운데 위 배너를 가리지 않게 왼쪽 아래, 상점 위
		p = Vector2(16, vs.y - hud.shop_h - bs.y - 40)
	elif _hole.size.x > 0:
		var cx := clampf(_hole.get_center().x - bs.x / 2, 16, vs.x - bs.x - 16)
		if _hole.position.y > bs.y + 40:
			p = Vector2(cx, _hole.position.y - bs.y - 22)
		elif vs.y - _hole.end.y > bs.y + 40:
			p = Vector2(cx, _hole.end.y + 22)
		else:
			# 위아래 모두 좁으면 옆으로
			var right_x := _hole.end.x + 22
			p = Vector2(right_x if right_x + bs.x < vs.x else maxf(16, _hole.position.x - bs.x - 22), clampf(_hole.get_center().y - bs.y / 2, 16, vs.y - bs.y - 16))
	_bubble.position = p.round()

func _draw() -> void:
	if not _bubble.visible:
		return
	var dim_col := Color(Style.INK, 0.42)
	var vs := size
	if _dim:
		if _hole.size.x > 0:
			var r := _hole.grow(8)
			draw_rect(Rect2(0, 0, vs.x, r.position.y), dim_col)
			draw_rect(Rect2(0, r.end.y, vs.x, vs.y - r.end.y), dim_col)
			draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), dim_col)
			draw_rect(Rect2(r.end.x, r.position.y, vs.x - r.end.x, r.size.y), dim_col)
		else:
			draw_rect(Rect2(Vector2.ZERO, vs), Color(Style.INK, 0.28))
	if _hole.size.x > 0:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = Color(Style.GOLD, 0.75 + 0.25 * pulse)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(18)
		draw_style_box(sb, _hole.grow(8 + pulse * 3))

# ───────────────────────── 영역 ─────────────────────────
func _rect_of(c: Control) -> Rect2:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return Rect2()
	var r := c.get_global_rect()
	r.position -= get_global_rect().position
	return r

## 내 진영(보드 아래 4줄 + 대기석)을 화면에 투영한 사각형
## 셔플 게이트: 아직 남은 3D 유닛들을 감싸는 영역
func _draft_rect() -> Rect2:
	if world == null or world.cam == null:
		return Rect2()
	var r := Rect2()
	var first := true
	for v in world.draft_views:
		if not v.visible:
			continue
		for off in [Vector3.ZERO, Vector3(0, v.top_y(), 0)]:
			var q: Vector2 = world.cam.unproject_position(v.global_position + off)
			if first:
				r = Rect2(q, Vector2.ZERO)
				first = false
			else:
				r = r.expand(q)
	return Rect2() if first else r.grow(24)

func _board_rect() -> Rect2:
	if world == null or world.cam == null:
		return Rect2()
	var pts: Array[Vector2] = []
	for r in [4, 7]:
		for c in [0, 6]:
			var w := Hex.cell_to_world(Vector2i(c, r))
			pts.append(world.cam.unproject_position(Vector3(w.x, 0.1, w.y)))
	for i in [0, Defs.BENCH_SIZE - 1]:
		var b := Hex.bench_to_world(i)
		pts.append(world.cam.unproject_position(Vector3(b.x, 0.3, b.y)))
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r.grow(30)
