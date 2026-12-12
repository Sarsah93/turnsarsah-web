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
	Net.status_changed.connect(func():
		if Game.screen == "online":
			show_screen("online"))

## 이 화면이 쓸 수 있는 크기(안전 영역 안쪽)
func _area() -> Vector2:
	return size if size.x > 0 and size.y > 0 else get_viewport_rect().size

## 폰처럼 낮은 캔버스(UI 배율을 키운 경우): 글자·카드를 조금씩 줄여 한 화면에 들어가게
func _compact() -> bool:
	return _area().y < 720.0

func show_screen(s: String) -> void:
	Hud.clear(self)
	if s != "result":
		_graph_open = false
		_graph_focus = Game.me_idx
	visible = s != "game"
	match s:
		"title": _title()
		"map": _map()
		"result": _result()
		"story": _story()
		"story_result": _story_result()
		"wardrobe": _wardrobe()
		"online": _online()
		"crown": _crown()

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
	var items := [["BTN_START", Game.set_screen.bind("map"), 40 if c else 46], ["BTN_CODEX", func(): codex_requested.emit(), 30 if c else 36], ["BTN_SETTINGS", func(): settings_requested.emit(), 30 if c else 36]]
	var run := Game.saved_run()
	if not run.is_empty(): # 새로고침·종료로 끊긴 혼자 하기 판
		items.push_front(["%s · %s %d-%d" % [tr("BTN_CONTINUE"), tr("VAR_" + str(run.variant)), int(run.stage), int(run.round)], Game.continue_run, 34 if c else 40])
	for item in items:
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
	if Onboard.should_ask(): # 첫 실행: "오토배틀러 해 봤어?"
		add_child(Onboard.new())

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
		f.fallbacks = (Style.font() as FontVariation).fallbacks # 이모지·기호도 깨지지 않게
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
	var v := Style.label("v%s · %s" % [ProjectSettings.get_setting("application/config/version", "0.1.0"), BuildInfo.BUILD], 14, Color(1, 1, 1, 0.9), 6)
	v.add_theme_color_override("font_outline_color", Color(Style.INK, 0.6))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	v.reset_size()
	v.position = Vector2(vp.x - v.size.x - 20, vp.y - v.size.y - 16)
	if RatingBadge.visible_now(): # 연령 등급(심의 받은 뒤 RatingBadge.AGE)
		var rb := RatingBadge.make(13)
		add_child(rb)
		rb.reset_size()
		rb.position = Vector2(v.position.x - rb.size.x - 10, vp.y - rb.size.y - 14)

func _map() -> void:
	var top := HBoxContainer.new()
	top.position = Vector2(20, 18)
	top.add_child(Style.button("◀ " + tr("BTN_BACK"), Style.PAPER, 20, Game.set_screen.bind("title")))
	top.add_child(Style.chip(tr("LBL_CHOOSE_MAP"), Style.INK, 22))
	add_child(top)
	# 오른쪽 위: 꾸미기(옷장) — 새로 얻은 스킨이 있으면 숫자 배지
	var wb := Style.button(tr("BTN_WARDROBE"), Style.PAPER, 20, func():
		_ward_sel = ""
		Game.set_screen("wardrobe"))
	add_child(wb)
	wb.reset_size()
	wb.position = Vector2(_area().x - wb.size.x - 20, 18)
	var nn := Cosmetics.unseen_count()
	if nn > 0:
		var bd := Style.chip(str(nn), Style.PINK, 14)
		wb.add_child(bd)
		bd.reset_size()
		bd.position = Vector2(wb.size.x - bd.size.x * 0.6, -bd.size.y * 0.4)
	# 하단: 모드 카드
	var c := _compact()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14 if c else 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	# 원정을 맨 앞에: 처음 하는 사람이 튜토리얼과 함께 가장 먼저 만나도록
	var modes := [["MODE_STORY", "MODE_STORY_DESC", "compass", Style.SKY, true],
		["MODE_ARENA", "MODE_ARENA_DESC", "card", Style.PINK, true],
		["MODE_ONLINE", "MODE_ONLINE_DESC", "globe", Style.GREEN, true]]
	for m in modes:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(300, 110) if c else Vector2(330, 150)
		var col: Color = m[3]
		b.add_theme_stylebox_override("normal", Style.box(Color.WHITE, col, 22, 5, 6))
		b.add_theme_stylebox_override("hover", Style.box(Color("#fffbe8"), col, 22, 5, 6))
		b.add_theme_stylebox_override("pressed", Style.box(Color("#fff3c4"), col, 22, 5, 2))
		b.add_theme_stylebox_override("disabled", Style.box(Color("#f4f0f6"), col.lerp(Color.WHITE, 0.4), 22, 5, 2))
		if m[0] == "MODE_STORY":
			b.pressed.connect(func():
				_story_ch = -1
				_story_sel = ""
				Game.set_screen("story"))
		elif m[0] == "MODE_ONLINE":
			b.pressed.connect(func():
				Net.connect_client()
				Game.set_screen("online"))
		elif m[4]:
			b.pressed.connect(_variant_pick)
		else:
			b.disabled = true
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18
		cv.offset_top = 8 if c else 14
		cv.offset_right = -18
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(GameIcon.rect(m[2], 30 if c else 38))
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

