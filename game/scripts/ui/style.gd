# 공용 UI 스타일: 스티커풍 파스텔 테마, 폰트(언어별), 패널/버튼 헬퍼
class_name Style
extends RefCounted

const INK := Color("#3a2d4f")
const INK_SOFT := Color("#7a6d8f")
const PAPER := Color("#fffdf8")
const PINK := Color("#ff5fa2")
const GOLD := Color("#ffb21e")
const SKY := Color("#5ac8e0")
const GREEN := Color("#3fbf7f")
const RED := Color("#ff5f6d")

static var _font: Font
const EMOJI_BASELINE := -0.08 # 글꼴 크기 대비 비율, 음수 = 위로
static var _font_locale := ""

## 언어별 폰트: 기본 Jua(한글+라틴) + Fredoka(영문 둥근 서체). 일본어/중국어 폰트는 추후 추가.
static func font() -> Font:
	var loc := TranslationServer.get_locale()
	if _font and _font_locale == loc:
		return _font
	var jua: FontFile = load("res://assets/fonts/Jua-Regular.ttf")
	var fredoka: FontFile = load("res://assets/fonts/Fredoka.ttf")
	# 기호(→ ✕ ♠ 등)와 이모지는 웹/일부 기기에 시스템 글꼴이 없으므로 게임에 쓰는 글자만 담은 작은 글꼴을 함께 넣는다.
	var sym: FontFile = load("res://assets/fonts/Symbols-DejaVuSubset.ttf")
	var emoji := FontVariation.new()
	emoji.base_font = load("res://assets/fonts/NotoColorEmoji-Subset.ttf")
	# 컬러 이모지는 글자보다 아래로 처져 있다(잉크 -72..+16) → 위로 올려 글자(-72..0)와 가운데를 맞춤
	emoji.baseline_offset = EMOJI_BASELINE
	# 일본어·중국어: 웹에는 시스템 CJK 글꼴이 없으므로 언어별 Noto Sans CJK 서브셋 (자형이 언어마다 달라 따로 둠)
	var cjk_tag := "JP" if loc.begins_with("ja") else ("TC" if loc == "zh_TW" else ("SC" if loc.begins_with("zh") else ""))
	# 내 언어 글꼴을 먼저, 나머지 둘도 뒤에 둔다: 언어 고르기의 "日本語·简体·繁體"나 다른 사람 닉네임처럼
	# 지금 언어가 아닌 글자도 네모(□)로 깨지지 않게.
	var cjk: Array = []
	var tags := ["JP", "SC", "TC"]
	if cjk_tag != "":
		tags.erase(cjk_tag)
		tags.push_front(cjk_tag)
	for t in tags:
		cjk.append(load("res://assets/fonts/NotoSansCJK%s-Subset.otf" % t))
	var f := FontVariation.new()
	if loc.begins_with("en"):
		f.base_font = fredoka
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600} # 문자열 키는 무시됨 → 태그 정수로
		f.fallbacks = [jua, sym, emoji] + cjk
	elif cjk_tag != "":
		# 가나·한자는 CJK 글꼴이 맡고, 숫자·로마자는 둥근 Jua 로 (CJK 서브셋엔 한자·가나만 있음)
		f.base_font = jua
		f.fallbacks = cjk + [fredoka, sym, emoji]
	else:
		f.base_font = jua
		f.fallbacks = [fredoka, sym, emoji] + cjk
	_font = f
	_font_locale = loc
	return f

## 한국어는 어절(띄어쓰기) 단위로만 줄바꿈해야 자연스럽다. ICU 기본 규칙은 한글 음절 사이 어디서나 끊으므로
## 한국어 번역문의 한글 앞뒤에 보이지 않는 단어 결합 문자(U+2060)를 넣어 음절 중간 줄바꿈을 막는다.
static var _keep_all_done := false
static func korean_keep_all() -> void:
	if _keep_all_done:
		return
	_keep_all_done = true
	var t := TranslationServer.get_translation_object("ko")
	if t == null:
		return
	for key in t.get_message_list():
		t.add_message(key, keep_all(t.get_message(key)))

static func keep_all(s: String) -> String:
	var o := ""
	var n := s.length()
	for i in n:
		o += s[i]
		if i + 1 >= n:
			break
		var a := s.unicode_at(i)
		var b := s.unicode_at(i + 1)
		if a <= 32 or b <= 32 or a == 0x25: # 공백·줄바꿈, 그리고 %d 같은 서식 문자 사이는 그대로
			continue
		if _hangul(a) or _hangul(b):
			o += String.chr(0x2060)
	return o

static func _hangul(c: int) -> bool:
	return c >= 0xAC00 and c <= 0xD7A3

static func box(bg: Color, border := INK, radius := 16, bw := 3, shadow := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(INK, 0.9) if shadow > 0 else Color.TRANSPARENT
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, shadow)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.anti_aliasing = true
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 20
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", INK_SOFT)
	# 토글된 버튼에 마우스를 올리거나 포커스가 잡히면 Godot 기본값(연회색)이 쓰여 글씨가 흐려졌다
	t.set_color("font_hover_pressed_color", "Button", INK)
	t.set_color("font_focus_color", "Button", INK)
	# 기본 툴팁(어두운 회색 상자)도 게임 톤으로
	t.set_stylebox("panel", "TooltipPanel", box(Color("#fffdf8"), INK, 10, 2, 2))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 16)
	t.set_stylebox("normal", "Button", box(PAPER))
	var hov := box(Color("#fff3c4"))
	t.set_stylebox("hover", "Button", hov)
	var pr := box(Color("#ffe38a"), INK, 16, 3, 1)
	t.set_stylebox("pressed", "Button", pr)
	t.set_stylebox("disabled", "Button", box(Color("#eee8f0"), INK_SOFT))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(PAPER))
	t.set_stylebox("panel", "Panel", box(PAPER))
	t.set_constant("separation", "VBoxContainer", 6)
	t.set_constant("separation", "HBoxContainer", 6)
	t.set_color("font_outline_color", "Label", Color.WHITE)
	return t

static func label(text: String, size := 20, color := INK, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK if color == Color.WHITE or color.get_luminance() > 0.6 else Color.WHITE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, bg := PAPER, size := 20, cb: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", box(bg))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.08), INK, 16, 3, 1))
	if bg.get_luminance() < 0.55:
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color.WHITE)
	if cb.is_valid():
		b.pressed.connect(cb)
	b.button_down.connect(func(): Audio.sfx("ui_click"))
	b.focus_mode = Control.FOCUS_NONE
	return b

static func panel(bg := PAPER, radius := 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, INK, radius))
	return p

static func chip(text: String, bg: Color, size := 16, fg := Color.WHITE) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, INK, 10, 2, 0)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, size, fg)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER # 칩을 키워도 글자·아이콘이 가운데
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func hex(c: String) -> Color:
	return Color.html(c)
