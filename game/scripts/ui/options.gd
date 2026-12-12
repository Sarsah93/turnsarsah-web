# 설정 창 + 일시정지 창 (타이틀의 [설정], 게임 중 ⏸ 버튼)
# 화면 전체를 덮는 막 위에 가운데 패널. 내용이 길면 스크롤.
class_name Options
extends Control

signal locale_requested(loc: String)

var _mode := ""          # "" 닫힘 / "settings" / "pause" / "confirm_quit" / "confirm_reset" / "credits"
var _back := ""          # 설정 창을 닫을 때 돌아갈 창 (일시정지에서 열었으면 "pause")
var _guide_back := ""    # 가이드를 닫을 때 돌아갈 창 ("pause" / "settings")

## 게임 가이드: 키 → GUIDE_<키>_T 제목, GUIDE_<키>_D 본문
const GUIDE := ["GOAL", "HAND", "TRAITS", "MERGE", "OWNED", "JOKER", "ROLE", "GOLD", "GATE", "ITEMS", "BOON"]
var _toast := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	Settings.changed.connect(func(): if _mode == "settings": _build())

## 안전장치: 창 없이 게임만 멈춰 있는 일이 없게 (멈춤은 이 창이 열려 있을 때만)
func _process(_dt: float) -> void:
	if Game.paused and not is_open():
		Game.set_paused(false)

func is_open() -> bool:
	return _mode != ""

func open_settings(from := "") -> void:
	_back = from
	_toast = ""
	_open("settings")

func open_pause() -> void:
	if Game.screen != "game" or Game.phase == "result":
		return
	if not Game.is_online(): # 온라인은 다른 사람과 함께 흘러가므로 멈추지 않고 메뉴만 연다
		Game.set_paused(true)
	_open("pause")

func open_guide(from: String) -> void:
	_guide_back = from
	_open("guide")

func close() -> void:
	if _mode == "guide" and _guide_back != "":
		_open(_guide_back)
		return
	if _mode == "settings" and _back == "pause":
		_open("pause")
		return
	_mode = ""
	Audio.sfx("ui_close")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clear()
	Game.set_paused(false)

func _open(m: String) -> void:
	if _mode == "":
		Audio.sfx("ui_open")
	_mode = m
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _unhandled_input(e: InputEvent) -> void:
	# PC: Esc 로 일시정지 / 닫기,  안드로이드: 뒤로 가기 버튼
	if e.is_action_pressed("ui_cancel"):
		if is_open():
			close()
		elif Game.screen == "game":
			open_pause()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_open():
			close()
		elif Game.screen == "game":
			open_pause()
	# 게임 중 앱이 뒤로 가면 자동 일시정지 (전화·알림으로 판을 망치지 않게)
	if what == NOTIFICATION_APPLICATION_PAUSED and Game.screen == "game" and not is_open():
		open_pause()

func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()

func _compact() -> bool:
	return size.y < 700

# ───────────────────────── 만들기 ─────────────────────────
func _build() -> void:
	_clear()
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.1, 0.24, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	# 바깥(어두운 막)을 누르면 닫기 = 게임 재개 (확인 창은 실수 방지로 제외)
	dim.gui_input.connect(func(e: InputEvent):
		if _mode in ["pause", "settings", "credits", "guide", "privacy"] and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	var c := _compact()
	var pan := Style.panel(Style.PAPER, 24)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8 if c else 12)
	pan.add_child(v)
	add_child(pan)
	match _mode:
		"pause": _pause(v)
		"settings": _settings(v)
		"confirm_quit": _confirm(v, "MSG_QUIT_ONLINE" if Game.is_online() else "MSG_QUIT_CONFIRM", func(): _quit_to_menu())
		"confirm_reset": _confirm(v, "OPT_CONFIRM_RESET", func():
			Settings.reset_progress()
			_toast = tr("OPT_RESET_DONE")
			_open("settings"))
		"credits": _credits(v)
		"privacy": _privacy(v)
		"guide": _guide(v)
	pan.reset_size()
	var maxh := size.y - 24
	if pan.size.y > maxh:
		pan.size.y = maxh
	pan.position = ((size - pan.size) / 2).round()

