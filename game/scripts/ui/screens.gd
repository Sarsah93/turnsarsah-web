# 게임 밖 화면 UI: 타이틀 / 지도(모드 선택) / 결과
class_name Screens
extends Control

signal locale_requested(loc: String)
signal settings_requested
signal codex_requested

const LOCALES := [["en", "EN"], ["ko", "한국어"], ["ja", "日本語"], ["zh_CN", "简体"], ["zh_TW", "繁體"]]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## 이 화면이 쓸 수 있는 크기(안전 영역 안쪽)
func _area() -> Vector2:
	return size if size.x > 0 and size.y > 0 else get_viewport_rect().size

## 폰처럼 낮은 캔버스(UI 배율을 키운 경우): 글자·카드를 조금씩 줄여 한 화면에 들어가게
func _compact() -> bool:
	return _area().y < 720.0

func show_screen(s: String) -> void:
	Hud.clear(self)
	visible = s != "game"
	match s:
		"title": _title()
		"map": _map()
		"result": _result()

# 타이틀: 부채꼴 카드 로고(가운데 한 장이 빈 자리 = 틈새날) + 가운데 아래 글자 메뉴
func _title() -> void:
	var vp := _area()
	var c := _compact()
	var logo := GapdayLogo.new(92 if c else 112)
	add_child(logo)
	logo.reset_size()
	logo.position = Vector2((vp.x - logo.size.x) / 2, 14 if c else 24)
	# 메뉴 글자가 잔디 위에서도 잘 읽히도록 아래쪽만 살짝 어둡게
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(Style.INK, 0.0))
	g.set_color(1, Color(Style.INK, 0.32))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 256
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 그늘은 안전 영역 밖(노치 쪽)까지 화면 끝에서 끝으로
	shade.position = Vector2(-offset_left, vp.y * 0.6)
	shade.size = Vector2(get_viewport_rect().size.x, vp.y * 0.4 - offset_bottom)
	add_child(shade)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 2)
	for item in [["BTN_START", Game.set_screen.bind("map"), 40 if c else 46], ["BTN_CODEX", func(): codex_requested.emit(), 25 if c else 30], ["BTN_SETTINGS", func(): settings_requested.emit(), 25 if c else 30]]:
		menu.add_child(_menu_text(tr(item[0]), item[2], item[1]))
	if c:
		menu.add_theme_constant_override("separation", -4)
	add_child(menu)
	menu.reset_size()
	menu.position = Vector2((vp.x - menu.size.x) / 2, vp.y - menu.size.y - (18 if c else 56))
	var lang := _lang_button()
	add_child(lang)
	lang.reset_size()
	lang.position = Vector2(vp.x - lang.size.x - 24, 22)
	_version_tag(vp)

# 상자 없이 글자만 있는 메뉴 항목. 마우스를 올리면 금색.
func _menu_text(text: String, size_px: int, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", size_px)
	# 영어 글꼴(Fredoka)은 한글 글꼴보다 가늘고 작아 보여서, 메뉴에서만 조금 굵고 크게
	if TranslationServer.get_locale().begins_with("en"):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Fredoka.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
		b.add_theme_font_override("font", f)
		b.add_theme_font_size_override("font_size", size_px + 4)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Style.GOLD)
	b.add_theme_color_override("font_pressed_color", Style.GOLD)
	b.add_theme_color_override("font_outline_color", Style.INK)
	b.add_theme_constant_override("outline_size", 12)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	if cb.is_valid():
		b.pressed.connect(cb)
	b.button_down.connect(func(): Audio.sfx("ui_click"))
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
	var c := _compact()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14 if c else 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var modes := [["MODE_ARENA", "MODE_ARENA_DESC", "🃏", Style.PINK, true],
		["MODE_STORY", "MODE_STORY_DESC", "🧭", Style.SKY, false],
		["MODE_FRIENDS", "MODE_FRIENDS_DESC", "🤝", Style.GREEN, false]]
	for m in modes:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 110) if c else Vector2(330, 150)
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
		cv.offset_top = 8 if c else 14
		cv.offset_right = -18
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_child(Style.label(m[2], 30 if c else 40, Style.INK, 0))
		h.add_child(Style.label(tr(m[0]), 24 if c else 30, Style.INK))
		cv.add_child(h)
		var d := Style.label(tr(m[1]), 15 if c else 17, Style.INK_SOFT)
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
	var vs := _area()
	row.position = Vector2((vs.x - row.size.x) / 2, vs.y - row.size.y - (16 if c else 34))