## 그랜드 테이블 모드 고르기: 기본 / 롱 테이블 / 트리플 크라운 / 엔드리스 딜
func _variant_pick() -> void:
	Audio.sfx("ui_open")
	var c := _compact()
	var veil := ColorRect.new()
	veil.color = Color(0.12, 0.08, 0.2, 0.55)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	var pan := Style.panel(Style.PAPER, 24)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8 if c else 12)
	pan.add_child(v)
	var head := HBoxContainer.new()
	head.add_child(Style.label(tr("MODE_ARENA"), 24 if c else 30, Style.INK))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(Style.button("✕", Style.PAPER, 18, func():
		Audio.sfx("ui_close")
		veil.queue_free()))
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10 if c else 14)
	grid.add_theme_constant_override("v_separation", 10 if c else 14)
	var cols := {"classic": Style.PINK, "long": Color("#e0a03a"), "crown": Color("#d4a017"), "endless": Color("#7a5cff")}
	for key in Defs.VARIANTS:
		var vk: String = key
		if Defs.VARIANTS[vk].get("wip", false):
			continue
		var col: Color = cols[vk]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(330, 104) if c else Vector2(400, 132)
		b.add_theme_stylebox_override("normal", Style.box(Color.WHITE, col, 20, 4, 4))
		b.add_theme_stylebox_override("hover", Style.box(Color("#fffbe8"), col, 20, 4, 4))
		b.add_theme_stylebox_override("pressed", Style.box(Color("#fff3c4"), col, 20, 4, 2))
		b.pressed.connect(func():
			veil.queue_free()
			Game.start_variant(vk))
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 16
		cv.offset_top = 8 if c else 12
		cv.offset_right = -16
		cv.add_theme_constant_override("separation", 2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		var vi := GameIcon.rect(Defs.VARIANTS[vk].icon, 28 if c else 34)
		vi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(vi)
		h.add_child(Style.label(tr("VAR_" + vk), 20 if c else 24, Style.INK))
		cv.add_child(h)
		var d := Style.label(tr("VAR_%s_DESC" % vk), 13 if c else 15, Style.INK_SOFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(d)
		b.add_child(cv)
		grid.add_child(b)
	v.add_child(grid)
	v.add_child(_difficulty_row(c, func():
		pan.reset_size()
		pan.position = (_area() - pan.size) / 2))
	veil.add_child(pan)
	pan.reset_size()
	pan.position = (_area() - pan.size) / 2

const DIFF_COLORS := {"easy": "#7ad1a8", "normal": "#5ac8e0", "hard": "#ff8a3d", "nightmare": "#7a5cff", "mixed": "#ffb21e"}

## 봇 난이도: 칩 다섯 개(쉬움·보통·어려움·악몽·골고루) + 고른 난이도 설명. 고르면 설정에 저장.
func _difficulty_row(c: bool, relayout: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var fill := func(self_ref: Callable) -> void:
		for ch in box.get_children():
			ch.queue_free()
		var cur := str(Settings.get_v("difficulty"))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var lbl := Style.label(tr("LBL_DIFFICULTY"), 15 if c else 18, Style.INK)
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(lbl)
		for d in BotBrain.DIFFS + ["mixed"]:
			var dk: String = d
			var on := dk == cur
			var b := Style.button(tr("DIFF_" + dk), Style.hex(DIFF_COLORS[dk]) if on else Style.PAPER, 14 if c else 17)
			b.custom_minimum_size = Vector2(0, 34 if c else 42)
			b.pressed.connect(func():
				Audio.sfx("ui_click")
				Settings.set_v("difficulty", dk)
				self_ref.call(self_ref))
			h.add_child(b)
		box.add_child(h)
		var desc := Style.label(tr("DIFF_%s_DESC" % cur), 13 if c else 15, Style.INK_SOFT)
		box.add_child(desc)
		relayout.call_deferred()
	fill.call(fill)
	return box

## 트리플 크라운: 세트가 끝남(또는 이번 세트에서 탈락해 기다리는 중) → 왕관 현황 + 다음 세트
func _crown() -> void:
	var vs := _area()
	var c := _compact()
	var need: int = Defs.VARIANTS.crown.crowns
	var max_sets: int = Defs.VARIANTS.crown.sets
	var waiting: bool = Game.is_online() and Game.phase != "set_over"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4 if c else 10)
	var head := Style.label(tr("CROWN_SET_N") % [Game.set_no, max_sets], 22 if c else 32, Color.WHITE, 10)
	head.add_theme_color_override("font_outline_color", Style.INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var msg: String
	if waiting:
		msg = tr("CROWN_OUT_WAIT")
	elif Game.set_winner == Game.me_idx:
		msg = tr("CROWN_YOU_WON")
	elif Game.set_winner >= 0:
		msg = tr("CROWN_WINNER") % Game.pname(Game.players[Game.set_winner])
	var t := Style.label(msg, 26 if c else 40, Style.GOLD if Game.set_winner == Game.me_idx and not waiting else Color.WHITE, 12)
	t.add_theme_color_override("font_outline_color", Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	add_child(v)
	v.reset_size()
	v.position = Vector2((vs.x - v.size.x) / 2, 6 if c else 24)
	v = VBoxContainer.new() # 아래: 왕관 현황 + 버튼 (가운데 단상의 유닛이 보이게)
	v.add_theme_constant_override("separation", 4 if c else 10)
	# 왕관 현황표: 많은 순, 같으면 이번 세트 등수 순
	var pan := Style.panel(Style.PAPER, 20)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14 if c else 28)
	grid.add_theme_constant_override("v_separation", 2 if c else 8)
	var ps: Array = Game.players.duplicate()
	ps.sort_custom(func(a, b): return Game.crowns(a) > Game.crowns(b) or (Game.crowns(a) == Game.crowns(b) and (a.place if a.place > 0 else 9) < (b.place if b.place > 0 else 9)))
	for p in ps:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		r.add_child(Style.avatar(p, 13 if c else 18))
		var nl := Style.label(Game.pname(p), 14 if c else 20, Style.PINK if Game.is_me(p) else Style.INK)
		nl.custom_minimum_size.x = 88 if c else 150
		nl.clip_text = true
		r.add_child(nl)
		var cr := HBoxContainer.new()
		cr.add_theme_constant_override("separation", 0)
		for i in need:
			var got: bool = i < Game.crowns(p)
			var cl := GameIcon.rect("crown", 17 if c else 24)
			if not got:
				cl.modulate = Color(1, 1, 1, 0.18)
			elif p.idx == Game.set_winner and i == Game.crowns(p) - 1 and not waiting:
				cl.pivot_offset = Vector2(10, 12)
				var tw := cl.create_tween().set_loops()
				tw.tween_property(cl, "scale", Vector2(1.2, 1.2), 0.45).set_trans(Tween.TRANS_SINE)
				tw.tween_property(cl, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
			cr.add_child(cl)
		r.add_child(cr)
		grid.add_child(r)
	pan.add_child(grid)
	var pc := CenterContainer.new()
	pc.add_child(pan)
	v.add_child(pc)
	var rule := Style.label(tr("CROWN_RULE") % [need, max_sets], 13 if c else 17, Color.WHITE, 6)
	rule.add_theme_color_override("font_outline_color", Style.INK)
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if Game.is_online():
		row.add_child(Style.icon_chip("hourglass", tr("CROWN_NEXT_SOON" if not waiting else "CROWN_WAIT_SET"), Color.WHITE, 15 if c else 20, Style.INK))
		row.add_child(Style.button(tr("NET_LEAVE"), Style.PAPER, 16 if c else 22, func():
			Net.leave_room()
			Game.net_leave()))
	else:
		var nx := Style.button("▶ " + tr("CROWN_NEXT"), Style.PINK, 22 if c else 30, func(): Game.next_set())
		nx.custom_minimum_size = Vector2(200, 50) if c else Vector2(280, 76)
		row.add_child(nx)
		var home := Style.button(tr("BTN_TITLE"), Style.PAPER, 22 if c else 30, func(): Game.set_screen("title"))
		home.custom_minimum_size = Vector2(160, 50) if c else Vector2(220, 76)
		row.add_child(home)
	v.add_child(row)
	add_child(v)
	v.reset_size()
	v.position = Vector2((vs.x - v.size.x) / 2, vs.y - v.size.y - (8 if c else 26))

var _graph_open := false
var _graph_mode := "place"
var _graph_focus := 0

func _result() -> void:
	var me := Game.me()
	var vs := _area()
	var c := _compact()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0 if c else 4)
	var first: bool = me.place == 1
	var endless := Game.is_endless()
	var t := Style.label(tr("LBL_ENDLESS_REACHED") if endless else (tr("MSG_FIRST") if first else tr("LBL_YOU_PLACED")), 26 if c else 40, Color.WHITE, 12)
	t.add_theme_color_override("font_outline_color", Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var big := Style.label(("%d-%d" % [Game.stage, Game.round]) if endless else (tr("LBL_PLACE") % me.place), 72 if c else 120, Style.GOLD if me.place <= 4 else Color.WHITE, 24)
	big.add_theme_color_override("font_outline_color", Style.INK)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	var sub_txt := tr("MSG_RESULT_SUB") if me.place <= 4 else tr("MSG_RESULT_SUB_LOSE")
	if endless:
		sub_txt = tr("MSG_ENDLESS_NEW_BEST") if Game.endless_new_best else tr("LBL_ENDLESS_BEST") + "  " + Game.endless_label(int(Records.stat("endless_best", 0)))
	var sub := Style.label(sub_txt, 15 if c else 22, Color.WHITE, 8)
	sub.add_theme_color_override("font_outline_color", Style.INK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	# 이번 판에 새로 딴 업적
	if not Records.fresh.is_empty():
		var ach := HBoxContainer.new()
		ach.alignment = BoxContainer.ALIGNMENT_CENTER
		ach.add_child(Style.chip(tr("LBL_NEW_ACH"), Style.GOLD, 13 if c else 16, Style.INK))
		for id in Records.fresh.slice(0, 3):
			var a: Dictionary = Records.ACHIEVEMENTS.filter(func(x): return x.id == id)[0]
			ach.add_child(Style.icon_chip(a.icon, tr("ACH_" + id), Color(1, 1, 1, 0.92), 13 if c else 16, Style.INK))
		if Records.fresh.size() > 3:
			ach.add_child(Style.chip("+%d" % (Records.fresh.size() - 3), Color(1, 1, 1, 0.92), 13 if c else 16, Style.INK))
		v.add_child(ach)
	add_child(v)
	v.reset_size()
	v.position = Vector2((vs.x - v.size.x) / 2, 4 if c else 20)
	var top_y := 10.0 if c else 24.0
	# 좌측: 순위표 + 내 등수 변화(작은 그래프) + 자세히
	var board := Style.panel()
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 0 if c else 3)
	bv.add_child(Hud.title(tr("LBL_ROUNDS") + " %d-%d" % [Game.stage, Game.round], 15 if c else 18))
	var ps: Array = Game.players.duplicate()
	ps.sort_custom(func(a, b): return a.place < b.place)
	if endless: # 엔드리스 딜: 순위 대신 기록
		ps = []
		for row in [[tr("LBL_ENDLESS_NOW"), "%d-%d" % [Game.stage, Game.round]], [tr("LBL_ENDLESS_BEST"), Game.endless_label(int(Records.stat("endless_best", 0)))], [tr("LBL_ENDLESS_RUNS"), str(int(Records.stat("endless_runs", 0)))]]:
			var er := HBoxContainer.new()
			er.add_theme_constant_override("separation", 10)
			var k := Style.label(row[0], 14 if c else 19, Style.INK_SOFT)
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			er.add_child(k)
			er.add_child(Style.label(row[1], 15 if c else 21, Style.INK))
			bv.add_child(er)
	for p in ps:
		var r := HBoxContainer.new()
		r.add_child(Style.chip(tr("LBL_PLACE") % p.place, Style.GOLD if p.place == 1 else (Style.SKY if p.place <= 4 else Style.INK_SOFT), 12 if c else 16, Style.INK))
		r.add_child(Style.avatar(p, 12 if c else 18))
		r.add_child(Style.label(Game.pname(p), 14 if c else 20, Style.PINK if Game.is_me(p) else Style.INK))
		if Game.variant == "crown" and Game.crowns(p) > 0:
			r.add_child(GameIcon.row("crown", "×%d" % Game.crowns(p), 13 if c else 18, Style.GOLD.darkened(0.25), 2))
		bv.add_child(r)
	if Game.history.size() >= 2 and not endless:
		var gl := Style.label(tr("LBL_PLACE_GRAPH"), 13 if c else 16, Style.INK_SOFT)
		bv.add_child(gl)
		var g := PlaceGraph.new(Game.history, Game.players, true)
		g.focus = Game.me_idx
		g.custom_minimum_size = Vector2(180, 64) if c else Vector2(250, 110)
		bv.add_child(g)
		var more := Style.button(tr("BTN_GRAPH_DETAIL"), Style.PAPER, 13 if c else 17, func():
			_graph_open = true
			show_screen("result"))
		bv.add_child(more)
	board.add_child(bv)
	board.position = Vector2(16 if c else 24, top_y)
	add_child(board)
	# 우측: MVP + 최종 라인업
	var lu := Style.panel()
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2 if c else 8)
	var mvp := Game.mvp()
	if not mvp.is_empty():
		var mh := HBoxContainer.new()
		mh.add_theme_constant_override("separation", 8)
		var portrait := PanelContainer.new()
		var md: Dictionary = Defs.unit(mvp.def)
		portrait.add_theme_stylebox_override("panel", Style.box(Color.html(Defs.SECTOR_INFO.get(md.sector, {"sky": "#efe6ff"}).sky), Style.GOLD, 14, 3, 0))
		portrait.add_child(Hud.thumb(mvp.def, 44 if c else 72))
		mh.add_child(portrait)
		var mv := VBoxContainer.new()
		mv.add_theme_constant_override("separation", -2)
		mv.add_child(Style.chip("MVP", Style.GOLD, 12 if c else 15, Style.INK))
		mv.add_child(Style.label(Defs.unit_name(mvp.def), 15 if c else 20, Style.INK))
		var mvs := HBoxContainer.new()
		mvs.add_theme_constant_override("separation", 10)
		mvs.add_child(GameIcon.row("sword", Hud._short_num(mvp.dmg), 12 if c else 15, Style.INK_SOFT, 2))
		mvs.add_child(GameIcon.row("shield", Hud._short_num(mvp.taken), 12 if c else 15, Style.INK_SOFT, 2))
		mv.add_child(mvs)
		mh.add_child(mv)
		lv.add_child(mh)
	lv.add_child(Hud.title(tr("LBL_FINAL_BOARD"), 15 if c else 18))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4 if c else 8)
	grid.add_theme_constant_override("v_separation", 0 if c else 6)
	var cw := 52 if c else 96
	for b in me.board:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		cell.custom_minimum_size.x = cw
		cell.add_child(Hud.thumb(b.unit.def, 40 if c else 68, b.unit.get("skin", "")))
		var stars := Style.label("★".repeat(b.unit.star), 10 if c else 13, Style.GOLD.darkened(0.15))
		stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(stars)
		var nm := Style.label(Defs.unit_name(b.unit.def), 10 if c else 14, Style.INK)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.custom_minimum_size.x = cw
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.add_child(nm)
		grid.add_child(cell)
	lv.add_child(grid)
	var hand := Game.my_hand()
	if not hand.cards.is_empty():
		var hc := Style.chip(tr("HAND_" + hand.type), Color.html(Defs.HAND_BONUS[hand.type].color), 14 if c else 18, Style.INK)
		hc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		lv.add_child(hc)
	lu.add_child(lv)
	add_child(lu)
	lu.reset_size()
	lu.position = Vector2(vs.x - lu.size.x - (16 if c else 24), top_y)
	# 하단 버튼
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var online := Game.is_online()
	var again := Style.button(tr("BTN_AGAIN"), Style.PINK, 22 if c else 30, func():
		if online:
			Net.leave_room()
			Game.net_leave()
		else:
			Game.new_game())
	again.custom_minimum_size = Vector2(200, 50) if c else Vector2(280, 76)
	row.add_child(again)
	var home := Style.button(tr("BTN_TITLE"), Style.PAPER, 22 if c else 30, func():
		if online:
			Net.leave_room()
			Game.mode = "arena"
			Game.me_idx = 0
		Game.set_screen("title"))
	home.custom_minimum_size = Vector2(160, 50) if c else Vector2(220, 76)
	row.add_child(home)
	add_child(row)
	row.reset_size()
	row.position = Vector2((vs.x - row.size.x) / 2, vs.y - row.size.y - (12 if c else 34))
	if _graph_open:
		_graph_detail()

## 그래프 자세히: 8명 모두의 등수/체력 변화 + 내 유닛별 준/받은 피해
func _graph_detail() -> void:
	var c := _compact()
	var vs := _area()
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.1, 0.24, 0.6)
	dim.position = Vector2(-offset_left, -offset_top)
	dim.size = get_viewport_rect().size
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var pan := Style.panel(Style.PAPER, 24)
	var m := 10.0 if c else 30.0
	pan.position = Vector2(m, m)
	pan.size = vs - Vector2(m, m) * 2
	add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pan.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(Style.label(tr("LBL_PLACE_GRAPH"), 22 if c else 28, Style.INK))
	for md in [["place", "GRAPH_PLACE"], ["hp", "GRAPH_HP"]]:
		var on: bool = _graph_mode == md[0]
		top.add_child(Style.button(tr(md[1]), Style.GOLD if on else Color("#f1eaf6"), 15 if c else 18, func():
			_graph_mode = md[0]
			show_screen("result")))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	top.add_child(Style.button("✕", Style.PAPER, 18, func():
		_graph_open = false
		show_screen("result")))
	v.add_child(top)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	v.add_child(body)
	var g := PlaceGraph.new(Game.history, Game.players, false)
	g.mode = _graph_mode
	g.focus = _graph_focus
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(g)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.x = 250 if c else 330
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 2 if c else 4)
	sc.add_child(side)
	body.add_child(sc)
	# 누구 선을 강조할지 고르는 범례
	var lg := HFlowContainer.new()
	lg.add_theme_constant_override("h_separation", 4)
	lg.add_theme_constant_override("v_separation", 4)
	for p in Game.players:
		var on: bool = p.idx == _graph_focus
		var b := Style.icon_button(Game.face(p), "", Color.html(p.color) if on else Color(Color.html(p.color), 0.35), 14 if c else 18, func():
			_graph_focus = p.idx
			show_screen("result"))
		b.tooltip_text = Game.pname(p)
		lg.add_child(b)
	side.add_child(lg)
	side.add_child(Style.label(Game.pname(Game.players[_graph_focus]) + " · " + (tr("LBL_PLACE") % Game.players[_graph_focus].place), 15 if c else 18, Style.INK))
	# 내 유닛 피해 (판 전체 합)
	var hd := HBoxContainer.new()
	hd.add_child(Style.label(tr("LBL_DMG_METER"), 15 if c else 18, Style.INK))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(sp)
	hd.add_child(Style.label("■", 13, Color("#ff8a3d")))
	hd.add_child(Style.label(tr("LBL_DMG_DEALT"), 12 if c else 14, Style.INK_SOFT))
	hd.add_child(Style.label("■", 13, Style.SKY))
	hd.add_child(Style.label(tr("LBL_DMG_TAKEN"), 12 if c else 14, Style.INK_SOFT))
	side.add_child(hd)
	var ids: Array = Game.unit_dmg.keys()
	ids.sort_custom(func(a, b): return Game.unit_dmg[a] > Game.unit_dmg[b])
	var top_v := 1.0
	for id in ids:
		top_v = maxf(top_v, maxf(Game.unit_dmg[id], Game.unit_taken.get(id, 0.0)))
	for id in ids:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 4)
		r.add_child(Hud.thumb(id, 28 if c else 36))
		var bars := VBoxContainer.new()
		bars.add_theme_constant_override("separation", 0)
		bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Style.label(Defs.unit_name(id), 11 if c else 13, Style.INK)
		bars.add_child(nm)
		var bw := 150.0 if c else 200.0
		var d1 := HBoxContainer.new()
		d1.add_child(Hud.bar(Game.unit_dmg[id] / top_v, Color("#ff8a3d"), bw, 10, ""))
		d1.add_child(Style.label(Hud._short_num(Game.unit_dmg[id]), 11 if c else 13, Style.INK_SOFT))
		bars.add_child(d1)
		var d2 := HBoxContainer.new()
		d2.add_child(Hud.bar(Game.unit_taken.get(id, 0.0) / top_v, Style.SKY, bw, 10, ""))
		d2.add_child(Style.label(Hud._short_num(Game.unit_taken.get(id, 0.0)), 11 if c else 13, Style.INK_SOFT))
		bars.add_child(d2)
		r.add_child(bars)
		side.add_child(r)

