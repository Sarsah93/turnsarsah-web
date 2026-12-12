# 도감 · 기록: 타이틀의 [도감] 으로 여는 전체 화면 창.
# 탭: 유닛(만난 유닛만 공개 + 소개 글) / 이야기(진영·유닛별 설정, 단계별 해금) / 특성·족보 / 아이템·증강 / 보스 / 기록·업적
class_name Codex
extends Control

const TABS := [["unit", "CODEX_TAB_UNITS"], ["tale", "CODEX_TAB_TALES"], ["trait", "CODEX_TAB_TRAITS"], ["item", "CODEX_TAB_ITEMS"],
	["boss", "CODEX_TAB_BOSSES"], ["stats", "CODEX_TAB_STATS"]]
const LOCKED := Color(0.23, 0.18, 0.32)

var _tab := "unit"
var _sel := ""
var _land := "world" # 이야기 탭에서 고른 페이지: world(세계의 기초) / 땅 / joker
var _focus := "" # 카드 한 벌에서 누른 유닛: 땅 페이지를 열면 그 유닛 카드로 스크롤

func _ready() -> void:
	visible = false # 크기 맞추기(RESIZED)보다 먼저 숨겨야 빈 선택으로 그리지 않음
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	DragScroll.drag_started.connect(_gloss_close)

func is_open() -> bool:
	return visible

func open(tab := "unit") -> void:
	_tab = tab
	if _sel == "":
		_sel = _first_seen()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	Audio.sfx("ui_open")
	_build()

func close() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Audio.sfx("ui_close")
	Hud.clear(self)

func _unhandled_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close()
	if what == NOTIFICATION_RESIZED and visible:
		_build()

func _c() -> bool:
	return size.y < 700

func _first_seen() -> String:
	for d in Defs.all_units:
		if Records.seen("unit", d.id):
			return d.id
	return Defs.all_units[0].id

# ───────────────────────── 틀 ─────────────────────────
func _build() -> void:
	Hud.clear(self)
	var c := _c()
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.1, 0.24, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var pan := Style.panel(Style.PAPER, 24)
	var m := 10.0 if c else 24.0
	pan.position = Vector2(m, m)
	pan.size = size - Vector2(m, m) * 2
	add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if c else 10)
	pan.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(Style.label(tr("BTN_CODEX"), 24 if c else 30, Style.INK))
	var sp := Control.new()
	sp.custom_minimum_size.x = 8
	top.add_child(sp)
	for t in TABS:
		var on: bool = t[0] == _tab
		var b := Style.button(tr(t[1]), Style.GOLD if on else Color("#f1eaf6"), 15 if c else 19, _set_tab.bind(t[0]))
		b.custom_minimum_size.y = 34 if c else 44
		top.add_child(b)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(Style.button("✕", Style.PAPER, 18, close))
	v.add_child(top)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10 if c else 16)
	v.add_child(body)
	match _tab:
		"unit": _units(body)
		"tale": _tales(body)
		"trait": _traits(body)
		"item": _items(body)
		"boss": _bosses(body)
		"stats": _stats(body)

func _set_tab(t: String) -> void:
	_tab = t
	_build()

func _scroll(parent: Control, w := -1.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if w > 0:
		sc.custom_minimum_size.x = w
	else:
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6 if _c() else 8)
	sc.add_child(v)
	parent.add_child(sc)
	return v