func _result() -> void:
	var me := Game.me()
	var vs := _area()
	var c := _compact()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var first: bool = me.place == 1
	var t := Style.label(tr("MSG_FIRST") if first else tr("LBL_YOU_PLACED"), 30 if c else 40, Color.WHITE, 12)
	t.add_theme_color_override("font_outline_color", Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var big := Style.label(tr("LBL_PLACE") % me.place, 80 if c else 120, Style.GOLD if me.place <= 4 else Color.WHITE, 24)
	big.add_theme_color_override("font_outline_color", Style.INK)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	var sub := Style.label(tr("MSG_RESULT_SUB") if me.place <= 4 else tr("MSG_RESULT_SUB_LOSE"), 17 if c else 22, Color.WHITE, 8)
	sub.add_theme_color_override("font_outline_color", Style.INK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	add_child(v)
	v.reset_size()
	v.position = Vector2((vs.x - v.size.x) / 2, 8 if c else 20)
	# 좌측: 순위표
	var board := Style.panel()
	var bv := VBoxContainer.new()
	bv.add_child(Hud.title(tr("LBL_ROUNDS") + " %d-%d" % [Game.stage, Game.round]))
	var ps: Array = Game.players.duplicate()
	ps.sort_custom(func(a, b): return a.place < b.place)
	for p in ps:
		var r := HBoxContainer.new()
		r.add_child(Style.chip(tr("LBL_PLACE") % p.place, Style.GOLD if p.place == 1 else (Style.SKY if p.place <= 4 else Style.INK_SOFT), 14 if c else 16, Style.INK))
		r.add_child(Style.chip(p.icon, Color.html(p.color), 15 if c else 18))
		r.add_child(Style.label(tr(p.name_key), 16 if c else 20, Style.PINK if p.human else Style.INK))
		bv.add_child(r)
	board.add_child(bv)
	if c:
		bv.add_theme_constant_override("separation", 2)
	board.position = Vector2(24, 140 if c else 200)
	add_child(board)
	# 우측: 최종 라인업
	var lu := Style.panel()
	var lv := VBoxContainer.new()
	lv.add_child(Hud.title(tr("LBL_FINAL_BOARD")))
	lv.add_theme_constant_override("separation", 8)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for b in me.board:
		# 칸 폭을 고정하고 별·이름을 두 줄로 → 긴 이름끼리 붙어 보이던 문제
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -2)
		cell.custom_minimum_size.x = 90 if c else 104
		cell.add_child(Hud.thumb(b.unit.def, 52 if c else 72))
		var stars := Style.label("★".repeat(b.unit.star), 13, Style.GOLD.darkened(0.15))
		stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(stars)
		var nm := Style.label(Defs.unit_name(b.unit.def), 13 if c else 14, Style.INK)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.custom_minimum_size.x = 90 if c else 104
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.add_child(nm)
		grid.add_child(cell)
	lv.add_child(grid)
	var hand := Game.my_hand()
	if not hand.cards.is_empty():
		var hc := Style.chip(tr("HAND_" + hand.type), Color.html(Defs.HAND_BONUS[hand.type].color), 18, Style.INK)
		hc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		lv.add_child(hc)
	lu.add_child(lv)
	add_child(lu)
	lu.reset_size()
	lu.position = Vector2(vs.x - lu.size.x - 24, 140 if c else 200)
	# 하단 버튼
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var again := Style.button("🔁 " + tr("BTN_AGAIN"), Style.PINK, 24 if c else 30, func(): Game.new_game())
	again.custom_minimum_size = Vector2(230, 56) if c else Vector2(280, 76)
	row.add_child(again)
	var home := Style.button("🏠 " + tr("BTN_TITLE"), Style.PAPER, 24 if c else 30, Game.set_screen.bind("title"))
	home.custom_minimum_size = Vector2(180, 56) if c else Vector2(220, 76)
	row.add_child(home)
	add_child(row)
	row.reset_size()
	row.position = Vector2((vs.x - row.size.x) / 2, vs.y - row.size.y - (18 if c else 34))