# ───────────────────────── 원정(스토리) ─────────────────────────
var _story_ch := -1    # 보고 있는 장 (-1 = 지금 도전할 장, 0 = 훈련장)
var _story_sel := ""   # 고른 스테이지

func _story() -> void:
	var vs := _area()
	var c := _compact()
	if _story_ch < 0:
		_story_ch = Story.chapter_of(Story.frontier())
	var ch: Dictionary = Story.chapter(_story_ch)
	if _story_sel == "" or Story.chapter_of(_story_sel) != _story_ch:
		_story_sel = ch.stages[0].id
		for st in ch.stages: # 이 장에서 아직 안 깬 첫 스테이지
			if Story.is_open(st.id) and not Story.cleared(st.id):
				_story_sel = st.id
				break
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.position = Vector2(14 if c else 20, 10 if c else 18)
	top.add_child(Style.button("◀ " + tr("BTN_BACK"), Style.PAPER, 17 if c else 20, Game.set_screen.bind("map")))
	top.add_child(Style.chip(tr("LBL_STORY"), Style.INK, 18 if c else 22))
	top.add_child(Style.chip("★ %d / %d" % [Story.total_stars(), Story.max_stars()], Style.GOLD, 16 if c else 20, Style.INK))
	top.add_child(Style.icon_chip("paw", tr("LBL_STORY_UNITS") % [Story.unlocked.size(), Defs.all_units.size()], Color.WHITE, 14 if c else 18, Style.INK))
	add_child(top)
	top.reset_size()
	var y0 := top.position.y + top.size.y + (8 if c else 14)
	# 왼쪽: 장 목록
	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4 if c else 8)
	var tab_w := 196.0 if c else 270.0
	for chd in Story.chapters():
		var n: int = chd.n
		var open := Story.chapter_open(n)
		var nm: String = tr("CH_%d_NAME" % n) if n >= 6 or n == 0 else tr("SECTOR_" + chd.sector)
		var head := _chapter_head(n)
		var tail := ("" if not open else "★%d" % Story.chapter_stars(n))
		var col: Color = Style.PINK if n == 6 else Color.html(Defs.EXTRA_LANDS.legend.color if int(chd.get("season", 0)) == 2 else Defs.SECTOR_INFO[chd.sector].color)
		var on := n == _story_ch
		var b := Style.button("%s · %s  %s" % [head, nm, tail], col if on else Color.WHITE, 14 if c else 18, func():
			_story_ch = n
			_story_sel = ""
			show_screen("story"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(tab_w, 34 if c else 52)
		if on:
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_outline_color", Style.INK)
			b.add_theme_constant_override("outline_size", 6)
		if not open:
			b.modulate.a = 0.7
		tabs.add_child(b)
	tabs.position = Vector2(top.position.x, y0)
	add_child(tabs)
	# 오른쪽: 장 이야기 + 스테이지 + 고른 스테이지 자세히
	var pan := Style.panel(Style.PAPER, 22)
	var px := top.position.x + tab_w + (10 if c else 16)
	pan.position = Vector2(px, y0)
	pan.size = Vector2(vs.x - px - (12 if c else 20), vs.y - y0 - (10 if c else 20))
	add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4 if c else 10)
	pan.add_child(v)
	var ch_open := Story.chapter_open(_story_ch)
	var tl := Style.label(_chapter_head(_story_ch) + ". " + tr("CH_%d_TITLE" % _story_ch), 20 if c else 30, Style.INK)
	v.add_child(tl)
	var dl := Style.label(tr("CH_%d_DESC" % _story_ch) if ch_open else tr("LBL_CHAPTER_LOCKED"), 13 if c else 17, Style.INK_SOFT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6 if c else 12)
	for st in ch.stages:
		row.add_child(_stage_card(st, c))
	v.add_child(row)
	v.add_child(_stage_detail(Story.stage(_story_sel), c))

## 장 이름 머리말: 1~5장 / 마지막 장 / 시즌 2
func _chapter_head(n: int) -> String:
	if n == 6:
		return tr("LBL_FINAL_CHAPTER")
	if int(Story.chapter(n).get("season", 0)) > 0:
		return tr("LBL_SEASON_CHAPTER") % int(Story.chapter(n).season)
	return tr("LBL_CHAPTER") % n

## 원정 끝 장면: 마지막 스테이지를 깼을 때 [맺음말, 인사]
const STORY_ENDINGS := {"c6s1": ["STORY_ENDING", "STORY_THE_END"], "c7s5": ["STORY_S2_ENDING", "STORY_S2_THE_END"], "c8s5": ["STORY_S3_ENDING", "STORY_S3_THE_END"]}

func _stage_card(st: Dictionary, c: bool) -> Button:
	var open := Story.is_open(st.id)
	var on: bool = st.id == _story_sel
	var col: Color = Color.html(Defs.SECTOR_INFO[Story.chapter(Story.chapter_of(st.id)).sector].color)
	if st.kind == "boss" or st.kind == "final":
		col = Style.RED
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(120, 78) if c else Vector2(190, 118)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := Color("#fffbe8") if on else (Color.WHITE if open else Color("#efeaf2"))
	b.add_theme_stylebox_override("normal", Style.box(bg, Style.GOLD if on else col, 16, 4 if on else 3, 4 if open else 0))
	b.add_theme_stylebox_override("hover", Style.box(Color("#fffbe8"), Style.GOLD if on else col, 16, 4 if on else 3, 4))
	b.add_theme_stylebox_override("pressed", Style.box(Color("#fff3c4"), Style.GOLD, 16, 4, 1))
	b.pressed.connect(func():
		_story_sel = st.id
		show_screen("story"))
	b.button_down.connect(func(): Audio.sfx("ui_click"))
	var cv := VBoxContainer.new()
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 둥근 모서리(반지름 22)·굵은 테두리 안쪽으로 넉넉히
	cv.offset_left = 12 if c else 16
	cv.offset_right = -10 if c else -14
	cv.offset_top = 6 if c else 10
	cv.add_theme_constant_override("separation", -2 if c else 0)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.add_child(GameIcon.rect(Story.KIND_ICON.get(st.kind, "puzzle"), 17 if c else 22))
	h.add_child(Style.label("%d-%d" % [Story.chapter_of(st.id), Story.index_of(st.id)], 13 if c else 17, Style.INK_SOFT))
	if Story.has_run(st.id):
		h.add_child(GameIcon.rect("bookmark", 13 if c else 17))
	cv.add_child(h)
	if open:
		var nm := Style.label(tr("STG_" + st.id), 14 if c else 19, Style.INK)
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.custom_minimum_size.x = 98 if c else 160
		cv.add_child(nm)
	else:
		var lk := GameIcon.rect("lock", 16 if c else 22)
		lk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		cv.add_child(lk)
	var n := Story.stars_of(st.id)
	cv.add_child(Style.label("★".repeat(n) + "☆".repeat(3 - n), 16 if c else 22, Style.GOLD.darkened(0.1) if n > 0 else Color("#c9bfd2")))
	b.add_child(cv)
	return b

func _stage_detail(st: Dictionary, c: bool) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10 if c else 18)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var open := Story.is_open(st.id)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0 if c else 4)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(Style.label(tr("STG_" + st.id), 19 if c else 26, Style.INK))
	head.add_child(Style.chip(tr("STORY_KIND_" + st.get("label", st.kind)), Style.RED if st.kind in ["boss", "final"] else Style.SKY, 12 if c else 15))
	left.add_child(head)
	var d := Style.label(tr("STG_" + st.id + "_DESC") if open else tr("LBL_STAGE_LOCKED"), 14 if c else 18, Style.INK_SOFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(d)
	if open:
		var rows: Array = [tr("GOAL_CLEAR")]
		for g in st.goals:
			rows.append(Story.goal_text(g))
		var got := Story.stars_of(st.id)
		for i in rows.size():
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 4)
			r.add_child(Style.label("★" if i < got else "☆", 15 if c else 20, Style.GOLD.darkened(0.1) if i < got else Color("#c9bfd2")))
			r.add_child(Style.label(rows[i], 14 if c else 18, Style.INK))
			left.add_child(r)
	# 왼쪽: 이 스테이지의 주인공(대화에 처음 나오는 슈틀링, 보스전은 보스)
	var face := Defs.WILD_ID
	for who in Story.TALK.get(st.get("talk_pre", ""), []):
		if who != "narr" and who != Defs.WILD_ID:
			face = who
			break
	if st.kind == "boss":
		face = Story.chapter(Story.chapter_of(st.id)).boss
	var fsz := 104 if c else 170
	var fr := PanelContainer.new()
	var sec: String = str(st.get("sector", Story.chapter(Story.chapter_of(st.id)).sector))
	fr.add_theme_stylebox_override("panel", Style.box(Color.html(Defs.SECTOR_INFO[sec].sky), Color.html(Defs.SECTOR_INFO[sec].color), 999, 4, 0))
	fr.custom_minimum_size = Vector2(fsz, fsz)
	fr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ft := Hud.thumb(face, fsz - 14)
	if not open:
		ft.modulate = Color(0.25, 0.2, 0.32, 0.9)
	fr.add_child(ft)
	fr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.add_child(fr)
	box.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4 if c else 8)
	right.alignment = BoxContainer.ALIGNMENT_END
	var unl: Array = st.get("unlock", [])
	var rsk: String = st.get("reward_skin", "")
	if open and rsk != "": # 꾸미기 보상 (훈련장: 펫 스킨)
		right.add_child(Style.label(tr("LBL_REWARD"), 12 if c else 15, Style.INK_SOFT))
		var rk := Hud.thumb(Cosmetics.skin(rsk).unit, 56 if c else 84, rsk)
		rk.tooltip_text = tr("SKIN_" + rsk)
		right.add_child(rk)
		right.add_child(Style.label(tr("SKIN_" + rsk), 11 if c else 14, Style.INK))
	if open and not unl.is_empty():
		right.add_child(Style.label(tr("LBL_REWARD"), 12 if c else 15, Style.INK_SOFT))
		var th := HBoxContainer.new()
		th.add_theme_constant_override("separation", 0)
		for id in unl.slice(0, 5):
			var t := Hud.thumb(id, 44 if c else 64)
			if not Story.is_unlocked(id) and not Records.seen("unit", id):
				t.modulate = Color(0.25, 0.2, 0.32, 0.9) # 아직 못 만난 친구는 실루엣
			th.add_child(t)
		right.add_child(th)
	if open:
		if Story.has_run(st.id):
			right.add_child(Style.chip(tr("LBL_SAVED_RUN") % (int(Story.run.round) + 1), Style.INK, 11 if c else 14))
			var cont := Style.button("▶ " + tr("BTN_CONTINUE"), Style.PINK, 18 if c else 24, Game.start_story.bind(st.id, true))
			cont.custom_minimum_size = Vector2(150, 40) if c else Vector2(220, 58)
			right.add_child(cont)
			right.add_child(Style.button(tr("BTN_RESTART"), Style.PAPER, 13 if c else 16, Game.start_story.bind(st.id, false)))
		else:
			var go := Style.button("▶ " + tr("BTN_STORY_START"), Style.PINK, 18 if c else 24, Game.start_story.bind(st.id, false))
			go.custom_minimum_size = Vector2(150, 42) if c else Vector2(220, 62)
			right.add_child(go)
	box.add_child(right)
	return box