func _wrap(text: String, px: int, col := Style.INK, w := 0.0) -> Label:
	var l := Style.label(text, px, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if w > 0:
		l.custom_minimum_size.x = w
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _card(bg := Color("#f8f2fb"), border := Color(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Style.box(bg, border, 14, 2 if border.a > 0 else 0, 0)
	# 둥근 모서리(젤리 테마에선 반지름 20)에 첫 글자·끝 글자가 걸치지 않게 넉넉히
	sb.content_margin_left = 14 if _c() else 16
	sb.content_margin_right = sb.content_margin_left
	sb.content_margin_top = 10 if _c() else 12
	sb.content_margin_bottom = sb.content_margin_top
	p.add_theme_stylebox_override("panel", sb)
	return p

func _count_chip(n: int, total: int) -> PanelContainer:
	return Style.chip("%d / %d" % [n, total], Style.GREEN if n >= total else Style.INK_SOFT, 14)

# ───────────────────────── 유닛 ─────────────────────────
func _units(body: HBoxContainer) -> void:
	var c := _c()
	var left := _scroll(body)
	var head := HBoxContainer.new()
	head.add_child(_wrap(tr("CODEX_UNITS_HINT"), 14 if c else 16, Style.INK_SOFT))
	head.add_child(_count_chip(Records.seen_count("unit"), Defs.all_units.size()))
	left.add_child(head)
	var lands: Array = Defs.lands().duplicate()
	if Defs.season2:
		lands.append("legend")
	lands.append("joker")
	for land in lands:
		var defs: Array = Defs.all_units.filter(func(d): return d.sector == land)
		defs.sort_custom(func(a, b): return a.cost < b.cost or (a.cost == b.cost and a.rank < b.rank))
		var n_seen := defs.filter(func(d): return Records.seen("unit", d.id)).size()
		var lh := HBoxContainer.new()
		var col: Color = Color.html(Defs.trait_def(land).color) if land != "joker" else Color("#a35cff")
		lh.add_child(Style.icon_chip("land_" + land, tr("SECTOR_" + land), col, 14 if c else 16))
		lh.add_child(Style.label("%d/%d" % [n_seen, defs.size()], 13 if c else 15, Style.INK_SOFT))
		left.add_child(lh)
		var grid := GridContainer.new()
		grid.columns = 8
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		for d in defs:
			grid.add_child(_unit_cell(d, 50 if c else 64))
		left.add_child(grid)
	var right := _scroll(body, 290 if c else 380)
	_unit_detail(right, _sel)

func _unit_cell(d: Dictionary, px: int) -> Button:
	var seen := Records.seen("unit", d.id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(px + 6, px + 6)
	var bg: Color = Color.html(Defs.SECTOR_INFO.get(d.sector, {"sky": "#efe6ff"}).sky) if seen else Color("#e4dcea")
	var bc: Color = Color.html(Defs.COST_COLOR[d.cost]) if seen else Color("#c9bfd4")
	var sel: bool = d.id == _sel
	b.add_theme_stylebox_override("normal", Style.box(bg, Style.INK if sel else bc, 12, 4 if sel else 3, 0))
	b.add_theme_stylebox_override("hover", Style.box(bg.lightened(0.15), Style.INK if sel else bc, 12, 4 if sel else 3, 0))
	b.add_theme_stylebox_override("pressed", Style.box(bg.darkened(0.05), Style.INK, 12, 4, 0))
	var t := Hud.thumb(d.id, px)
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.offset_left = 3
	t.offset_top = 3
	t.offset_right = -3
	t.offset_bottom = -3
	if not seen:
		t.modulate = LOCKED
		var q := Style.label("?", int(px * 0.5), Color.WHITE, 6)
		q.add_theme_color_override("font_outline_color", LOCKED)
		q.set_anchors_preset(Control.PRESET_FULL_RECT)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(t)
		b.add_child(q)
	else:
		b.add_child(t)
	b.pressed.connect(func():
		_sel = d.id
		Audio.sfx("card_flick")
		if seen:
			Audio.babble(d.id, "happy")
		_build())
	return b

func _unit_detail(v: VBoxContainer, id: String) -> void:
	var c := _c()
	var d: Dictionary = Defs.unit(id)
	var seen := Records.seen("unit", id)
	var w := 252.0 if c else 328.0 # 카드 안쪽 여백이 늘어난 만큼 줄여 전체 폭은 그대로
	var head := HBoxContainer.new()
	var portrait := PanelContainer.new()
	portrait.add_theme_stylebox_override("panel", Style.box(Color.html(Defs.SECTOR_INFO.get(d.sector, {"sky": "#efe6ff"}).sky) if seen else Color("#e4dcea"), Color.html(Defs.COST_COLOR[d.cost]) if seen else Color("#c9bfd4"), 16, 3, 0))
	var th := Hud.thumb(id, 72 if c else 104)
	if not seen:
		th.modulate = LOCKED
	portrait.add_child(th)
	head.add_child(portrait)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(Style.label(Defs.unit_name(id) if seen else "???", 22 if c else 28, Style.INK))
	if seen:
		var tags := HFlowContainer.new()
		tags.add_theme_constant_override("h_separation", 4)
		tags.add_child(Hud.mini_card(d.rank, d.suit, true, d.suit == "W"))
		if d.suit != "W":
			tags.add_child(Style.chip(tr("TRAIT_" + d.suit), Color.html(Defs.trait_def(d.suit).color), 13))
			tags.add_child(Style.chip(tr("TRAIT_" + d.sector), Color.html(Defs.trait_def(d.sector).color), 13))
		else:
			tags.add_child(Style.chip(tr("LBL_WILD"), Color("#a35cff"), 13))
		hv.add_child(tags)
		var meta := HBoxContainer.new()
		meta.add_child(Style.icon_chip("coin", str(d.cost), Color.html(Defs.COST_COLOR[d.cost]), 13))
		meta.add_child(Style.chip(tr("ROLE_" + d.role), Style.INK_SOFT, 13))
		hv.add_child(meta)
	else:
		hv.add_child(Style.icon_chip("land_" + d.sector, tr("SECTOR_" + d.sector), Style.INK_SOFT, 13))
	head.add_child(hv)
	v.add_child(head)
	if not seen:
		var p := _card()
		p.add_child(_wrap(tr("CODEX_LOCKED_HINT"), 15 if c else 17, Style.INK_SOFT, w))
		v.add_child(p)
		return
	# 소개 글
	var lore := _card(Color("#fff6e0"), Color("#ffd98a"))
	lore.add_child(_wrap("“" + tr("LORE_" + id) + "”", 15 if c else 18, Style.INK, w))
	v.add_child(lore)
	# 스킬
	var ab := _card(Color("#f3ecff"), Color("#c4a8ff"))
	var av := VBoxContainer.new()
	av.add_child(Style.label(tr("UNIT_" + id + "_SKILL"), 16 if c else 19, Color("#7a4fd0")))
	av.add_child(_wrap(tr("UNIT_" + id + "_SKILL_DESC"), 13 if c else 15, Style.INK, w))
	ab.add_child(av)
	v.add_child(ab)
	# 능력치 한 줄 + 사용 횟수
	var st := HFlowContainer.new()
	st.add_theme_constant_override("h_separation", 4)
	st.add_theme_constant_override("v_separation", 4)
	for s in [["LBL_HP", str(roundi(d.hp))], ["LBL_AD", str(roundi(d.ad))], ["LBL_AS", "%.2f" % d["as"]], ["LBL_RANGE", str(d.range)]]:
		st.add_child(Style.chip(tr(s[0]) + " " + s[1], Color("#efe6f5"), 13, Style.INK))
	v.add_child(st)
	var used: int = int((Records.stat("unit_use", {}) as Dictionary).get(id, 0))
	v.add_child(Style.label(tr("CODEX_USED_N") % used, 14 if c else 16, Style.INK_SOFT))

# ───────────────────────── 이야기 ─────────────────────────
# 진영(땅) 소개 + 그 땅 슈틀링들의 이야기. 해금 단계:
#   만남 → 소개·생태 / 그 유닛으로 ★3 → 비밀 페이지 / 그 땅의 스토리 챕터 클리어 → 땅의 비밀
const TALE_SECS := ["GEO", "FOLK", "WAYS", "PLACES"]
const WORLD_SECS := ["SKY", "CAL", "SUIT", "PIP", "SUITLING", "RES", "STAR", "TABLE", "PLAYER", "JOKER", "HISTORY", "BLANK", "NOW", "WORDS"]
const WORLD_COL := Color("#4f86d9")

static func tale_chapter(land: String) -> int:
	for i in Story.CHAPTERS.size():
		if Story.CHAPTERS[i].get("sector", "") == land:
			return i + 1
	return 0

static func tale_unit_open(id: String) -> int:
	if not Records.seen("unit", id):
		return 0
	return 2 if Records.seen("star3", id) else 1

func _land_defs(land: String) -> Array:
	var defs: Array = Defs.all_units.filter(func(d): return d.sector == land)
	defs.sort_custom(func(a, b): return a.cost < b.cost or (a.cost == b.cost and a.rank < b.rank))
	return defs

func _tales(body: HBoxContainer) -> void:
	var c := _c()
	var lands: Array = ["world", "deck"]
	lands.append_array(Defs.lands())
	if Defs.season2:
		lands.append("legend")
	lands.append("joker")
	# 왼쪽: 세계의 기초 + 땅 목록 (만난 수 / 비밀 페이지 수)
	var left := _scroll(body, 170 if c else 230)
	for land in lands:
		var on: bool = land == _land
		var col: Color = WORLD_COL if land == "world" else (DECK_FELT if land == "deck" else Color.html(str(Defs.trait_def(land).get("color", "#a35cff"))))
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if land == "world":
			b.text = "%s\n%s" % [tr("TALE_world_NAME"), tr("TALE_SEC_W_WORDS")]
		elif land == "deck":
			var slots := _deck_slots()
			var shown := slots.filter(func(x): return not x.hidden)
			var n_seen := shown.filter(func(x): return Records.seen("unit", x.id)).size()
			b.text = "%s\n%d/%d" % [tr("TALE_DECK_NAME"), n_seen, shown.size()]
		else:
			var defs := _land_defs(land)
			var n_seen := defs.filter(func(d): return Records.seen("unit", d.id)).size()
			var n_star := defs.filter(func(d): return tale_unit_open(d.id) == 2).size()
			b.text = "%s\n%d/%d  ★%d" % [tr("SECTOR_" + land), n_seen, defs.size(), n_star]
			b.icon = GameIcon.tex("land_" + land, 34 if c else 42)
			b.add_theme_constant_override("h_separation", 8)
		b.add_theme_font_size_override("font_size", 16 if c else 19)
		b.add_theme_color_override("font_color", Style.INK)
		b.add_theme_color_override("font_hover_color", Style.INK)
		b.add_theme_color_override("font_pressed_color", Style.INK)
		var bg := col.lerp(Color.WHITE, 0.55 if on else 0.85)
		b.add_theme_stylebox_override("normal", Style.box(bg, Style.INK if on else col, 14, 3 if on else 2, 0))
		b.add_theme_stylebox_override("hover", Style.box(bg.lightened(0.2), Style.INK if on else col, 14, 3 if on else 2, 0))
		b.add_theme_stylebox_override("pressed", Style.box(bg.darkened(0.05), Style.INK, 14, 3, 0))
		b.pressed.connect(func():
			_land = land
			Audio.sfx("card_flick")
			_build())
		left.add_child(b)
	# 오른쪽: 땅 소개 + 유닛 이야기 (이야기 도감 아티팩트 모양: 색 띠 머리 + 짧은 글 + 접어 둔 자세한 글)
	var right := _scroll(body)
	if _land == "world":
		_tale_world(right, c)
		return
	if _land == "deck":
		_tale_deck(right, c)
		return
	_tale_land(right, c)

## 넓은 화면은 2단(한 줄이 너무 길어지지 않게), 좁은 화면은 1단
func _tale_cols() -> int:
	return 2 if size.x >= 1100 and not _c() else 1

## 세로 칸 n개 (카드를 번갈아 넣어 벽돌처럼 쌓는다. 한 카드를 펼쳐도 옆 칸은 그대로)
func _columns(parent: Control, n: int) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10 if _c() else 14)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cols := []
	for i in n:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 8 if _c() else 12)
		h.add_child(v)
		cols.append(v)
	parent.add_child(h)
	return cols

## 읽기 좋은 본문: 줄 간격을 조금 띄운다. 낱말 모음에 있는 말(맥동·핍·셉타…)은 밑줄을 쳐서 누르면 뜻 풍선이 뜬다
func _para(text: String, px: int, col := Style.INK, links := true) -> Control:
	var bb := _gloss_bb(text) if links else ""
	if bb == "":
		bb = _bb_esc(text)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_theme_font_size_override("normal_font_size", px)
	rt.add_theme_color_override("default_color", col)
	# 줄 간격: 글꼴마다 기본 줄 높이가 달라서(한글 Jua가 가장 빽빽) 언어별로 조금씩 더 띄운다
	var lang := TranslationServer.get_locale()
	var extra := 8 if lang.begins_with("ko") else (4 if lang.begins_with("en") else 1)
	rt.add_theme_constant_override("line_separation", (3 if _c() else 5) + extra)
	rt.mouse_filter = Control.MOUSE_FILTER_PASS
	rt.text = bb
	rt.meta_clicked.connect(func(meta): _gloss_pop(int(str(meta))))
	return rt

# ── 낱말 풍선 ──
const GLOSS_COL := Color("#3f6fc0")
const GLOSS_SKIP := ["결"] # 한 글자라 다른 낱말(결정·결국) 속에서도 잡히는 것
var _gloss_lang := ""
var _gloss: Array = []     # [[낱말, 뜻], ...]
var _gloss_re: RegEx
var _pop: Control

## 지금 언어의 낱말 모음 (세계의 기초 > 낱말 모음 글을 '낱말: 뜻' 줄로 나눈 것)
func _gloss_load() -> void:
	var lang := TranslationServer.get_locale()
	if lang == _gloss_lang:
		return
	_gloss_lang = lang
	_gloss = []
	_gloss_re = null
	for ln in tr("TALE_world_WORDS").split("\n"):
		var cut := _gloss_cut(ln)
		if cut > 0:
			_gloss.append([ln.substr(0, cut).strip_edges(), ln.substr(cut + 1).strip_edges()])
	var alts: Array = []
	for g in _gloss:
		var t: String = g[0]
		if t in GLOSS_SKIP or t.length() < 1:
			continue
		alts.append(t)
	alts.sort_custom(func(a, b): return a.length() > b.length()) # 긴 말 먼저: 핍석이 핍보다 먼저 잡히게
	if alts.is_empty():
		return
	var esc := alts.map(func(t): return _re_escape(t))
	var latin := lang.begins_with("en")
	var pat := ("(?i)\\b(?:%s)(?=(?:s|es)?\\b)" if latin else "(?:%s)") % "|".join(esc)
	_gloss_re = RegEx.create_from_string(pat)

static func _gloss_cut(ln: String) -> int:
	var cut := ln.find(":")
	var cut2 := ln.find("：")
	if cut < 0 or (cut2 >= 0 and cut2 < cut):
		cut = cut2
	return cut

static func _re_escape(t: String) -> String:
	var out := ""
	for ch in t:
		out += ("\\" + ch) if ch in ".^$*+?()[]{}|\\-" else ch
	return out

## 본문 → BBCode. 한 덩어리 안에서 같은 낱말은 처음 한 번만 밑줄. 낱말이 하나도 없으면 ""
func _gloss_bb(text: String) -> String:
	_gloss_load()
	if _gloss_re == null:
		return ""
	var out := ""
	var pos := 0
	var used := {}
	var any := false
	for m in _gloss_re.search_all(text):
		var word := m.get_string()
		var idx := _gloss_index(word)
		if idx < 0 or used.has(idx):
			continue
		used[idx] = true
		out += _bb_esc(text.substr(pos, m.get_start() - pos))
		out += "[url=%d][color=#%s]%s[/color][/url]" % [idx, GLOSS_COL.to_html(false), _bb_esc(word)]
		pos = m.get_end()
		any = true
	if not any:
		return ""
	return out + _bb_esc(text.substr(pos))

func _gloss_index(word: String) -> int:
	for i in _gloss.size():
		if (_gloss[i][0] as String).to_lower() == word.to_lower():
			return i
	return -1

static func _bb_esc(t: String) -> String:
	return t.replace("[", "[lb]")

## 누른 자리 가까이에 뜻 풍선. 바깥을 누르거나 끌어 넘기면 닫힌다
func _gloss_pop(idx: int) -> void:
	if DragScroll.was_drag() or idx < 0 or idx >= _gloss.size():
		return
	_gloss_close()
	Audio.sfx("card_flick")
	var c := _c()
	var veil := Control.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_gloss_close())
	add_child(veil)
	var p := PanelContainer.new()
	var sb := Style.box(Color.WHITE, GLOSS_COL, 14, 3, 6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(Style.label(str(_gloss[idx][0]), 17 if c else 21, GLOSS_COL.darkened(0.25)))
	var w := 300.0 if c else 380.0
	var d := _wrap(str(_gloss[idx][1]), 15 if c else 18, Style.INK, w)
	d.add_theme_constant_override("line_spacing", 3)
	v.add_child(d)
	p.add_child(v)
	veil.add_child(p)
	p.reset_size()
	var mp := get_local_mouse_position()
	var ps := p.get_combined_minimum_size()
	var x := clampf(mp.x - ps.x * 0.3, 8.0, size.x - ps.x - 8.0)
	var y := mp.y + 18.0
	if y + ps.y > size.y - 8.0:
		y = mp.y - ps.y - 14.0
	p.position = Vector2(x, maxf(8.0, y))
	p.pivot_offset = Vector2(ps.x * 0.3, 0)
	p.scale = Vector2(0.9, 0.9)
	p.modulate.a = 0.0
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.1)
	_pop = veil

func _gloss_close() -> void:
	if is_instance_valid(_pop):
		_pop.queue_free()
	_pop = null

func _tcard(bg: Color, border: Color, bw := 2) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Style.box(bg, border, 16, bw, 0)
	sb.content_margin_left = 14 if _c() else 18
	sb.content_margin_right = sb.content_margin_left
	sb.content_margin_top = 10 if _c() else 14
	sb.content_margin_bottom = 10 if _c() else 14
	p.add_theme_stylebox_override("panel", sb)
	return p

## 더 읽기: 처음엔 접어 두고, 누르면 그 자리에서 펼친다(다시 그리지 않아 스크롤이 튀지 않음)
func _fold(v: VBoxContainer, details: Control, col: Color) -> void:
	details.visible = false
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "▾ " + tr("TALE_MORE")
	b.add_theme_font_size_override("font_size", 15 if _c() else 17)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, col)
	b.pressed.connect(func():
		details.visible = not details.visible
		b.text = ("▴ " + tr("TALE_LESS")) if details.visible else ("▾ " + tr("TALE_MORE"))
		Audio.sfx("card_flick"))
	v.add_child(b)
	v.add_child(details)

