# 게임 밖 화면 UI: 타이틀 / 지도(모드 선택) / 결과
class_name Screens
extends Control

signal locale_requested(loc: String)

const LOCALES := [["en", "EN"], ["ko", "한국어"], ["ja", "日本語"], ["zh_CN", "简体"], ["zh_TW", "繁體"]]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_screen(s: String) -> void:
	Hud.clear(self)
	visible = s != "game"
	match s:
		"title": _title()
		"map": _map()
		"result": _result()

func _logo(parent: Control) -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.position.y = 40
	v.add_theme_constant_override("separation", -6)
	var t := Style.label(tr("APP_TITLE"), 92, Color.WHITE, 22)
	t.add_theme_color_override("font_outline_color", Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for s in ["S", "H", "D", "C"]:
		row.add_child(Style.label(Defs.SUIT_GLYPH[s], 34, Color.html(Defs.SUIT_COLOR[s]), 8))
	var tag := Style.label("  " + tr("APP_TAGLINE") + "  ", 26, Style.INK, 8)
	row.add_child(tag)
	for s in ["C", "D", "H", "S"]:
		row.add_child(Style.label(Defs.SUIT_GLYPH[s], 34, Color.html(Defs.SUIT_COLOR[s]), 8))
	v.add_child(row)
	parent.add_child(v)

func _title() -> void:
	_logo(self)
	# 하단 중앙: 시작
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.position.y = -60
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var start := Style.button("▶  " + tr("BTN_START"), Style.PINK, 40, Game.set_screen.bind("map"))
	start.custom_minimum_size = Vector2(360, 92)
	v.add_child(start)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(Style.button("📖 " + tr("BTN_CODEX"), Style.PAPER, 20))
	row.add_child(Style.button("⚙ " + tr("BTN_SETTINGS"), Style.PAPER, 20))
	v.add_child(row)
	add_child(v)
	v.reset_size()
	v.position = Vector2((get_viewport_rect().size.x - v.size.x) / 2, get_viewport_rect().size.y - v.size.y - 50)
	_lang_bar()

func _lang_bar() -> void:
	var lang := HBoxContainer.new()
	lang.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lang.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lang.position = Vector2(-20, 18)
	lang.add_child(Style.chip("🌐 " + tr("BTN_LANGUAGE"), Style.INK, 16))
	var cur := TranslationServer.get_locale()
	for l in LOCALES:
		var on: bool = cur.begins_with(l[0]) if l[0] != "zh_CN" and l[0] != "zh_TW" else cur == l[0]
		lang.add_child(Style.button(l[1], Style.GOLD if on else Style.PAPER, 16, func(): locale_requested.emit(l[0])))
	add_child(lang)
	lang.reset_size()
	lang.position = Vector2(get_viewport_rect().size.x - lang.size.x - 20, 18)

func _map() -> void:
	var top := HBoxContainer.new()
	top.position = Vector2(20, 18)
	top.add_child(Style.button("◀ " + tr("BTN_BACK"), Style.PAPER, 20, Game.set_screen.bind("title")))
	top.add_child(Style.chip("🗺 " + tr("LBL_CHOOSE_MAP"), Style.INK, 22))
	add_child(top)
	# 하단: 모드 카드
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var modes := [["MODE_ARENA", "MODE_ARENA_DESC", "🃏", Style.PINK, true],
		["MODE_STORY", "MODE_STORY_DESC", "🧭", Style.SKY, false],
		["MODE_FRIENDS", "MODE_FRIENDS_DESC", "🤝", Style.GREEN, false]]
	for m in modes:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(330, 150)
		var col: Color = m[3]
		b.add_theme_stylebox_override("normal", Style.box(Color.WHITE, col, 22, 5, 6))
		b.add_theme_stylebox_override("hover", Style.box(Color("#fffbe8"), col, 22, 5, 6))
		b.add_theme_stylebox_override("pressed", Style.box(Color("#fff3c4"), col, 22, 5, 2))
		b.add_theme_stylebox_override("disabled", Style.box(Color("#f4f0f6"), col.lerp(Color.WHITE, 0.4), 22, 5, 2))
		if m[4]:
			b.pressed.connect(func(): Game.new_game())
		else:
			b.disabled = true
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18
		cv.offset_top = 14
		cv.offset_right = -18
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_child(Style.label(m[2], 40, Style.INK, 0))
		h.add_child(Style.label(tr(m[0]), 30, Style.INK))
		cv.add_child(h)
		var d := Style.label(tr(m[1]), 17, Style.INK_SOFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(d)
		var tg := Style.chip(tr("TAG_PLAY") if m[4] else tr("TAG_SOON"), col if m[4] else Style.INK_SOFT, 15)
		tg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		cv.add_child(tg)
		b.add_child(cv)
		if not m[4]:
			b.modulate.a = 0.85
		row.add_child(b)
	add_child(row)
	row.reset_size()
	var vs := get_viewport_rect().size
	row.position = Vector2((vs.x - row.size.x) / 2, vs.y - row.size.y - 34)

func _result() -> void:
	var me := Game.me()
	var vs := get_viewport_rect().size
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var first: bool = me.place == 1
	var t := Style.label(tr("MSG_FIRST") if first else tr("LBL_YOU_PLACED"), 40, Color.WHITE, 12)
	t.add_theme_color_override("font_outline_color", Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var big := Style.label(tr("LBL_PLACE") % me.place, 120, Style.GOLD if me.place <= 4 else Color.WHITE, 24)
	big.add_theme_color_override("font_outline_color", Style.INK)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	var sub := Style.label(tr("MSG_RESULT_SUB") if me.place <= 4 else tr("MSG_RESULT_SUB_LOSE"), 22, Color.WHITE, 8)
	sub.add_theme_color_override("font_outline_color", Style.INK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	add_child(v)
	v.reset_size()
	v.position = Vector2((vs.x - v.size.x) / 2, 20)
	# 좌측: 순위표
	var board := Style.panel()
	var bv := VBoxContainer.new()
	bv.add_child(Hud.title(tr("LBL_ROUNDS") + " %d-%d" % [Game.stage, Game.round]))
	var ps: Array = Game.players.duplicate()
	ps.sort_custom(func(a, b): return a.place < b.place)
	for p in ps:
		var r := HBoxContainer.new()
		r.add_child(Style.chip(tr("LBL_PLACE") % p.place, Style.GOLD if p.place == 1 else (Style.SKY if p.place <= 4 else Style.INK_SOFT), 16, Style.INK))
		r.add_child(Style.chip(p.icon, Color.html(p.color), 18))
		r.add_child(Style.label(tr(p.name_key), 20, Style.PINK if p.human else Style.INK))
		bv.add_child(r)
	board.add_child(bv)
	board.position = Vector2(24, 200)
	add_child(board)
	# 우측: 최종 라인업
	var lu := Style.panel()
	var lv := VBoxContainer.new()
	lv.add_child(Hud.title(tr("LBL_FINAL_BOARD")))
	var grid := GridContainer.new()
	grid.columns = 3
	for b in me.board:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.add_child(Hud.thumb(b.unit.def, 76))
		var nm := Style.label("★".repeat(b.unit.star) + " " + Defs.unit_name(b.unit.def), 14, Style.INK)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(nm)
		grid.add_child(cell)
	lv.add_child(grid)
	var hand := Game.my_hand()
	if not hand.cards.is_empty():
		lv.add_child(Style.chip(tr("HAND_" + hand.type), Color.html(Defs.HAND_BONUS[hand.type].color), 18))
	lu.add_child(lv)
	add_child(lu)
	lu.reset_size()
	lu.position = Vector2(vs.x - lu.size.x - 24, 200)
	# 하단 버튼
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var again := Style.button("🔁 " + tr("BTN_AGAIN"), Style.PINK, 30, func(): Game.new_game())
	again.custom_minimum_size = Vector2(280, 76)
	row.add_child(again)
	var home := Style.button("🏠 " + tr("BTN_TITLE"), Style.PAPER, 30, Game.set_screen.bind("title"))
	home.custom_minimum_size = Vector2(220, 76)
	row.add_child(home)
	add_child(row)
	row.reset_size()
	row.position = Vector2((vs.x - row.size.x) / 2, vs.y - row.size.y - 34)