func _story_result() -> void:
	var vs := _area()
	var c := _compact()
	var st: Dictionary = Game.story
	var res: Dictionary = st.get("result", {})
	if res.is_empty():
		return
	var cleared: bool = res.cleared
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0 if c else 4)
	var t := Style.label(tr("MSG_STAGE_CLEAR") if cleared else tr("MSG_STAGE_FAIL"), 30 if c else 46, Style.GOLD if cleared else Color.WHITE, 12)
	t.add_theme_color_override("font_outline_color", Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := Style.label(tr("STG_" + st.id) if cleared else tr("MSG_STAGE_FAIL_SUB"), 15 if c else 22, Color.WHITE, 8)
	sub.add_theme_color_override("font_outline_color", Style.INK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	# 별 세 개: 딴 별은 차례로 톡 튀어나옴
	var sr := HBoxContainer.new()
	sr.alignment = BoxContainer.ALIGNMENT_CENTER
	sr.add_theme_constant_override("separation", 6)
	for i in 3:
		var on: bool = i < int(res.stars)
		var s := Style.label("★", 44 if c else 72, Style.GOLD if on else Color(1, 1, 1, 0.45), 14)
		s.add_theme_color_override("font_outline_color", Style.INK)
		s.custom_minimum_size = Vector2(52, 0) if c else Vector2(84, 0)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sr.add_child(s)
		if on:
			s.pivot_offset = Vector2(26, 26) if c else Vector2(42, 42)
			s.scale = Vector2.ZERO
			var tw := s.create_tween()
			tw.tween_interval(0.25 + i * 0.28)
			tw.tween_callback(func(): Audio.sfx("item_up", 1.0 + i * 0.12, 0.0, 0))
			tw.tween_property(s, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	v.add_child(sr)
	if cleared and int(res.stars) > int(res.prev) and int(res.prev) > 0:
		var nr := Style.chip(tr("LBL_NEW_RECORD"), Style.GOLD, 13 if c else 17, Style.INK)
		nr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(nr)
	add_child(v)
	v.reset_size()
	v.position = Vector2((vs.x - v.size.x) / 2, 4 if c else 18)
	var top_y := 10.0 if c else 24.0
	# 왼쪽: 별 목표 결과
	var gp := Style.panel()
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 1 if c else 5)
	gv.add_child(Hud.title(tr("LBL_STORY_GOALS"), 14 if c else 18))
	var rows: Array = [[tr("GOAL_CLEAR"), cleared]]
	var spec: Dictionary = st.spec
	for i in spec.goals.size():
		rows.append([Story.goal_text(spec.goals[i]), cleared and bool(res.met[i]) if i < res.met.size() else false])
	for r in rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(Style.label("✔" if r[1] else "✖", 14 if c else 18, Style.GREEN if r[1] else Style.INK_SOFT))
		var gl := Style.label(r[0], 12 if c else 16, Style.INK if r[1] else Style.INK_SOFT)
		gl.custom_minimum_size.x = 230 if c else 300
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(gl)
		gv.add_child(h)
	gp.add_child(gv)
	gp.position = Vector2(14 if c else 24, top_y)
	add_child(gp)
	# 오른쪽: 새 친구 / 엔딩 글
	var fresh: Array = res.get("new_units", [])
	var skins: Array = res.get("new_skins", [])
	if not fresh.is_empty() or not skins.is_empty() or (cleared and STORY_ENDINGS.has(st.id)):
		var fp := Style.panel()
		var fv := VBoxContainer.new()
		fv.add_theme_constant_override("separation", 2 if c else 6)
		if not fresh.is_empty():
			fv.add_child(Hud.title(tr("LBL_NEW_FRIENDS"), 14 if c else 18))
			var grid := GridContainer.new()
			grid.columns = 3 if fresh.size() > 2 else fresh.size()
			grid.add_theme_constant_override("h_separation", 4)
			for id in fresh:
				var cell := VBoxContainer.new()
				cell.add_theme_constant_override("separation", -4)
				cell.add_child(Hud.thumb(id, 40 if c else 64))
				var nm := Style.label(Defs.unit_name(id), 10 if c else 13, Style.INK)
				nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				nm.custom_minimum_size.x = 64 if c else 90
				nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				cell.add_child(nm)
				grid.add_child(cell)
			fv.add_child(grid)
		if not skins.is_empty():
			fv.add_child(Hud.title(tr("LBL_NEW_SKINS"), 14 if c else 18))
			var sg := HBoxContainer.new()
			sg.add_theme_constant_override("separation", 4)
			for id in skins.slice(0, 3):
				var cell := VBoxContainer.new()
				cell.add_theme_constant_override("separation", -4)
				cell.add_child(Hud.thumb(Cosmetics.skin(id).unit, 40 if c else 64, id))
				var nm := Style.label(tr("SKIN_" + id), 10 if c else 13, Style.PINK)
				nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				nm.custom_minimum_size.x = 64 if c else 90
				nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				cell.add_child(nm)
				sg.add_child(cell)
			fv.add_child(sg)
		if cleared and STORY_ENDINGS.has(st.id):
			var e := Style.label(tr(STORY_ENDINGS[st.id][0]), 15 if c else 20, Style.PINK)
			e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			e.custom_minimum_size.x = 200 if c else 280
			fv.add_child(e)
			fv.add_child(Style.label(tr(STORY_ENDINGS[st.id][1]), 12 if c else 15, Style.INK_SOFT))
		fp.add_child(fv)
		add_child(fp)
		fp.reset_size()
		fp.position = Vector2(vs.x - fp.size.x - (14 if c else 24), top_y)
	# 아래 버튼
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var nx := Story.next_stage(st.id)
	if cleared and nx != "" and Story.is_open(nx):
		var nb := Style.button("▶ " + tr("BTN_NEXT_STAGE"), Style.PINK, 20 if c else 28, Game.story_next)
		nb.custom_minimum_size = Vector2(190, 48) if c else Vector2(260, 72)
		row.add_child(nb)
	var rb := Style.button(tr("BTN_RETRY"), Style.PINK if not cleared else Style.PAPER, 18 if c else 26, Game.story_retry)
	rb.custom_minimum_size = Vector2(150, 48) if c else Vector2(210, 72)
	row.add_child(rb)
	var mb := Style.button(tr("BTN_STORY_MAP"), Style.PAPER, 18 if c else 26, func():
		_story_ch = Story.chapter_of(nx) if cleared and nx != "" and Story.is_open(nx) else Story.chapter_of(st.id)
		_story_sel = ""
		Game.set_screen("story"))
	mb.custom_minimum_size = Vector2(150, 48) if c else Vector2(210, 72)
	row.add_child(mb)
	add_child(row)
	row.reset_size()
	row.position = Vector2((vs.x - row.size.x) / 2, vs.y - row.size.y - (10 if c else 30))


# ───────────────────────── 꾸미기(옷장) ─────────────────────────
var _ward_sel := ""
## 꾸미기 필터: 진영(sector) · 얻는 곳(src: story/ach/event, 이벤트면 시즌까지) · 보유(own: owned/locked/wearing). "" = 전체
var _ward_f := {"sector": "", "src": "", "season": "", "own": "", "sort": ""}

static func ward_src_kind(sk: Dictionary) -> String:
	var src: Dictionary = sk.src
	if src.has("season"): return "event"
	if src.has("ach"): return "ach"
	if src.has("premium"): return "premium"
	return "story"

func _ward_sector(sk: Dictionary) -> String:
	return "joker" if sk.unit == Cosmetics.PET else str(Defs.unit(sk.unit).get("sector", ""))

func _ward_match(sk: Dictionary, f: Dictionary) -> bool:
	if f.sector != "" and _ward_sector(sk) != f.sector:
		return false
	if f.src != "" and ward_src_kind(sk) != f.src:
		return false
	if f.src == "event" and f.season != "" and sk.src.get("season", "") != f.season:
		return false
	match f.own:
		"owned": return Cosmetics.owned(sk.id)
		"locked": return not Cosmetics.owned(sk.id)
		"wearing": return Cosmetics.equipped_of(sk.unit) == sk.id
	return true

func _ward_filtered() -> Array:
	var out := Cosmetics.ordered().filter(func(sk): return _ward_match(sk, _ward_f))
	if _ward_f.get("sort", "") == "owned":
		# 보유 먼저: 가진 것 / 안 가진 것 두 덩어리로 나누되 각 덩어리 안의 순서(같은 유닛끼리 나란히)는 그대로
		out = out.filter(func(sk): return Cosmetics.owned(sk.id)) + out.filter(func(sk): return not Cosmetics.owned(sk.id))
	return out

## 필터 칩 한 줄 묶음: 값이 있는(그 조건에 스킨이 1개 이상인) 칩만 보여 준다
func _ward_filter_bar(c: bool, n: int) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4 if c else 6)
	var fs := 13 if c else 16
	# 진영
	var r1 := HFlowContainer.new()
	r1.add_theme_constant_override("h_separation", 5)
	r1.add_theme_constant_override("v_separation", 5)
	var secs: Array = []
	for sk in Cosmetics.SKINS:
		var se: String = Defs.unit(sk.unit).get("sector", "")
		if se != "" and not secs.has(se):
			secs.append(se)
	var order := ["meadow", "desert", "forest", "cave", "swamp", "lava", "legend", "joker"]
	secs.sort_custom(func(a, b): return order.find(a) < order.find(b))
	r1.add_child(_ward_chip(tr("WARD_F_ALL"), "sector", "", fs, Style.INK))
	for se in secs:
		var t: Dictionary = Defs.trait_def(se) if se != "joker" else {}
		var col := Color.html(t.get("color", "#7f5aa8"))
		var nm: String = tr("TRAIT_" + se) if se != "joker" else tr("SECTOR_joker")
		r1.add_child(_ward_chip(nm, "sector", se, fs, col))
	box.add_child(r1)
	# 얻는 곳 (+이벤트면 시즌) · 보유 — 묶음째로만 줄바꿈 (칩 하나만 다음 줄로 떨어지지 않게)
	var r2 := HFlowContainer.new()
	r2.add_theme_constant_override("h_separation", 14 if not c else 10)
	r2.add_theme_constant_override("v_separation", 5)
	var g_src := _ward_group()
	var kinds := {}
	for sk in Cosmetics.SKINS:
		kinds[ward_src_kind(sk)] = true
	g_src.add_child(_ward_chip(tr("WARD_F_ALL"), "src", "", fs, Style.INK))
	for k in [["story"], ["ach"], ["event"], ["premium"]]:
		if kinds.has(k[0]):
			g_src.add_child(_ward_chip(tr("WARD_F_" + k[0].to_upper()), "src", k[0], fs, Style.PINK if k[0] == "event" else Style.SKY))
	r2.add_child(g_src)
	if _ward_f.src == "event":
		var g_sea := _ward_group()
		var seasons: Array = []
		for sk in Cosmetics.SKINS:
			var sn: String = sk.src.get("season", "")
			if sn != "" and not seasons.has(sn):
				seasons.append(sn)
		for sn in seasons:
			g_sea.add_child(_ward_chip(tr("SEASON_" + sn), "season", sn, fs, Style.PINK))
		r2.add_child(g_sea)
	var g_own := _ward_group()
	for o in [["", "WARD_F_ALL"], ["owned", "WARD_F_OWNED"], ["locked", "WARD_F_LOCKED"], ["wearing", "WARD_F_WEARING"]]:
		g_own.add_child(_ward_chip(tr(o[1]), "own", o[0], fs, Style.GREEN))
	r2.add_child(g_own)
	var g_sort := _ward_group()
	g_sort.add_child(_ward_chip("⇅ " + tr("WARD_SORT_OWNED"), "sort", "" if _ward_f.get("sort", "") == "owned" else "owned", fs, Style.GOLD, _ward_f.get("sort", "") == "owned"))
	g_sort.add_child(Style.chip(tr("WARD_F_COUNT") % n, Style.GOLD, fs, Style.INK))
	r2.add_child(g_sort)
	box.add_child(r2)
	return box

func _ward_group() -> HBoxContainer:
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 5)
	return g