## 첫 문장 / 나머지로 나눈다 (땅 페이지 칸은 첫 문장만 보이고 나머지는 접어 둔다)
static var _sent_end: RegEx
func _lead_split(text: String) -> Array:
	if _sent_end == null:
		_sent_end = RegEx.create_from_string("[.!?][\"'”’」』)]*(?=\\s|$)|[。！？][」』）”]*")
	var first := text.split("\n")[0]
	var m := _sent_end.search(first)
	if m == null:
		return [first, text.substr(first.length()).strip_edges()]
	var cut := m.get_end()
	return [text.substr(0, cut).strip_edges(), text.substr(cut).strip_edges()]

const LAND_LEAD := {"meadow": "goblin_lord", "desert": "sphinx", "forest": "orc_lord", "cave": "hydra", "swamp": "lizard_king",
	"lava": "forge_master", "legend": "irry", "joker": "wild_bot"}

func _tale_land(right: VBoxContainer, c: bool) -> void:
	var col: Color = Color.html(str(Defs.trait_def(_land).get("color", "#a35cff")))
	var ink: Color = Style.INK if col.get_luminance() > 0.62 else Color.WHITE
	right.add_child(_wrap(tr("TALE_HINT"), 14 if c else 16, Style.INK_SOFT))
	# 땅 카드: 색 띠(군주 얼굴 + 이름 + 한 줄) / 땅 소개 / 사는 이들·풍습·명소·비밀
	var card := PanelContainer.new()
	var csb := Style.box(Color.WHITE, col, 18, 3, 0)
	for m in ["content_margin_left", "content_margin_right", "content_margin_top", "content_margin_bottom"]:
		csb.set(m, 0)
	card.add_theme_stylebox_override("panel", csb)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	card.add_child(cv)
	var band := PanelContainer.new()
	var bsb := Style.box(col, col, 16, 0, 0)
	bsb.corner_radius_bottom_left = 0
	bsb.corner_radius_bottom_right = 0
	bsb.content_margin_left = 16 if c else 20
	bsb.content_margin_top = 8 if c else 12
	bsb.content_margin_bottom = 8 if c else 12
	band.add_theme_stylebox_override("panel", bsb)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	var lead: String = LAND_LEAD.get(_land, "")
	if lead != "" and Defs.unit(lead).size() > 0:
		var face := PanelContainer.new()
		face.add_theme_stylebox_override("panel", Style.box(Color("#fff6ee"), Color.WHITE, 99, 3, 0))
		var th := Hud.thumb(lead, 46 if c else 62)
		if not Records.seen("unit", lead):
			th.modulate = LOCKED
		face.add_child(th)
		bh.add_child(face)
	var nv := VBoxContainer.new()
	nv.alignment = BoxContainer.ALIGNMENT_CENTER
	nv.add_theme_constant_override("separation", 0)
	nv.add_child(GameIcon.row("land_" + _land, tr("SECTOR_" + _land), 24 if c else 30, ink, 8))
	nv.add_child(Style.label(tr("TALE_%s_TAG" % _land), 15 if c else 18, Color(ink, 0.85)))
	bh.add_child(nv)
	band.add_child(bh)
	cv.add_child(band)
	var mg := MarginContainer.new()
	for side in ["left", "right"]:
		mg.add_theme_constant_override("margin_" + side, 16 if c else 20)
	mg.add_theme_constant_override("margin_top", 10 if c else 14)
	mg.add_theme_constant_override("margin_bottom", 14 if c else 18)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10 if c else 14)
	mg.add_child(body)
	cv.add_child(mg)
	var geo := "TALE_%s_GEO" % _land
	if tr(geo) != geo:
		body.add_child(_para(tr(geo), 17 if c else 20))
	var secs: Array = []
	for sec in ["FOLK", "WAYS", "PLACES"]:
		var key := "TALE_%s_%s" % [_land, sec]
		if tr(key) != key:
			secs.append([tr("TALE_SEC_" + sec), tr(key), false])
	var ch := tale_chapter(_land)
	if ch > 0:
		var open := Story.cleared("c%ds4" % ch)
		secs.append([tr("TALE_SEC_SECRET"), tr("TALE_%s_SECRET" % _land) if open else tr("TALE_LOCK_SECRET") % ch, not open])
	var cols := _columns(body, _tale_cols())
	for i in secs.size():
		var s: Array = secs[i]
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 2)
		var lab := Style.label(s[0], 16 if c else 18, col.darkened(0.45))
		sv.add_child(lab)
		var tint: Color = Style.INK_SOFT if s[2] else Style.INK
		var parts := _lead_split(s[1])
		sv.add_child(_para(parts[0], 16 if c else 18, tint, not s[2]))
		if parts[1] != "":
			var more := VBoxContainer.new()
			more.add_theme_constant_override("separation", 4 if c else 6)
			for para in parts[1].split("\n"):
				more.add_child(_para(para, 16 if c else 18, tint, not s[2]))
			_fold(sv, more, col.darkened(0.45))
		cols[i % cols.size()].add_child(sv)
	right.add_child(card)
	# 유닛 카드: 벽돌 2단
	var ucols := _columns(right, _tale_cols())
	var defs := _land_defs(_land)
	for i in defs.size():
		var uc := _tale_unit(defs[i], c)
		ucols[i % ucols.size()].add_child(uc)
		if defs[i].id == _focus:
			_scroll_to.call_deferred(right.get_parent(), uc)
	_focus = ""

