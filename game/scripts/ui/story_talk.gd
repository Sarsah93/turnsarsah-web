# 스토리 대화 장면: 화면 아래 말풍선 상자 + 말하는 이 초상(왼쪽) + 글자가 한 자씩 나타남.
# 아무 곳이나 누르면: 글자가 다 안 나왔으면 다 보여 주고, 다 나왔으면 다음 줄. [건너뛰기]로 장면 끝.
# Game.talk_requested(scenes, done) 를 받아 재생하고, 끝나면 done 을 부른다.
class_name StoryTalk
extends Control

const CPS := 38.0  # 초당 글자 수

var _lines: Array = []    # [{speaker, text}]
var _i := 0
var _done: Callable
var _shown := 0.0
var _text: Label
var _name: PanelContainer
var _portrait: Control
var _box: PanelContainer
var _arrow: Label
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	Game.talk_requested.connect(play)

func _compact() -> bool:
	return size.y < 720.0

func play(scenes: Array, done: Callable) -> void:
	_lines = []
	for sc in scenes:
		var who: Array = Story.TALK.get(sc, [])
		for i in who.size():
			_lines.append({"speaker": who[i], "text": tr("ST_%s_%d" % [sc, i + 1])})
	_done = done
	_i = 0
	if _lines.is_empty():
		_finish()
		return
	visible = true
	_show_line()

func _finish() -> void:
	visible = false
	_lines = []
	if _done.is_valid():
		var d := _done
		_done = Callable()
		d.call()

func _show_line() -> void:
	Hud.clear(self)
	var c := _compact()
	var vs := size
	var line: Dictionary = _lines[_i]
	var who: String = line.speaker
	var narr := who == "narr"
	# 아래쪽을 살짝 어둡게
	var dim := ColorRect.new()
	dim.color = Color(0.12, 0.08, 0.2, 0.38 if narr else 0.22)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var bw := minf(vs.x - 40.0, 1100.0)
	var bh := 128.0 if c else 170.0
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", Style.box(Color("#fffaf2") if not narr else Color("#2d2340"), Style.INK, 22, 4, 6))
	_box.position = Vector2((vs.x - bw) / 2 + (40.0 if not narr else 0.0), vs.y - bh - (14 if c else 28))
	_box.size = Vector2(bw - (40.0 if not narr else 0.0), bh)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var m := MarginContainer.new()
	var left_pad := (110 if c else 150) if not narr else 26
	m.add_theme_constant_override("margin_left", left_pad)
	m.add_theme_constant_override("margin_right", 26)
	m.add_theme_constant_override("margin_top", 14 if c else 22)
	m.add_theme_constant_override("margin_bottom", 10)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(m)
	_text = Style.label(line.text, 18 if c else 24, Color.WHITE if narr else Style.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if narr:
		_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.visible_characters = 0
	m.add_child(_text)
	_shown = 0.0
	if not narr:
		# 초상: 상자 왼쪽 위로 튀어나온 둥근 액자
		var ps := 120.0 if c else 168.0
		var frame := PanelContainer.new()
		var d: Dictionary = Defs.unit(who)
		var sky: String = Defs.SECTOR_INFO.get(d.sector, {"sky": "#efe6ff"}).sky
		frame.add_theme_stylebox_override("panel", Style.box(Color.html(sky), Style.INK, 999, 4, 4))
		frame.position = Vector2(_box.position.x - (34 if c else 46), _box.position.y + bh - ps + (6 if c else 10))
		frame.size = Vector2(ps, ps)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(Hud.thumb(who, int(ps - 12)))
		add_child(frame)
		_portrait = frame
		# 말할 때 살짝 통통 튐
		frame.pivot_offset = Vector2(ps / 2, ps)
		frame.scale = Vector2(0.92, 1.08)
		create_tween().tween_property(frame, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_name = Style.chip(tr("NAME_WILDY") if who == Defs.WILD_ID else Defs.unit_name(who), Color.html(Defs.SUIT_COLOR.get(d.suit, "#a35cff")) if who != Defs.WILD_ID else Style.PINK, 16 if c else 20)
		add_child(_name)
		_name.reset_size()
		_name.position = Vector2(_box.position.x + left_pad - 8, _box.position.y - _name.size.y * 0.6)
		Audio.babble(who, "excited" if line.text.ends_with("!") else "talk")
	_arrow = Style.label("▼", 16 if c else 20, Style.GOLD if narr else Style.PINK)
	_arrow.visible = false
	add_child(_arrow)
	_arrow.reset_size()
	_arrow.position = _box.position + _box.size - Vector2(34, 30)
	var skip := Style.button(tr("BTN_SKIP") + " ⏭", Style.PAPER, 15 if c else 18, _finish)
	add_child(skip)
	skip.reset_size()
	# 상자 오른쪽 위에 [건너뛰기] + 몇 번째 줄인지
	skip.position = Vector2(_box.position.x + _box.size.x - skip.size.x - 10, _box.position.y - skip.size.y - 6)
	var pg := Style.label("%d / %d" % [_i + 1, _lines.size()], 12 if c else 14, Color.WHITE, 5)
	pg.add_theme_color_override("font_outline_color", Color(Style.INK, 0.75))
	add_child(pg)
	pg.reset_size()
	pg.position = Vector2(skip.position.x - pg.size.x - 8, skip.position.y + (skip.size.y - pg.size.y) / 2)

func _process(dt: float) -> void:
	if not visible or _text == null or not is_instance_valid(_text):
		return
	_t += dt
	var total := _text.get_total_character_count()
	if _shown < total:
		_shown += dt * CPS
		_text.visible_characters = int(_shown)
	else:
		_text.visible_characters = -1
	_arrow.visible = _text.visible_characters < 0 or _shown >= total
	_arrow.position.y = _box.position.y + _box.size.y - 30 + sin(_t * 6.0) * 3.0

func _gui_input(e: InputEvent) -> void:
	# 터치는 마우스로 흉내 내어 들어오므로 마우스 버튼만 본다(두 번 넘어가지 않게)
	var tap: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if tap:
		accept_event()
		_advance()

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.pressed and (e.is_action("ui_accept") or (e is InputEventKey and e.keycode == KEY_SPACE)):
		get_viewport().set_input_as_handled()
		_advance()

func _advance() -> void:
	if _lines.is_empty():
		return
	if _shown < _text.get_total_character_count():
		_shown = _text.get_total_character_count()
		_text.visible_characters = -1
		return
	Audio.sfx("ui_click")
	_i += 1
	if _i >= _lines.size():
		_finish()
	else:
		_show_line()