## 누르면 켜지는 필터 칩. 켜진 칩은 색이 차고, 꺼진 칩은 흰 바탕
func _ward_chip(text: String, key: String, val: String, fs: int, col: Color, force_on = null) -> Button:
	var on: bool = _ward_f.get(key, "") == val if force_on == null else bool(force_on) # 토글 칩(정렬)은 force_on 으로 켜짐 표시
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	var fg := Color.WHITE if on and col.get_luminance() < 0.62 else Style.INK
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, fg)
	var bg := col if on else Color.WHITE
	for st in [["normal", bg, 2], ["hover", bg.lightened(0.12) if on else Color("#fffbe8"), 2], ["pressed", bg.darkened(0.08), 0]]:
		var sb := Style.box(st[1], Style.INK if on else Color("#c9bfd8"), 12, 3 if on else 2, st[2])
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		b.add_theme_stylebox_override(st[0], sb)
	b.custom_minimum_size = Vector2(0, 34 if _compact() else 40) # 손가락으로 누르기 쉬운 높이
	b.pressed.connect(func():
		_ward_f[key] = val
		if key == "src" and val != "event":
			_ward_f.season = ""
		var shown := _ward_filtered()
		if not shown.is_empty() and not shown.any(func(sk): return sk.id == _ward_sel):
			_ward_sel = shown[0].id
		Audio.sfx("ui_click")
		show_screen("wardrobe"))
	return b