## 카드 한 벌: 52장(무늬 4줄 × A~K) + 틈새날의 조커 두 장. 아직 공개 안 한 시즌(용암 지대·전설·이레)은 흐린 빈칸
const DECK_FELT := Color("#1f4a36")
const DECK_RANKS := [14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]
const DECK_SEASON := {"S": "TALE_SEASON_S", "H": "TALE_SEASON_H", "D": "TALE_SEASON_D", "C": "TALE_SEASON_C"}

static func deck_hidden(sector: String, id: String) -> bool:
	if sector == "lava":
		return not Defs.SEASON3_OPEN or not Defs.unit_map.has(id)
	if sector == "legend" or id == Defs.IRRY_ID:
		return not Defs.SEASON2_OPEN or not Defs.unit_map.has(id)
	return false

## 칸 목록: {id, sector, suit, rank, hidden}. 공개 안 된 시즌 유닛도 자리는 잡는다(게임에 없을 때는 원본 표에서)
func _deck_slots() -> Array:
	var out: Array = []
	var have := {}
	for d in Defs.all_units:
		if d.suit == "W":
			continue
		have[d.id] = true
		out.append({"id": d.id, "sector": d.sector, "suit": d.suit, "rank": d.rank})
	for r in Defs.RAW_LAVA + Defs.RAW_LEGENDS:
		if not have.has(r[0]):
			out.append({"id": r[0], "sector": r[1], "suit": r[2], "rank": r[3]})
	out.append({"id": Defs.IRRY_ID, "sector": "legend", "suit": "W", "rank": 0})
	out.append({"id": Defs.WILD_ID, "sector": "joker", "suit": "W", "rank": 0})
	for x in out:
		x.hidden = deck_hidden(x.sector, x.id)
	return out

