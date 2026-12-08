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

# 타이틀 시안: A = 부채꼴 카드 로고 + 화면 터치 / B = 카드에 인쇄된 로고 + 카드 버튼 / C = 왼쪽 세로 메뉴
# 실행 인자 --title=A|B|C 로 바꿔 볼 수 있음 (기본 A)
func _title_style() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--title="):
			return a.get_slice("=", 1).to_upper()
	return "A"

func _title() -> void:
	var vp := get_viewport_rect().size
	match _title_style():
		"B": _title_b(vp)
		"C": _title_c(vp)
		_: _title_a(vp)
	_version_tag(vp)

func _title_a(vp: Vector2) -> void:
	# 화면 아무 곳이나 누르면 시작 (다른 버튼보다 아래 층)
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	tap.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	tap.pressed.connect(Game.set_screen.bind("map"))
	add_child(tap)
	var logo := GapdayLogo.new("fan", 112)
	add_child(logo)
	logo.reset_size()
	logo.position = Vector2((vp.x - logo.size.x) / 2, 24)
	var hint := Style.label(tr("LBL_TAP_START"), 30, Color.WHITE, 10)
	hint.add_theme_color_override("font_outline_color", Style.INK)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	hint.reset_size()
	hint.position = Vector2((vp.x - hint.size.x) / 2, vp.y - 120)
	var tw := hint.create_tween().set_loops()
	tw.tween_property(hint, "modulate:a", 0.35, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hint, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	_corner_menu(vp)

func _title_b(vp: Vector2) -> void:
	var logo := GapdayLogo.new("card", 104)
	add_child(logo)
	logo.reset_size()
	logo.position = Vector2((vp.x - logo.size.x) / 2, 30)
	var start := Style.button(tr("BTN_START"), Style.PINK, 38, Game.set_screen.bind("map"))
	start.custom_minimum_size = Vector2(300, 84)
	start.add_theme_stylebox_override("normal", Style.box(Style.PINK, Style.INK, 18, 4, 7))
	add_child(start)
	start.reset_size()
	start.position = Vector2((vp.x - start.size.x) / 2, vp.y - start.size.y - 70)
	_corner_menu(vp)

func _title_c(vp: Vector2) -> void:
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(Style.INK, 0.38))
	g.set_color(1, Color(Style.INK, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.position = Vector2.ZERO
	shade.size = Vector2(vp.x * 0.42, vp.y)
	add_child(shade)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.position = Vector2(64, 60)
	var logo := GapdayLogo.new("plain", 96)
	v.add_child(logo)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, vp.y * 0.18)
	v.add_child(gap)
	for item in [["BTN_START", Game.set_screen.bind("map"), true], ["BTN_CODEX", Callable(), false], ["BTN_SETTINGS", Callable(), false]]:
		var b := Button.new()
		b.text = tr(item[0])
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 44 if item[2] else 30)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Style.GOLD)
		b.add_theme_color_override("font_outline_color", Style.INK)
		b.add_theme_constant_override("outline_size", 12)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		if item[1].is_valid():
			b.pressed.connect(item[1])
		v.add_child(b)
	add_child(v)
	var lang := _lang_button()
	add_child(lang)
	lang.reset_size()
	lang.position = Vector2(64, vp.y - lang.size.y - 40)

# 오른쪽 위: 언어 / 왼쪽 아래: 도감·설정 — 작고 조용하게
func _corner_menu(vp: Vector2) -> void:
	var lang := _lang_button()
	add_child(lang)
	lang.reset_size()
	lang.position = Vector2(vp.x - lang.size.x - 24, 22)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_quiet_button(tr("BTN_CODEX")))
	row.add_child(_quiet_button(tr("BTN_SETTINGS")))
	add_child(row)
	row.reset_size()
	row.position = Vector2(24, vp.y - row.size.y - 22)

func _quiet_button(text: String, cb: Callable = Callable()) -> Button:
	var b := Style.button(text, Color(1, 1, 1, 0.82), 18, cb)
	b.add_theme_stylebox_override("normal", Style.box(Color(1, 1, 1, 0.82), Style.INK, 14, 3, 3))
	return b

# 지금 언어 이름 하나만 보여 주고, 누르면 목록이 펼쳐짐
func _lang_button() -> MenuButton:
	var mb := MenuButton.new()
	mb.flat = false
	mb.focus_mode = Control.FOCUS_NONE
	var cur := TranslationServer.get_locale()
	var cur_name := "EN"
	var pop := mb.get_popup()
	for i in LOCALES.size():
		var l: Array = LOCALES[i]
		var on: bool = cur.begins_with(l[0]) if l[0] != "zh_CN" and l[0] != "zh_TW" else cur == l[0]
		if on:
			cur_name = l[1]
		pop.add_radio_check_item(l[1], i)
		pop.set_item_checked(i, on)
	pop.id_pressed.connect(func(id: int): locale_requested.emit(LOCALES[id][0]))
	pop.add_theme_font_size_override("font_size", 20)
	mb.text = cur_name + "  ▾"
	mb.add_theme_font_size_override("font_size", 18)
	mb.add_theme_color_override("font_color", Style.INK)
	mb.add_theme_color_override("font_hover_color", Style.INK)
	mb.add_theme_color_override("font_pressed_color", Style.INK)
	for st in ["normal", "hover", "pressed"]:
		mb.add_theme_stylebox_override(st, Style.box(Color(1, 1, 1, 0.82), Style.INK, 14, 3, 3))
	return mb

func _version_tag(vp: Vector2) -> void:
	var v := Style.label("v" + str(ProjectSettings.get_setting("application/config/version", "0.1.0")), 14, Color(1, 1, 1, 0.9), 6)
	v.add_theme_color_override("font_outline_color", Color(Style.INK, 0.6))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	v.reset_size()
	v.position = Vector2(vp.x - v.size.x - 20, vp.y - v.size.y - 16)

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