func _wardrobe() -> void:
	var vs := _area()
	var c := _compact()
	if _ward_sel == "":
		_ward_sel = Cosmetics.SKINS[0].id
		for sk in Cosmetics.SKINS: # 새로 얻은 스킨부터 보여 준다
			if Cosmetics.owned(sk.id) and not Cosmetics.seen.has(sk.id):
				_ward_sel = sk.id
				break
	var owned_n := Cosmetics.SKINS.filter(func(sk): return Cosmetics.owned(sk.id)).size()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.position = Vector2(14 if c else 20, 10 if c else 18)
	top.add_child(Style.button("◀ " + tr("BTN_BACK"), Style.PAPER, 17 if c else 20, Game.set_screen.bind("map")))
	top.add_child(Style.chip(tr("BTN_WARDROBE"), Style.INK, 18 if c else 22))
	top.add_child(Style.icon_chip("shirt", "%d / %d" % [owned_n, Cosmetics.SKINS.size()], Style.GOLD, 16 if c else 20, Style.INK))
	add_child(top)
	top.reset_size()
	var y0 := top.position.y + top.size.y + (8 if c else 14)
	var side_w := 262.0 if c else 420.0
	var gap := 10.0 if c else 16.0
	var mx := top.position.x
	# 왼쪽: 스킨 칸 목록 (스크롤)
	var left := Style.panel(Style.PAPER, 22)
	left.position = Vector2(mx, y0)
	left.size = Vector2(vs.x - mx * 2 - side_w - gap, vs.y - y0 - (10 if c else 20))
	add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6 if c else 10)
	left.add_child(lv)
	var shown := _ward_filtered()
	lv.add_child(_ward_filter_bar(c, shown.size()))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sc)
	var cw := 104.0 if c else 150.0
	var grid := GridContainer.new()
	grid.columns = maxi(1, int((left.size.x - 30) / (cw + 8)))
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	for sk in shown: # 같은 유닛 스킨끼리 나란히
		grid.add_child(_skin_cell(sk, cw, c))
	if shown.is_empty():
		var em := Style.label(tr("WARD_F_EMPTY"), 15 if c else 20, Style.INK_SOFT)
		em.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		em.custom_minimum_size = Vector2(left.size.x - 60, 0)
		grid.add_child(em)
	# 오른쪽: 고른 스킨 크게 + 입히기
	var sk: Dictionary = Cosmetics.skin(_ward_sel)
	var own := Cosmetics.owned(sk.id)
	if own:
		Cosmetics.mark_seen(sk.id)
	var right := Style.panel(Style.PAPER, 22)
	right.position = Vector2(vs.x - mx - side_w, y0)
	right.size = Vector2(side_w, vs.y - y0 - (10 if c else 20))
	add_child(right)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2 if c else 8)
	right.add_child(v)
	var stage := PanelContainer.new()
	var sky: String = Defs.SECTOR_INFO.get(_ward_sector(sk), {"sky": "#efe6ff"}).sky
	stage.add_theme_stylebox_override("panel", Style.box(Color.html(sky), Style.INK, 18, 3, 0))
	var big := Hud.thumb(sk.unit, 168 if c else 250, sk.id)
	if not own:
		big.modulate = Color(0.25, 0.22, 0.32, 0.9) # 아직 없으면 실루엣
	stage.add_child(big)
	v.add_child(stage)
	var nm := Style.label(tr("SKIN_" + sk.id), 17 if c else 26, Style.INK)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var un := Style.label(tr("LBL_PET") if sk.unit == Cosmetics.PET else (tr("NAME_WILDY") if sk.unit == Defs.WILD_ID else Defs.unit_name(sk.unit)), 13 if c else 17, Style.INK_SOFT)
	un.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(un)
	var wearing: bool = Cosmetics.equipped_of(sk.unit) == sk.id
	if own:
		var b := Style.button(("✓ " + tr("LBL_WEARING") + " · " + tr("BTN_TAKE_OFF")) if wearing else tr("BTN_WEAR"), Style.GREEN if not wearing else Style.PAPER, 16 if c else 22, func():
			Cosmetics.equip(sk.unit, "" if wearing else sk.id)
			Audio.sfx("item_up" if not wearing else "ui_click")
			Audio.babble(Defs.WILD_ID if sk.unit == Cosmetics.PET else sk.unit, "happy")
			show_screen("wardrobe"))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
	else:
		var how := Style.label(Cosmetics.source_text(sk.id), 13 if c else 18, Style.PINK)
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(how)
	var note := Style.label(tr("LBL_SKIN_NOTE") + ("" if c else "\n" + tr("LBL_PREMIUM_SOON")), 11 if c else 14, Style.INK_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)