func _deck_col(sector: String) -> Color:
	if sector == "lava":
		return Color.html(Defs.PALETTE[Defs.colorblind].trait.lava)
	return Color.html(str(Defs.trait_def(sector).get("color", "#a35cff")))

func _deck_card(x: Dictionary, w: float, c: bool) -> Control:
	var h := roundf(w * 1.32)
	var seen: bool = not x.hidden and Records.seen("unit", x.id)
	var col := _deck_col(x.sector)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(w, h)
	var bw := 3 if w >= 56 else 2
	var bg := Color("#fff8ec") if seen else Color("#ece4f0")
	var bc := col if seen else col.lerp(Color("#c9bfd4"), 0.55)
	if x.hidden:
		bg = Color(1, 1, 1, 0.10)
		bc = Color(1, 1, 1, 0.22)
	b.add_theme_stylebox_override("normal", Style.box(bg, bc, 8 if w >= 56 else 6, bw, 0))
	b.add_theme_stylebox_override("hover", Style.box(bg.lightened(0.12), bc, 8 if w >= 56 else 6, bw, 0))
	b.add_theme_stylebox_override("pressed", Style.box(bg.darkened(0.05), bc, 8 if w >= 56 else 6, bw, 0))
	var pad := float(bw) + 1.0
	var fs := clampi(int(w * 0.2), 10, 17)
	var mark: String = (Defs.SUIT_GLYPH.get(x.suit, "") + Defs.rank_label(x.rank)) if x.suit != "W" else "JK"
	if x.hidden:
		var q := Style.label("?", int(h * 0.36), Color(1, 1, 1, 0.35))
		q.set_anchors_preset(Control.PRESET_FULL_RECT)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(q)
		b.tooltip_text = tr("TALE_UNREVEALED")
		var ml := Style.label(mark, fs, Color(1, 1, 1, 0.35))
		ml.position = Vector2(pad + 2, pad)
		ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ml)
		b.set_meta("mark", ml)
		b.set_meta("big", q)
		return b
	var t := Hud.thumb(x.id, int(w))
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.offset_left = pad
	t.offset_right = -pad
	t.offset_top = pad + fs * 0.9
	t.offset_bottom = -pad
	if not seen:
		t.modulate = LOCKED
	b.add_child(t)
	var sc: Color = Color.html(Defs.SUIT_COLOR.get(x.suit, "#a35cff")) if x.suit != "W" else col.darkened(0.2)
	var ml2 := Style.label(mark, fs, sc if seen else Style.INK_SOFT)
	ml2.position = Vector2(pad + 2, pad)
	ml2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ml2)
	b.set_meta("mark", ml2)
	b.set_meta("thumb", t)
	if seen:
		b.tooltip_text = Defs.unit_name(x.id)
	var land: String = "joker" if x.id == Defs.IRRY_ID else x.sector
	b.pressed.connect(func():
		Audio.sfx("card_flick")
		if seen:
			Audio.babble(x.id, "happy")
		if land == "joker" or land in Defs.lands() or (land == "legend" and Defs.season2):
			_land = land
			_focus = x.id
			_build())
	return b

func _tale_deck(right: VBoxContainer, c: bool) -> void:
	var head := HBoxContainer.new()
	head.add_child(Style.chip(tr("TALE_DECK_NAME"), DECK_FELT, 20 if c else 24))
	right.add_child(head)
	right.add_child(_wrap(tr("TALE_DECK_HINT"), 14 if c else 16, Style.INK_SOFT))
	var slots := _deck_slots()
	var by := {}
	for x in slots:
		by["%s%d" % [x.suit, x.rank]] = x
	# 폭: 오른쪽 칸에 13장 + 줄 머리가 꼭 맞게
	var m := 10.0 if c else 24.0
	var avail := size.x - m * 2 - 24.0 - (170.0 if c else 230.0) - (10.0 if c else 16.0) - 40.0
	var rh := 40.0 if c else 58.0
	var gap := 3.0 if c else 6.0
	var w := clampf(floorf((avail - rh - gap * 13.0) / 13.0), 34.0, 96.0)
	_deck_nodes = []
	var felt := PanelContainer.new()
	var fsb := Style.box(DECK_FELT, DECK_FELT.darkened(0.3), 18, 3, 0)
	fsb.content_margin_left = 8 if c else 14
	fsb.content_margin_right = fsb.content_margin_left
	fsb.content_margin_top = 8 if c else 14
	fsb.content_margin_bottom = 8 if c else 14
	felt.add_theme_stylebox_override("panel", fsb)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 10 if c else 14)
	felt.add_child(fv)
	var grid := GridContainer.new()
	grid.columns = 14
	grid.add_theme_constant_override("h_separation", int(gap))
	grid.add_theme_constant_override("v_separation", int(gap))
	var corner := Control.new()
	corner.custom_minimum_size = Vector2(rh, 0)
	grid.add_child(corner)
	var soft := Color("#cfe3d6")
	for r in DECK_RANKS:
		var l := Style.label(Defs.rank_label(r), 13 if c else 16, soft)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = w
		_deck_nodes.append(l)
		grid.add_child(l)
	for suit in Defs.SUITS:
		var sv := VBoxContainer.new()
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_theme_constant_override("separation", 0)
		sv.custom_minimum_size.x = rh
		var sl := Style.label(Defs.SUIT_GLYPH[suit], 22 if c else 30, Color.html(Defs.SUIT_COLOR[suit]).lerp(Color.WHITE, 0.6))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(sl)
		var nl := Style.label(tr(DECK_SEASON[suit]), 11 if c else 14, soft)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(nl)
		grid.add_child(sv)
		for r in DECK_RANKS:
			var key := "%s%d" % [suit, r]
			var cell: Control
			if by.has(key):
				cell = _deck_card(by[key], w, c)
			else:
				cell = Control.new()
				cell.custom_minimum_size = Vector2(w, roundf(w * 1.32))
			_deck_nodes.append(cell)
			grid.add_child(cell)
	fv.add_child(grid)
	# 조커 두 장
	var jh := HBoxContainer.new()
	jh.add_theme_constant_override("separation", int(gap) * 2)
	var jl := _wrap(tr("TALE_DECK_JOKERS"), 14 if c else 17, Color.WHITE)
	jl.size_flags_horizontal = Control.SIZE_FILL
	jl.custom_minimum_size.x = rh + w * 2
	jl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	jh.add_child(jl)
	_deck_jl = jl
	for x in slots:
		if x.suit == "W":
			var jc := _deck_card(x, w, c)
			_deck_nodes.append(jc)
			jh.add_child(jc)
	fv.add_child(jh)
	# 범례: 무리 색 · 장 수 (공개 안 된 무리는 '미공개')
	var lg := HFlowContainer.new()
	lg.add_theme_constant_override("h_separation", 14 if c else 20)
	lg.add_theme_constant_override("v_separation", 4)
	var groups: Array = Defs.SECTORS + ["lava", "legend", "joker"]
	for g in groups:
		var n := slots.filter(func(x): return x.sector == g).size()
		if n == 0:
			continue
		var hid := slots.filter(func(x): return x.sector == g and x.hidden).size() == n
		var it := HBoxContainer.new()
		it.add_theme_constant_override("separation", 5)
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(12, 12) if c else Vector2(15, 15)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sw.add_theme_stylebox_override("panel", Style.box(_deck_col(g), Color.WHITE, 4, 1, 0))
		if hid:
			sw.modulate.a = 0.45
		it.add_child(sw)
		var txt := "%s %d" % [tr("SECTOR_" + g), n]
		if hid:
			txt += " · " + tr("TALE_UNREVEALED")
		it.add_child(Style.label(txt, 12 if c else 15, soft if not hid else Color(soft, 0.6)))
		lg.add_child(it)
	fv.add_child(lg)
	right.add_child(felt)
	# 실제 폭(UI 배율이 바뀌는 폰 포함)이 정해지면 13장이 꼭 맞게 다시 잰다
	var sc := right.get_parent() as Control
	var fit := func():
		if not is_instance_valid(felt):
			return
		var inner := sc.size.x - fsb.content_margin_left * 2.0 - 6.0 - 14.0
		_deck_size(clampf(floorf((inner - rh - gap * 13.0) / 13.0), 34.0, 110.0), rh)
	sc.resized.connect(fit)
	fit.call_deferred()