func _head(v: VBoxContainer, text: String) -> void:
	var t := Style.label(text, 26 if _compact() else 32, Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

func _big(text: String, bg: Color, cb: Callable) -> Button:
	var b := Style.button(text, bg, 22 if _compact() else 24, cb)
	b.custom_minimum_size = Vector2(300, 50 if _compact() else 58)
	return b

func _pause(v: VBoxContainer) -> void:
	_head(v, tr("PAUSE_ONLINE") if Game.is_online() else tr("PAUSE_TITLE"))
	v.add_child(_big("▶ " + tr("BTN_RESUME"), Style.GOLD, close))
	v.add_child(_big(tr("BTN_SETTINGS"), Style.PAPER, func(): open_settings("pause")))
	v.add_child(_big(tr("BTN_GUIDE"), Style.PAPER, func(): open_guide("pause")))
	v.add_child(_big(tr("BTN_QUIT_MENU"), Color("#ffe1e5"), func(): _open("confirm_quit")))

func _confirm(v: VBoxContainer, key: String, yes: Callable) -> void:
	var t := Style.label(tr(key), 20 if _compact() else 22, Style.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size.x = 380
	v.add_child(t)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	var back := "pause" if _mode == "confirm_quit" else "settings"
	var no := Style.button(tr("BTN_NO"), Style.PAPER, 20, func(): _open(back))
	no.custom_minimum_size = Vector2(150, 50)
	row.add_child(no)
	var ok := Style.button(tr("BTN_YES"), Color("#ffb3bd"), 20, yes)
	ok.custom_minimum_size = Vector2(150, 50)
	row.add_child(ok)
	v.add_child(row)

func _quit_to_menu() -> void:
	_mode = ""
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clear()
	if Game.is_online(): # 내 자리는 서버에서 봇이 이어서 둔다
		Net.leave_room()
		Game.net_leave()
		return
	Game.quit_to_menu()

func _credits(v: VBoxContainer) -> void:
	_head(v, tr("OPT_CREDITS"))
	var t := Style.label(tr("CREDITS_TEXT"), 18, Style.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size.x = 420
	v.add_child(t)
	v.add_child(_big(tr("BTN_BACK"), Style.PAPER, func(): _open("settings")))

## 개인정보 처리방침(게임 안에서 늘 같은 글). 웹 주소가 정해지면 아래에 열기 단추.
func _privacy(v: VBoxContainer) -> void:
	var c := _compact()
	_head(v, tr("OPT_PRIVACY"))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(560 if c else 680, minf(size.y - (150 if c else 200), 560))
	var t := Style.label(tr("PRIVACY_TEXT"), 14 if c else 16, Style.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(t)
	v.add_child(sc)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	if Telemetry.POLICY_URL != "":
		row.add_child(Style.button(tr("OPT_PRIVACY_WEB"), Style.PAPER, 18, func(): OS.shell_open(Telemetry.POLICY_URL)))
	row.add_child(_big(tr("BTN_BACK"), Style.PAPER, func(): _open("settings")))
	v.add_child(row)

func _guide(v: VBoxContainer) -> void:
	var c := _compact()
	var top := HBoxContainer.new()
	var t := Style.label(tr("BTN_GUIDE"), 26 if c else 32, Style.INK)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(Style.button("✕", Style.PAPER, 18, close))
	v.add_child(top)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var w := 600 if c else 700
	sc.custom_minimum_size = Vector2(w, minf(size.y - (110 if c else 150), 640))
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8 if c else 10)
	sc.add_child(body)
	v.add_child(sc)
	for g in GUIDE:
		var card := PanelContainer.new()
		var sb := Style.box(Color("#fffaf2"), Color("#eadff0"), 14, 2, 0)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", sb)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)
		cv.add_child(Style.label(tr("GUIDE_%s_T" % g), 19 if c else 21, Style.INK))
		var d := Style.label(_guide_text(g), 15 if c else 17, Style.INK_SOFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = w - 60
		cv.add_child(d)
		body.add_child(card)

## 본문 속 수치는 실제 값에서 채운다(밸런스를 바꿔도 가이드가 틀리지 않게)
func _guide_text(k: String) -> String:
	var txt := tr("GUIDE_%s_D" % k)
	match k:
		"MERGE": return txt % Defs.MERGE_GOLD
		"OWNED": return txt % Defs.OWNED3_ODDS
		"JOKER": return txt % Defs.JOKER_SUB_MAX_COST
		"GOLD": return txt % Defs.REROLL_COST
	return txt

func _settings(v: VBoxContainer) -> void:
	var c := _compact()
	var top := HBoxContainer.new()
	var t := Style.label(tr("BTN_SETTINGS"), 26 if c else 32, Style.INK)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(Style.button("✕", Style.PAPER, 18, close))
	v.add_child(top)
	if _toast != "":
		v.add_child(Style.chip(_toast, Style.GREEN, 15))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(560 if c else 640, minf(size.y - (130 if c else 170), 620))
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6 if c else 8)
	sc.add_child(body)
	v.add_child(sc)
	# 소리
	_section(body, tr("OPT_SOUND"))
	_slider(body, "OPT_VOL_MASTER", "vol_master")
	_slider(body, "OPT_VOL_BGM", "vol_bgm")
	_slider(body, "OPT_VOL_SFX", "vol_sfx")
	_slider(body, "OPT_VOL_VOICE", "vol_voice")
	# 게임
	_section(body, tr("OPT_GAME"))
	var langs: Array = []
	for l in Screens.LOCALES:
		langs.append([l[0], l[1]])
	_choice(body, "BTN_LANGUAGE", "lang", langs, TranslationServer.get_locale(), func(val):
		Settings.set_v("lang", val)
		locale_requested.emit(val))
	_choice(body, "OPT_SPEED", "speed", [[1.0, "x1"], [2.0, "x2"], [4.0, "x4"]], null, Callable(), "OPT_SPEED_ONLINE")
	_choice(body, "LBL_DIFFICULTY", "difficulty", [["easy", tr("DIFF_easy")], ["normal", tr("DIFF_normal")], ["hard", tr("DIFF_hard")], ["nightmare", tr("DIFF_nightmare")], ["mixed", tr("DIFF_mixed")]])
	_toggle(body, "OPT_DMG_METER", "dmg_meter")
	_toggle(body, "OPT_VIBRATION", "vibration")
	_choice(body, "OPT_FX", "fx_reduced", [[false, tr("OPT_FX_FULL")], [true, tr("OPT_FX_REDUCED")]])
	# 화면·성능
	_section(body, tr("OPT_DISPLAY"))
	_choice(body, "OPT_FPS", "fps", [[0, tr("OPT_FPS_AUTO")], [60, "60"], [30, "30"]])
	_toggle(body, "OPT_LOW_END", "low_end", "OPT_LOW_END_HINT")
	_toggle(body, "OPT_COLORBLIND", "colorblind", "OPT_COLORBLIND_HINT")
	_land_icons(body)
	_pic_slider(body, "OPT_BRIGHTNESS", "brightness", 0.5, 1.2)
	_pic_slider(body, "OPT_CONTRAST", "contrast", 0.6, 1.3)
	_pic_slider(body, "OPT_SATURATION", "saturation", 0.3, 1.3)
	# 기록
	_section(body, tr("OPT_DATA"))
	_choice(body, "OPT_ANALYTICS", "analytics", [[true, tr("OPT_ON")], [false, tr("OPT_OFF")]], null, func(val):
		Telemetry.set_enabled(val)
		_build(), "OPT_ANALYTICS_HINT")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(Style.button(tr("OPT_TUT_RESET"), Style.PAPER, 16, func():
		Tutorial.reset_all()
		_toast = tr("OPT_TUT_RESET_DONE")
		_build()))
	row.add_child(Style.button(tr("OPT_DATA_RESET"), Color("#ffe1e5"), 16, func(): _open("confirm_reset")))
	row.add_child(Style.button(tr("OPT_CREDITS"), Style.PAPER, 16, func(): _open("credits")))
	row.add_child(Style.button(tr("OPT_PRIVACY"), Style.PAPER, 16, func(): _open("privacy")))
	row.add_child(Style.button(tr("BTN_GUIDE"), Style.PAPER, 16, func(): open_guide("settings")))
	body.add_child(row)

func _section(body: VBoxContainer, text: String) -> void:
	var l := Style.label(text, 18 if _compact() else 20, Style.INK_SOFT)
	body.add_child(l)

func _row(body: VBoxContainer, key: String, hint := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", -2)
	lv.custom_minimum_size.x = 210 if _compact() else 240
	lv.add_child(Style.label(tr(key), 18 if _compact() else 20, Style.INK))
	if hint != "":
		var h := Style.label(tr(hint), 12 if _compact() else 13, Style.INK_SOFT)
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.custom_minimum_size.x = lv.custom_minimum_size.x
		lv.add_child(h)
	row.add_child(lv)
	body.add_child(row)
	return row

func _slider(body: VBoxContainer, key: String, sk: String) -> void:
	var row := _row(body, key)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Settings.get_v(sk))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 30
	s.focus_mode = Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider", Style.box(Color("#efe6f5"), Style.INK, 8, 2, 0))
	var fill := Style.box(Style.PINK, Style.INK, 8, 2, 0)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var pct := Style.label("%d%%" % roundi(s.value * 100), 16, Style.INK_SOFT)
	pct.custom_minimum_size.x = 52
	# 켜기/끄기: 음량 값은 그대로 두고 소리만 끈다 → 다시 켜면 원래 크기로
	var mk := sk.replace("vol_", "mute_")
	var muted := bool(Settings.get_v(mk))
	var tb := Style.icon_button("speaker_off" if muted else "speaker", "", Style.PAPER if muted else Style.GOLD, 20, func(): Settings.set_v(mk, not bool(Settings.get_v(mk))))
	tb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tb.custom_minimum_size = Vector2(52, 34)
	tb.tooltip_text = tr("OPT_SOUND_ON") if muted else tr("OPT_SOUND_OFF")
	row.add_child(tb)
	if muted:
		s.modulate.a = 0.4
		pct.modulate.a = 0.4
	s.value_changed.connect(func(val: float):
		pct.text = "%d%%" % roundi(val * 100)
		Settings.values[sk] = val
		Settings.apply())
	s.drag_ended.connect(func(_c: bool): Settings.save_cfg())
	row.add_child(s)
	row.add_child(pct)

## 화면 보정 슬라이더 (100% = 기본). ↺ 로 기본값 복귀
func _pic_slider(body: VBoxContainer, key: String, sk: String, lo: float, hi: float) -> void:
	var row := _row(body, key)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = float(Settings.get_v(sk))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 30
	s.focus_mode = Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider", Style.box(Color("#efe6f5"), Style.INK, 8, 2, 0))
	var fill := Style.box(Style.SKY, Style.INK, 8, 2, 0)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var pct := Style.label("%d%%" % roundi(s.value * 100), 16, Style.INK_SOFT)
	pct.custom_minimum_size.x = 52
	var rb := Style.button("↺", Style.PAPER, 20, func():
		s.value = 1.0
		Settings.save_cfg())
	rb.custom_minimum_size = Vector2(52, 34)
	rb.tooltip_text = tr("OPT_PICTURE_RESET")
	row.add_child(rb)
	s.value_changed.connect(func(val: float):
		pct.text = "%d%%" % roundi(val * 100)
		Settings.values[sk] = val
		Settings.picture_changed.emit())
	s.drag_ended.connect(func(_c: bool): Settings.save_cfg())
	row.add_child(s)
	row.add_child(pct)

func _toggle(body: VBoxContainer, key: String, sk: String, hint := "") -> void:
	_choice(body, key, sk, [[true, tr("OPT_ON")], [false, tr("OPT_OFF")]], null, Callable(), hint)

## 여러 값 중 하나 고르기: opts = [[값, 표시], ...]
func _choice(body: VBoxContainer, key: String, sk: String, opts: Array, cur: Variant = null, cb := Callable(), hint := "") -> void:
	var row := _row(body, key, hint)
	var cv = Settings.get_v(sk) if cur == null else cur
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for o in opts:
		var on: bool = _same(cv, o[0])
		var b := Style.button(str(o[1]), Style.GOLD if on else Style.PAPER, 16 if _compact() else 17)
		b.custom_minimum_size = Vector2(64, 40)
		var val = o[0]
		b.pressed.connect(func():
			if cb.is_valid():
				cb.call(val)
			else:
				Settings.set_v(sk, val)
			_build())
		flow.add_child(b)
	row.add_child(flow)

## 진영 아이콘 모양: 후보 시안마다 그 모양의 아이콘 3개를 단추에 그려 보여 준다
func _land_icons(body: VBoxContainer) -> void:
	var row := _row(body, "OPT_LAND_ICON", "OPT_LAND_ICON_HINT")
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	var cur := FactionIcon.current()
	var px := 22 if _compact() else 26
	for d in FactionIcon.SHORTLIST:
		var b := Style.button("", Style.GOLD if d == cur else Style.PAPER, 16)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 2)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for land in ["meadow", "cave", "lava"]:
			h.add_child(FactionIcon.rect(land, px, d))
		b.add_child(h)
		b.custom_minimum_size = Vector2(px * 3 + 26, px + 16)
		h.position = (b.custom_minimum_size - Vector2(px * 3 + 4, px)) / 2.0
		var val: String = d
		b.pressed.connect(func():
			Settings.set_v("land_icon", val)
			_build())
		flow.add_child(b)
	row.add_child(flow)

static func _same(a: Variant, b: Variant) -> bool:
	if a is String and b is String:
		# 언어: zh_CN/zh_TW 는 정확히, 나머지는 앞 두 글자
		return a == b or (not a.begins_with("zh") and a.substr(0, 2) == b.substr(0, 2))
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a), float(b))
	return a == b