func _skin_cell(sk: Dictionary, cw: float, c: bool) -> Button:
	var own := Cosmetics.owned(sk.id)
	var on: bool = sk.id == _ward_sel
	var wearing: bool = Cosmetics.equipped_of(sk.unit) == sk.id
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(cw, cw + (22 if c else 30))
	var border := Style.PINK if on else (Style.GREEN if wearing else Style.INK)
	b.add_theme_stylebox_override("normal", Style.box(Color.WHITE if own else Color("#f1ecf5"), border, 16, 4 if on else 3, 3))
	b.add_theme_stylebox_override("hover", Style.box(Color("#fffbe8"), border, 16, 4 if on else 3, 3))
	b.add_theme_stylebox_override("pressed", Style.box(Color("#fff3c4"), border, 16, 4 if on else 3, 1))
	b.pressed.connect(func():
		_ward_sel = sk.id
		Audio.sfx("ui_click")
		show_screen("wardrobe"))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Hud.thumb(sk.unit, int(cw - 12), sk.id)
	if not own:
		t.modulate = Color(0.25, 0.22, 0.32, 0.85)
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(t)
	var l := Style.label(tr("SKIN_" + sk.id), 11 if c else 14, Style.INK if own else Style.INK_SOFT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = cw - 10
	v.add_child(l)
	b.add_child(v)
	var tag := ""
	var tag_col := Style.INK
	if not own:
		tag = "lock"
		tag_col = Style.INK_SOFT
	elif wearing:
		tag = "✓"
		tag_col = Style.GREEN
	elif not Cosmetics.seen.has(sk.id):
		tag = tr("LBL_SKIN_NEW")
		tag_col = Style.PINK
	if tag != "":
		var ch := Style.icon_chip("lock", "", tag_col, 11 if c else 13) if tag == "lock" else Style.chip(tag, tag_col, 11 if c else 13)
		b.add_child(ch)
		ch.position = Vector2(4, 4)
	return b


# ───────────────────────── 온라인 대전 (대기실) ─────────────────────────
var _code_text := ""

func _online() -> void:
	var vs := _area()
	var c := _compact()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.position = Vector2(14 if c else 20, 10 if c else 18)
	top.add_child(Style.button("◀ " + tr("BTN_BACK"), Style.PAPER, 17 if c else 20, func():
		Net.leave_room()
		Net.disconnect_client()
		Game.set_screen("map")))
	top.add_child(Style.chip(tr("MODE_ONLINE"), Style.INK, 18 if c else 22))
	var st: Array = {"online": ["dot_green", tr("NET_ONLINE")], "connecting": ["dot_yellow", tr("NET_CONNECTING")],
		"error": ["dot_red", tr("NET_OFFLINE")], "offline": ["dot_grey", tr("NET_OFFLINE")]}.get(Net.status, ["dot_grey", ""])
	top.add_child(Style.icon_chip(st[0], st[1], Color.WHITE, 14 if c else 18, Style.INK))
	if Net.status in ["error", "offline"]:
		top.add_child(Style.button("↻ " + tr("NET_RETRY"), Style.GOLD, 15 if c else 18, func(): Net.connect_client()))
	add_child(top)
	top.reset_size()
	var y0 := top.position.y + top.size.y + (8 if c else 16)
	var pw := minf(vs.x - 40, 760.0 if c else 980.0)
	var pan := Style.panel(Style.PAPER, 22)
	pan.position = Vector2((vs.x - pw) / 2, y0)
	pan.custom_minimum_size.x = pw
	add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8 if c else 14)
	pan.add_child(v)
	if Net.lobby.is_empty():
		_online_menu(v, c)
	else:
		_online_lobby(v, c)
	if Net.error_key != "":
		var e := Style.label(tr(Net.error_key), 14 if c else 18, Style.RED)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(e)
	# 내용 높이에 맞추고 남은 공간 가운데에
	pan.reset_size()
	pan.position.y = y0 + maxf(0.0, (vs.y - y0 - pan.size.y) * 0.35)