var _deck_nodes: Array = []
var _deck_jl: Control

func _deck_size(w: float, rh: float) -> void:
	var h := roundf(w * 1.32)
	var fs := clampi(int(w * 0.2), 10, 18)
	for n in _deck_nodes:
		if not is_instance_valid(n):
			continue
		if n is Label:
			n.custom_minimum_size.x = w
			continue
		n.custom_minimum_size = Vector2(w, h)
		if n.has_meta("mark"):
			var ml: Label = n.get_meta("mark")
			ml.add_theme_font_size_override("font_size", fs)
		if n.has_meta("thumb"):
			var t: Control = n.get_meta("thumb")
			t.offset_top = 4.0 + fs * 0.9
		if n.has_meta("big"):
			(n.get_meta("big") as Label).add_theme_font_size_override("font_size", int(h * 0.36))
	if is_instance_valid(_deck_jl):
		_deck_jl.custom_minimum_size.x = rh + w * 2

## 그 카드가 화면 위쪽에 오게 스크롤하고, 테두리를 잠깐 반짝인다 (배치가 끝난 뒤에 재야 위치가 맞다)
func _scroll_to(sc: ScrollContainer, card: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(card) or not is_instance_valid(sc):
		return
	var target: float = card.global_position.y - (sc.get_child(0) as Control).global_position.y - 12.0
	var tw := create_tween()
	tw.tween_property(sc, "scroll_vertical", int(maxf(target, 0.0)), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	card.pivot_offset = card.size / 2.0
	tw.tween_property(card, "scale", Vector2(1.03, 1.03), 0.12)
	tw.parallel().tween_property(card, "modulate", Color(1.12, 1.08, 0.9), 0.12)
	tw.tween_property(card, "scale", Vector2.ONE, 0.25)
	tw.parallel().tween_property(card, "modulate", Color.WHITE, 0.25)

## 세계의 기초: 낯선 낱말(맥동·핍·틈새날…)을 처음부터 풀어 주는 페이지. 늘 열려 있다
func _tale_world(right: VBoxContainer, c: bool) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(Style.chip(tr("TALE_world_NAME"), WORLD_COL, 20 if c else 24))
	right.add_child(head)
	right.add_child(_wrap(tr("TALE_HINT"), 14 if c else 16, Style.INK_SOFT))
	var dark := WORLD_COL.darkened(0.35)
	var cols := _columns(right, _tale_cols())
	var i := 0
	for sec in WORLD_SECS:
		if sec == "WORDS":
			continue
		var card := _tcard(WORLD_COL.lerp(Color.WHITE, 0.92), WORLD_COL.lerp(Color.WHITE, 0.55))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4 if c else 6)
		cv.add_child(Style.label(tr("TALE_SEC_W_" + sec), 19 if c else 23, dark))
		var paras: PackedStringArray = tr("TALE_world_" + sec).split("\n")
		cv.add_child(_para(paras[0], 16 if c else 18))
		if paras.size() > 1:
			var more := VBoxContainer.new()
			more.add_theme_constant_override("separation", 4 if c else 6)
			for p in paras.slice(1):
				more.add_child(_para(p, 16 if c else 18))
			_fold(cv, more, dark)
		card.add_child(cv)
		cols[i % cols.size()].add_child(card)
		i += 1
	# 낱말 모음: 낱말 / 뜻을 두 단으로
	var wc := _tcard(Color.WHITE, WORLD_COL.lerp(Color.WHITE, 0.4), 3)
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 8 if c else 10)
	wv.add_child(Style.label(tr("TALE_SEC_W_WORDS"), 19 if c else 23, dark))
	var gcols := _columns(wv, _tale_cols())
	var lines: PackedStringArray = tr("TALE_world_WORDS").split("\n")
	for j in lines.size():
		var ln: String = lines[j]
		var cut := ln.find(":")
		var cut2 := ln.find("：")
		if cut < 0 or (cut2 >= 0 and cut2 < cut):
			cut = cut2
		var e := VBoxContainer.new()
		e.add_theme_constant_override("separation", 0)
		if cut > 0:
			e.add_child(Style.label(ln.substr(0, cut).strip_edges(), 17 if c else 19, dark))
			e.add_child(_para(ln.substr(cut + 1).strip_edges(), 15 if c else 17, Style.INK, false))
		else:
			e.add_child(_para(ln, 15 if c else 17, Style.INK, false))
		gcols[j % gcols.size()].add_child(e)
	wc.add_child(wv)
	right.add_child(wc)

## ★3 문구. 원정 마지막 스테이지(에필로그)를 깬 뒤 바뀌는 문구가 있으면 그쪽(_AFTER)을 보여 준다
func _star3_text(id: String) -> String:
	var after := "TALE_%s_STAR3_AFTER" % id
	if tr(after) != after and Story.cleared(Story.all_ids().back()):
		return tr(after)
	return tr("TALE_%s_STAR3" % id)

