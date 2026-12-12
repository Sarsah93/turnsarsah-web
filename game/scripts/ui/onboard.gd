# 첫 실행 질문: "오토배틀러 해 봤어?" → 처음이면 훈련장(원정 0장), 해 봤으면 다른 점만 짧게.
# 답은 Settings "exp" 에 남는다(new / vet / skip). 설정의 [튜토리얼 다시 보기]를 누르면 다시 묻는다.
class_name Onboard
extends Control

var _step := 0

## 타이틀에서 물어볼 때인가: 아직 답이 없고, 예전 버전에서 첫 판 튜토리얼도 안 본 사람
static func should_ask() -> bool:
	if "--onboard=1" in OS.get_cmdline_user_args():
		return true
	if OS.get_environment("SNAP_OUT") != "":
		return false
	return str(Settings.get_v("exp")) == "" and not Tutorial.seen("main")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP # 뒤의 타이틀 메뉴를 막는다
	_build()

func _compact() -> bool:
	return size.y < 720.0 if size.y > 0 else get_viewport_rect().size.y < 720.0

func _build() -> void:
	for ch in get_children():
		ch.queue_free()
	var vp := get_viewport_rect().size if size.x <= 0 else size
	var c := _compact()
	var dim := ColorRect.new()
	dim.color = Color(Style.INK, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var pan := Style.panel(Style.PAPER, 28)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14 if c else 24)
	pan.add_child(h)
	# 왼쪽: 와일디
	var face := PanelContainer.new()
	face.add_theme_stylebox_override("panel", Style.box(Color("#ffd6e8"), Style.INK, 999, 3, 0))
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.add_child(Hud.thumb(Defs.WILD_ID, 120 if c else 180))
	h.add_child(face)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if c else 12)
	var tw := 380.0 if c else 520.0
	v.custom_minimum_size.x = tw
	h.add_child(v)
	v.add_child(Style.label(tr("TUT_SPEAKER"), 15 if c else 18, Style.PINK))
	var title := Style.label(tr("ONB_HELLO") if _step == 0 else tr("ONB_VET_TITLE"), 22 if c else 30, Style.INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = tw # 줄바꿈 글자는 폭을 정해 줘야 세로로 길게 늘어나지 않는다
	v.add_child(title)
	var q := Style.label(tr("ONB_ASK") if _step == 0 else tr("ONB_VET_BODY"), 15 if c else 20, Style.INK_SOFT)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.custom_minimum_size.x = tw
	v.add_child(q)
	if _step == 0:
		v.add_child(_choice(tr("ONB_NEW"), tr("ONB_NEW_SUB"), Style.PINK, c, func():
			Settings.set_v("exp", "new")
			_go_training()))
		v.add_child(_choice(tr("ONB_VET"), tr("ONB_VET_SUB"), Style.SKY, c, func():
			Settings.set_v("exp", "vet")
			_step = 1
			Audio.sfx("ui_click")
			_build()))
	else:
		v.add_child(_choice(tr("ONB_GO_TRAINING"), tr("ONB_TRAINING_SUB"), Style.PINK, c, _go_training))
		v.add_child(_choice(tr("ONB_GO_ARENA"), tr("ONB_ARENA_SUB"), Style.SKY, c, func():
			Audio.sfx("ui_click")
			queue_free()
			Game.set_screen("map")))
	v.add_child(_reward_row(c))
	var skip := Button.new()
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.text = tr("ONB_SKIP")
	skip.add_theme_font_size_override("font_size", 13 if c else 16)
	skip.add_theme_color_override("font_color", Style.INK_SOFT)
	skip.add_theme_color_override("font_hover_color", Style.INK)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip.pressed.connect(func():
		Settings.set_v("exp", "skip")
		Tutorial.skip_everything()
		Audio.sfx("ui_click")
		queue_free())
	v.add_child(skip)
	add_child(pan)
	pan.reset_size()
	pan.position = ((vp - pan.size) / 2).round()

## 큰 선택 버튼: 굵은 한 줄 + 작은 설명 한 줄
func _choice(text: String, sub: String, col: Color, c: bool, cb: Callable) -> Button:
	var b := Style.button("", col, 18, cb)
	b.custom_minimum_size = Vector2(0, 58 if c else 78)
	var lv := VBoxContainer.new()
	lv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_theme_constant_override("separation", 0)
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Style.label(text, 18 if c else 24, Color.WHITE, 6)
	t.add_theme_color_override("font_outline_color", Style.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(t)
	var s := Style.label(sub, 12 if c else 15, Style.INK)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(s)
	b.add_child(lv)
	return b

## 훈련장 보상 미리보기 (훈련생 와일디 펫)
func _reward_row(c: bool) -> Control:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(Hud.thumb(Cosmetics.PET, 44 if c else 60, "pet_cadet"))
	var l := Style.label(tr("ONB_REWARD") % tr("SKIN_pet_cadet"), 12 if c else 15, Style.INK)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	return r

func _go_training() -> void:
	Audio.sfx("ui_click")
	queue_free()
	Game.start_story("c0s1")