func _line_edit(text: String, max_len: int, w: float, fs: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.max_length = max_len
	e.custom_minimum_size = Vector2(w, 0)
	e.add_theme_font_size_override("font_size", fs)
	e.add_theme_color_override("font_color", Style.INK)
	e.add_theme_color_override("font_placeholder_color", Color(Style.INK_SOFT, 0.6))
	e.add_theme_color_override("caret_color", Style.PINK)
	for st in ["normal", "read_only"]:
		var b := Style.box(Color.WHITE, Style.INK, 12, 3, 0)
		b.content_margin_left = 16
		b.content_margin_right = 16
		b.content_margin_top = 4
		b.content_margin_bottom = 4
		e.add_theme_stylebox_override(st, b)
	var f := Style.box(Color("#fffbe8"), Style.PINK, 12, 3, 0)
	f.content_margin_left = 16
	f.content_margin_right = 16
	f.content_margin_top = 4
	f.content_margin_bottom = 4
	e.add_theme_stylebox_override("focus", f)
	return e

func _online_menu(v: VBoxContainer, c: bool) -> void:
	var on := Net.is_client()
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 8)
	nr.alignment = BoxContainer.ALIGNMENT_CENTER
	nr.add_child(Style.label(tr("NET_NAME"), 16 if c else 20, Style.INK))
	var ne := _line_edit(Net.nickname(), Net.NAME_MAX, 200 if c else 280, 16 if c else 20)
	ne.text_changed.connect(func(t: String): Settings.set_v("nickname", t.strip_edges()))
	var bad_lbl := Style.label(tr("NET_NAME_BAD"), 13 if c else 16, Style.hex("#e0457b"))
	bad_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bad_lbl.visible = false
	ne.focus_exited.connect(func(): # 쓸 수 없는 글자·말은 빼고 보여 준다 (서버도 똑같이 거른다)
		var cl := Net.clean_name(ne.text)
		bad_lbl.visible = NameFilter.bad(cl)
		if bad_lbl.visible:
			cl = "Player%d" % (randi() % 9000 + 1000)
		if cl != ne.text.strip_edges():
			ne.text = cl
			Settings.set_v("nickname", cl))
	nr.add_child(ne)
	v.add_child(nr)
	v.add_child(bad_lbl)
	var vr := HBoxContainer.new() # 어떤 모드로 할지 (빠른 대전은 같은 모드끼리만 묶인다)
	vr.add_theme_constant_override("separation", 6 if c else 10)
	vr.alignment = BoxContainer.ALIGNMENT_CENTER
	for key in Defs.ONLINE_VARIANTS:
		var vk: String = key
		var sel: bool = Net.variant == vk
		var vb := Style.icon_button(Defs.VARIANTS[vk].icon, tr("VAR_" + vk), Style.GOLD if sel else Color.WHITE, 15 if c else 19, func():
			Net.variant = vk
			show_screen("online"))
		if not sel:
			vb.modulate.a = 0.75
		vr.add_child(vb)
	v.add_child(vr)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12 if c else 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for it in [["bolt", "NET_QUICK", "NET_QUICK_DESC", Style.PINK, func(): Net.quick_match()],
			["house", "NET_CREATE", "NET_CREATE_DESC", Style.SKY, func(): Net.create_room()]]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 92) if c else Vector2(340, 130)
		var col: Color = it[3]
		b.add_theme_stylebox_override("normal", Style.box(Color.WHITE, col, 20, 5, 6))
		b.add_theme_stylebox_override("hover", Style.box(Color("#fffbe8"), col, 20, 5, 6))
		b.add_theme_stylebox_override("pressed", Style.box(Color("#fff3c4"), col, 20, 5, 2))
		b.add_theme_stylebox_override("disabled", Style.box(Color("#f4f0f6"), col.lerp(Color.WHITE, 0.5), 20, 5, 2))
		b.disabled = not on
		b.pressed.connect(it[4])
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 16
		cv.offset_top = 8 if c else 14
		cv.offset_right = -16
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(GameIcon.rect(it[0], 26 if c else 34))
		h.add_child(Style.label(tr(it[1]), 22 if c else 28, Style.INK))
		cv.add_child(h)
		var d := Style.label(tr(it[2]), 13 if c else 16, Style.INK_SOFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(d)
		b.add_child(cv)
		if not on:
			b.modulate.a = 0.6
		row.add_child(b)
	v.add_child(row)
	var jr := HBoxContainer.new()
	jr.add_theme_constant_override("separation", 8)
	jr.alignment = BoxContainer.ALIGNMENT_CENTER
	jr.add_child(Style.label(tr("NET_CODE"), 16 if c else 20, Style.INK))
	var ce := _line_edit(_code_text, 4, 110 if c else 150, 18 if c else 22)
	ce.placeholder_text = "ABCD"
	ce.text_changed.connect(func(t: String): _code_text = t.to_upper())
	ce.text_submitted.connect(func(t: String): Net.join_room(t))
	jr.add_child(ce)
	var jb := Style.button(tr("NET_JOIN"), Style.GOLD, 16 if c else 20, func(): Net.join_room(_code_text))
	jb.disabled = not on
	jr.add_child(jb)
	v.add_child(jr)
	var note := Style.label(tr("NET_BOT_NOTE"), 12 if c else 15, Style.INK_SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 640 if c else 860 # 줄바꿈 글은 폭을 정해 줘야 높이가 제대로 잡힘
	v.add_child(note)
	var sv := Style.label(tr("NET_SERVER") % Net.server_url(), 11 if c else 13, Color(Style.INK_SOFT, 0.7))
	sv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sv)

func _online_lobby(v: VBoxContainer, c: bool) -> void:
	var lb: Dictionary = Net.lobby
	var priv: bool = lb.get("private", false)
	var t := Style.label((tr("NET_ROOM_CODE") % lb.code) if priv else tr("NET_QUICK"), 24 if c else 34, Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := Style.label(tr("NET_SHARE_CODE") if priv else tr("NET_QUICK_WAIT"), 13 if c else 17, Style.INK_SOFT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var vk: String = lb.get("variant", "classic")
	var vc := CenterContainer.new()
	vc.add_child(Style.icon_chip(Defs.VARIANTS.get(vk, Defs.VARIANTS.classic).icon, tr("VAR_" + vk) + " · " + tr("VAR_%s_DESC" % vk), Color("#fff3c4"), 13 if c else 16, Style.INK))
	v.add_child(vc)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8 if c else 12)
	grid.add_theme_constant_override("v_separation", 6 if c else 10)
	var ps: Array = lb.get("players", [])
	for i in 8:
		var filled := i < ps.size()
		var txt: String = (String(ps[i].name) + ("  (%s)" % tr("NET_HOST") if ps[i].get("host", false) and priv else "")) if filled else tr("NET_EMPTY_SEAT")
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", Style.box(Color.WHITE if filled else Color("#f1ecf5"), Style.INK if filled else Color(Style.INK, 0.3), 14, 3 if filled else 2, 0))
		chip.custom_minimum_size = Vector2(150 if c else 210, 34 if c else 48)
		var l := Style.label(txt, 14 if c else 18, Style.INK if filled else Style.INK_SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		chip.add_child(l)
		grid.add_child(chip)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	v.add_child(gc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if not priv and float(lb.get("countdown", -1.0)) >= 0.0:
		row.add_child(Style.icon_chip("hourglass", tr("NET_STARTS_IN") % ceili(float(lb.countdown)), Style.GOLD, 16 if c else 20, Style.INK))
	elif priv and lb.get("host", false):
		row.add_child(Style.button("▶ " + tr("NET_START_NOW"), Style.PINK, 18 if c else 24, func(): Net.start_room()))
	elif priv:
		row.add_child(Style.icon_chip("hourglass", tr("NET_WAIT_HOST"), Color.WHITE, 15 if c else 18, Style.INK))
	row.add_child(Style.button(tr("NET_LEAVE"), Style.PAPER, 16 if c else 20, func(): Net.leave_room()))
	v.add_child(row)