## 유닛 이야기 카드: 얼굴 · 이름 · 카드 / 한 줄 소개 / 소개 글 / [더 읽기] 생태 + ★3
func _tale_unit(d: Dictionary, c: bool) -> PanelContainer:
	var st := tale_unit_open(d.id)
	var cost_col: Color = Color.html(Defs.COST_COLOR[d.cost])
	var p := _tcard(Color.WHITE if st > 0 else Color("#f1ecf4"), cost_col if st > 0 else Color("#d8cfe0"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4 if c else 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var face := PanelContainer.new()
	var sky: Color = Color.html(Defs.SECTOR_INFO.get(d.sector, {"sky": "#efe6ff"}).sky) if st > 0 else Color("#e4dcea")
	var fsb := Style.box(sky, cost_col if st > 0 else Color("#c9bfd4"), 14, 3, 0)
	for m in ["content_margin_left", "content_margin_right", "content_margin_top", "content_margin_bottom"]:
		fsb.set(m, 2)
	face.add_theme_stylebox_override("panel", fsb)
	var th := Hud.thumb(d.id, 50 if c else 66)
	if st == 0:
		th.modulate = LOCKED
	face.add_child(th)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(face)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 2)
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 6)
	nh.add_child(Style.label(Defs.unit_name(d.id) if st > 0 else "???", 20 if c else 24, Style.INK))
	if st > 0:
		var mc := Hud.mini_card(d.rank, d.suit, true, d.suit == "W")
		mc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nh.add_child(mc)
	hv.add_child(nh)
	if st > 0:
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 4)
		rh.add_child(GameIcon.rect(Defs.ROLE_ICON.get(d.role, "sword"), 15 if c else 18))
		rh.add_child(Style.label(tr("ROLE_" + d.role) + "  ·", 14 if c else 16, Style.INK_SOFT))
		rh.add_child(GameIcon.row("coin", str(d.cost), 14 if c else 16, Style.INK_SOFT, 2))
		hv.add_child(rh)
	head.add_child(hv)
	v.add_child(head)
	if st == 0:
		v.add_child(_para(tr("TALE_LOCK_UNIT"), 15 if c else 17, Style.INK_SOFT, false))
		p.add_child(v)
		return p
	v.add_child(_para(tr("LORE_" + d.id), 16 if c else 19, Color("#5a3d8a")))
	for para in tr("TALE_%s_BASE" % d.id).split("\n"):
		v.add_child(_para(para, 15 if c else 17))
	var more := VBoxContainer.new()
	more.add_theme_constant_override("separation", 4 if c else 6)
	more.add_child(Style.label(tr("TALE_SEC_ECO"), 15 if c else 17, Color("#3f9a6a")))
	for para in tr("TALE_%s_ECO" % d.id).split("\n"):
		more.add_child(_para(para, 15 if c else 17))
	var s3 := _card(Color("#fff6e0") if st == 2 else Color("#f4eff6"), Color("#ffd98a") if st == 2 else Color(0, 0, 0, 0))
	var s3v := VBoxContainer.new()
	s3v.add_child(Style.label(tr("TALE_SEC_STAR3"), 14 if c else 16, Color("#c08a1a") if st == 2 else Style.INK_SOFT))
	s3v.add_child(_para(_star3_text(d.id) if st == 2 else tr("TALE_LOCK_STAR3"), 15 if c else 17, Style.INK if st == 2 else Style.INK_SOFT, st == 2))
	s3.add_child(s3v)
	more.add_child(s3)
	_fold(v, more, Color("#7a4fd0"))
	p.add_child(v)
	return p

# ───────────────────────── 특성 · 족보 ─────────────────────────
func _traits(body: HBoxContainer) -> void:
	var c := _c()
	var left := _scroll(body)
	var lh := HBoxContainer.new()
	lh.add_child(_wrap(tr("LBL_TRAITS"), 18 if c else 22))
	lh.add_child(_count_chip(Records.seen_count("trait"), Defs.TRAITS.size()))
	left.add_child(lh)
	for t in Defs.TRAITS:
		var seen := Records.seen("trait", t.id)
		var p := _card()
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := Style.trait_chip(t, "", Color.html(t.color) if seen else Color("#c9bfd4"), 18 if c else 22)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(Style.label(tr("TRAIT_" + t.id), 16 if c else 19, Style.INK))
		tv.add_child(_wrap(tr("TRAIT_" + t.id + "_DESC") if seen else tr("CODEX_TRAIT_LOCKED"), 13 if c else 15, Style.INK if seen else Style.INK_SOFT))
		h.add_child(tv)
		p.add_child(h)
		left.add_child(p)
	var right := _scroll(body)
	var rh := HBoxContainer.new()
	rh.add_child(_wrap(tr("LBL_HAND"), 18 if c else 22))
	rh.add_child(_count_chip(Records.seen_count("hand"), Defs.HAND_ORDER.size()))
	right.add_child(rh)
	var order: Array = Defs.HAND_ORDER.duplicate()
	order.reverse()
	for ht in order:
		var seen := Records.seen("hand", ht)
		var p := _card()
		var h := HBoxContainer.new()
		var dot := Style.chip("★" if seen else "?", Color.html(Defs.HAND_BONUS[ht].color) if seen else Color("#c9bfd4"), 14 if c else 16)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dot)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(Style.label(tr("HAND_" + ht), 16 if c else 19, Style.INK))
		tv.add_child(_wrap(tr("HAND_" + ht + "_DESC"), 13 if c else 15, Style.INK if seen else Style.INK_SOFT))
		h.add_child(tv)
		p.add_child(h)
		right.add_child(p)

# ───────────────────────── 아이템 · 증강 ─────────────────────────
func _items(body: HBoxContainer) -> void:
	var c := _c()
	var left := _scroll(body)
	var lh := HBoxContainer.new()
	lh.add_child(_wrap(tr("CODEX_TAB_ITEMS"), 18 if c else 22))
	lh.add_child(_count_chip(Records.seen_count("item"), Defs.ITEMS.size()))
	left.add_child(lh)
	for it in Defs.ITEMS:
		var seen := Records.seen("item", it.id)
		var p := _card()
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemIcon.make(it.id, 36 if c else 46)
		if not seen:
			ic.modulate = LOCKED
		h.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(Style.label(Defs.item_name(it.id) if seen else "???", 16 if c else 19, Style.INK))
		tv.add_child(_wrap(Defs.item_desc(it.id) if seen else tr("CODEX_ITEM_LOCKED"), 13 if c else 15, Style.INK if seen else Style.INK_SOFT))
		h.add_child(tv)
		p.add_child(h)
		left.add_child(p)
	var right := _scroll(body)
	var rh := HBoxContainer.new()
	rh.add_child(_wrap(tr("CODEX_AUGMENTS"), 18 if c else 22))
	rh.add_child(_count_chip(Records.seen_count("augment"), Defs.AUGMENTS.size()))
	right.add_child(rh)
	for a in Defs.AUGMENTS:
		var seen := Records.seen("augment", a.id)
		var p := _card()
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic: Control
		if seen:
			ic = AugIcon.make(a.id, 44 if c else 56)
		else:
			ic = Style.chip("?", Color("#c9bfd4"), 18 if c else 22)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var th := HBoxContainer.new()
		th.add_theme_constant_override("separation", 6)
		th.add_child(Style.label(tr("AUG_" + a.id) if seen else "???", 16 if c else 19, Style.INK))
		var tch := AugTier.chip(a.tier, 11 if c else 13)
		tch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		th.add_child(tch)
		tv.add_child(th)
		tv.add_child(_wrap(tr("AUG_" + a.id + "_DESC") if seen else tr("CODEX_AUG_LOCKED"), 13 if c else 15, Style.INK if seen else Style.INK_SOFT))
		h.add_child(tv)
		p.add_child(h)
		right.add_child(p)

# ───────────────────────── 보스 ─────────────────────────
func _bosses(body: HBoxContainer) -> void:
	var c := _c()
	var v := _scroll(body)
	var beaten: Dictionary = Records.stat("bosses_beaten", {})
	var hh := HBoxContainer.new()
	hh.add_child(_wrap(tr("CODEX_BOSS_HINT"), 14 if c else 16, Style.INK_SOFT))
	var bosses: Array = Defs.BOSSES + (Story.STORY_BOSSES if Defs.season3 else [])
	hh.add_child(_count_chip(bosses.filter(func(b): return beaten.has(b.sector)).size(), bosses.size()))
	v.add_child(hh)
	for b in bosses:
		var seen := Records.seen("boss", b.unit)
		var won: bool = beaten.has(b.sector)
		var p := _card(Color("#f8f2fb"), Style.GOLD if won else Color(0, 0, 0, 0))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var portrait := PanelContainer.new()
		portrait.add_theme_stylebox_override("panel", Style.box(Color.html(Defs.SECTOR_INFO[b.sector].sky) if seen else Color("#e4dcea"), Color.html(Defs.SECTOR_INFO[b.sector].color), 14, 3, 0))
		var th := Hud.thumb(b.unit, 64 if c else 88)
		if not seen:
			th.modulate = LOCKED
		portrait.add_child(th)
		portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(portrait)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := HBoxContainer.new()
		nm.add_child(Style.icon_chip("land_" + b.sector, tr("SECTOR_" + b.sector), Color.html(Defs.trait_def(b.sector).color), 13))
		nm.add_child(Style.label(Defs.unit_name(b.unit) if seen else "???", 18 if c else 22, Style.INK))
		if won:
			nm.add_child(Style.chip("✓ " + tr("CODEX_BEATEN"), Style.GOLD, 13))
		tv.add_child(nm)
		tv.add_child(_wrap(tr("LORE_LAND_" + b.sector), 13 if c else 15, Style.INK))
		if seen:
			tv.add_child(_wrap("“" + tr("LORE_" + b.unit) + "”", 13 if c else 15, Color("#8a5a00")))
			tv.add_child(_wrap((tr("BOSS_RULE_BAN_SUIT_ANY") if b.rule == "BAN_SUIT" else tr("BOSS_RULE_" + b.rule)), 13 if c else 15, Color("#c0405a")))
		p.add_child(h)
		h.add_child(tv)
		v.add_child(p)

# ───────────────────────── 기록 · 업적 ─────────────────────────
func _stats(body: HBoxContainer) -> void:
	var c := _c()
	var left := _scroll(body)
	left.add_child(_wrap(tr("CODEX_STATS"), 18 if c else 22))
	var games: int = Records.stat("games")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var best_hand: int = int(Records.stat("best_hand", -1))
	var avg := "-" if games == 0 else "%.1f" % (float(Records.stat("place_sum")) / games)
	var rows := [
		["STAT_GAMES", str(games)],
		["STAT_WINS", str(Records.stat("wins"))],
		["STAT_TOP4", str(Records.stat("top4"))],
		["STAT_TOP4_RATE", "-" if games == 0 else "%d%%" % roundi(100.0 * float(Records.stat("top4")) / games)],
		["STAT_AVG_PLACE", avg],
		["STAT_BEST_PLACE", "-" if not Records.stats.has("best_place") else tr("LBL_PLACE") % int(Records.stat("best_place"))],
		["STAT_BEST_HAND", "-" if best_hand < 0 else tr("HAND_" + Defs.HAND_ORDER[best_hand])],
		["STAT_MAX_STAR", "-" if Records.stat("max_star") == 0 else "★".repeat(int(Records.stat("max_star")))],
		["STAT_DAMAGE", Hud._short_num(float(Records.stat("damage")))],
	]
	for r in rows:
		var p := _card()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", -2)
		cv.add_child(Style.label(tr(r[0]), 12 if c else 14, Style.INK_SOFT))
		cv.add_child(Style.label(r[1], 18 if c else 24, Style.INK))
		p.add_child(cv)
		grid.add_child(p)
	left.add_child(grid)
	_diff_table(left, c)
	# 많이 쓴 유닛
	left.add_child(_wrap(tr("STAT_FAVORITES"), 16 if c else 19))
	var use: Dictionary = Records.stat("unit_use", {})
	var ids: Array = use.keys()
	ids.sort_custom(func(a, b): return use[a] > use[b])
	if ids.is_empty():
		left.add_child(_wrap(tr("STAT_NO_GAMES"), 14 if c else 16, Style.INK_SOFT))
	var top_n: float = float(use[ids[0]]) if not ids.is_empty() else 1.0
	for id in ids.slice(0, 5):
		var h := HBoxContainer.new()
		h.add_child(Hud.thumb(id, 34 if c else 44))
		var nm := Style.label(Defs.unit_name(id), 14 if c else 16, Style.INK)
		nm.custom_minimum_size.x = 110 if c else 140
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h.add_child(nm)
		h.add_child(Hud.bar(float(use[id]) / top_n, Style.PINK, 140 if c else 200, 14, ""))
		h.add_child(Style.label(tr("CODEX_USED_N") % int(use[id]), 13 if c else 15, Style.INK_SOFT))
		left.add_child(h)
	# 업적
	var right := _scroll(body)
	var rh := HBoxContainer.new()
	rh.add_child(_wrap(tr("CODEX_ACHIEVEMENTS"), 18 if c else 22))
	rh.add_child(_count_chip(Records.achieved.size(), Records.ACHIEVEMENTS.size()))
	right.add_child(rh)
	for a in Records.ACHIEVEMENTS:
		right.add_child(achievement_row(a, c))

## 난이도별 기록: 판 수 · 1등 · 4등 안 · 최고 등수 · 엔드리스 딜 최고 (한 번도 안 한 난이도는 줄째 흐리게)
func _diff_table(parent: Control, c: bool) -> void:
	parent.add_child(_wrap(tr("STAT_BY_DIFF"), 16 if c else 19))
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 12 if c else 18)
	g.add_theme_constant_override("v_separation", 4)
	var fs := 12 if c else 14
	for h in ["", "STAT_GAMES", "STAT_WINS", "STAT_TOP4", "STAT_BEST_PLACE", "VAR_endless"]:
		g.add_child(Style.label(tr(h) if h != "" else "", fs, Style.INK_SOFT))
	for d in BotBrain.DIFFS:
		var games := int(Records.stat("games_" + d, 0))
		var eb := int(Records.stat("endless_best_" + d, 0))
		var col := Style.INK if games > 0 or eb > 0 else Style.INK_SOFT
		g.add_child(Style.chip(tr("DIFF_" + d), Style.hex(Screens.DIFF_COLORS[d]), fs, Style.INK))
		g.add_child(Style.label(str(games), fs + 2, col))
		g.add_child(Style.label(str(int(Records.stat("wins_" + d, 0))), fs + 2, col))
		g.add_child(Style.label(str(int(Records.stat("top4_" + d, 0))), fs + 2, col))
		g.add_child(Style.label("-" if not Records.stats.has("best_place_" + d) else tr("LBL_PLACE") % int(Records.stat("best_place_" + d)), fs + 2, col))
		g.add_child(Style.label("-" if eb == 0 else Game.endless_label(eb), fs + 2, col))
	parent.add_child(g)

static func achievement_row(a: Dictionary, c: bool, w := 0.0) -> PanelContainer:
	var done: bool = Records.achieved.has(a.id)
	var p := PanelContainer.new()
	var sb := Style.box(Color("#fff6e0") if done else Color("#f4eff7"), Style.GOLD if done else Color(0, 0, 0, 0), 14, 2 if done else 0, 0)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	if w > 0:
		p.custom_minimum_size.x = w
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var ic := GameIcon.rect(a.icon, 28 if c else 34)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not done:
		ic.modulate = Color(1, 1, 1, 0.35)
	h.add_child(ic)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(Style.label(TranslationServer.translate("ACH_" + a.id), 15 if c else 18, Style.INK))
	var d := Style.label(TranslationServer.translate("ACH_" + a.id + "_DESC"), 12 if c else 14, Style.INK_SOFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(d)
	h.add_child(tv)
	if done:
		h.add_child(Style.chip("✓", Style.GOLD, 14))
	elif a.get("once", false):
		h.add_child(GameIcon.rect("lock", 16 if c else 20))
	else:
		var cur: float = minf(float(Records.stat(a.stat, 0)), float(a.goal))
		h.add_child(Hud.bar(Records.progress(a), Style.SKY, 70 if c else 90, 14, ""))
		h.add_child(Style.label("%d/%d" % [int(cur), a.goal], 12 if c else 14, Style.INK_SOFT))
	p.add_child(h)
	return p
