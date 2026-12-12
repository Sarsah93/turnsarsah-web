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
	if THEME != 0:
		_themed(s, bg, border, radius, bw, shadow)
	min_pad(s)
	return s

## 둥근 판 안쪽 여백의 하한: 모서리가 둥글수록 글자가 곡선에 걸쳐 보이므로 반지름에 비례해 넓힌다.
## (호출한 쪽이 여백을 직접 줄였다면 마지막에 다시 불러 하한을 지킨다. 검사: tools/snap.sh + PAD_AUDIT=1)
static func min_pad(s: StyleBoxFlat) -> StyleBoxFlat:
	# 반지름 99 같은 동그라미(초상화 테두리 등)는 글자 상자가 아니므로 24에서 멈춘다
	var r := minf(float(s.corner_radius_top_left), 24.0)
	var bw := float(s.border_width_left)
	var h := ceilf(r * 0.45) + bw + 4.0
	var v := ceilf(r * 0.2) + bw + 2.0
	s.content_margin_left = maxf(s.content_margin_left, h)
	s.content_margin_right = maxf(s.content_margin_right, h)
	s.content_margin_top = maxf(s.content_margin_top, v)
	s.content_margin_bottom = maxf(s.content_margin_bottom, v)
	return s

## UI 테마(--uitheme=N로 비교 가능). 2 = 젤리 캔디(기본) / 0 = 예전 스티커 / 1 토이 블록 / 3 보드게임. 모두 StyleBoxFlat 안에서만 바꾼다.
static var THEME := 2

static func _themed(s: StyleBoxFlat, bg: Color, border: Color, radius: int, bw: int, shadow: int) -> void:
	var light := bg.get_luminance() > 0.85
	match THEME:
		1: # 토이 블록: 채움색과 같은 계열의 두꺼운 아랫단(베벨) + 부드러운 그림자
			var edge := Color("#b9aecf") if light else bg.darkened(0.38)
			if border != INK:
				edge = border
			s.border_color = edge
			s.set_border_width_all(maxi(bw - 1, 1))
			s.border_width_bottom = maxi(bw - 1, 1) + (5 if shadow > 1 else 2)
			s.set_corner_radius_all(radius + 4)
			s.shadow_color = Color(0.13, 0.08, 0.2, 0.28 if shadow > 0 else 0.0)
			s.shadow_size = 5
			s.shadow_offset = Vector2(0, 3)
			s.content_margin_bottom += 3
		2: # 젤리 캔디(기본): 색 있는 판은 윗면 광택 + 색 그림자, 밝은 판은 연보라 얇은 테두리(판 안의 판도 구분되게)
			if bg.a < 0.5: # 투명 판(줄 강조 등)은 모양만 둥글게
				s.set_corner_radius_all(radius + 4)
				return
			s.set_corner_radius_all(radius + 6)
			if radius >= 16: # 모서리가 더 둥글어진 만큼 안쪽 좌우 여백도 늘려 긴 글자(영어 등)가 테두리에 붙지 않게
				s.content_margin_left += 4
				s.content_margin_right += 4
			var sh_a := 0.0 if shadow <= 0 else (0.18 if shadow == 1 else 0.3)
			if light:
				s.bg_color = bg
				s.border_blend = false
				var edge := Color("#d5c9e6") if border == INK else border
				var w := 0 if bw <= 0 else 2
				s.set_border_width_all(w)
				s.border_width_bottom = w + (2 if w > 0 and shadow > 1 else 0)
				s.border_color = edge
				s.shadow_color = Color(Color("#5b4a80"), sh_a)
			else:
				s.bg_color = bg.darkened(0.03)
				s.border_color = bg.lightened(0.6)
				s.border_blend = true
				s.border_width_left = 0
				s.border_width_right = 0
				s.border_width_bottom = 0
				s.border_width_top = 0 if bw <= 0 else (10 if bw >= 3 else 6)
				s.shadow_color = Color(bg.darkened(0.5), sh_a + 0.12 if sh_a > 0.0 else 0.0)
			# 그림자는 작게: 옆 패널(간격 8~10px)에 닿지 않도록
			s.shadow_size = 3
			s.shadow_offset = Vector2(0, 2 if shadow > 1 else 1)
		3: # 보드게임 우드: 양피지 판 + 짙은 나무 테두리, 각진 모서리
			if light:
				s.bg_color = Color("#f6e6c4")
			else:
				s.bg_color = bg.lerp(Color("#c9935a"), 0.18)
			s.border_color = Color("#6b4528") if border == INK else border.darkened(0.2)
			s.set_border_width_all(bw + 1)
			s.border_width_bottom = bw + (4 if shadow > 1 else 2)
			s.set_corner_radius_all(maxi(radius / 2, 4))
			s.corner_detail = 4
			s.shadow_color = Color(0.25, 0.14, 0.05, 0.35 if shadow > 0 else 0.0)
			s.shadow_size = 4
			s.shadow_offset = Vector2(0, 3)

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

## 아이콘(GameIcon 이름) + 글자 칩. 글자가 비면 아이콘만.
static func icon_chip(icon: String, text: String, bg: Color, size := 16, fg := Color.WHITE) -> PanelContainer:
	var p := chip("", bg, size, fg)
	var old := p.get_child(0)
	p.remove_child(old)
	old.free()
	p.add_child(GameIcon.row(icon, text, size, fg, 3))
	return p

## 특성 칩: 진영은 그린 아이콘("land_*"), 문양(♠♥♦♣)은 글자
static func trait_chip(td: Dictionary, text: String, bg: Color, size := 16, fg := Color.WHITE, sep := " ") -> PanelContainer:
	var ic := str(td.get("icon", ""))
	if ic.begins_with("land_"):
		if text == "":
			# 아이콘만: 그림이 주인공 → 크게, 좌우 여백은 좁게
			var p := icon_chip(ic, "", bg, int(size * 1.25), fg)
			var sb: StyleBoxFlat = p.get_theme_stylebox("panel")
			sb.content_margin_left = maxf(6.0, roundf(size * 0.4))
			sb.content_margin_right = sb.content_margin_left
			sb.content_margin_top = 1
			sb.content_margin_bottom = 1
			return p
		return icon_chip(ic, text, bg, size, fg)
	return chip(ic + (sep if text != "" else "") + text, bg, size, fg)

## 특성 이름 줄 (아이콘 + 글자)
static func trait_label(td: Dictionary, text: String, size: int, color: Color) -> Control:
	var ic := str(td.get("icon", ""))
	if ic.begins_with("land_"):
		return GameIcon.row(ic, text, size, color, 6)
	return label(ic + " " + text, size, color)

## 플레이어 얼굴 칩: 플레이어 색 바탕 + 그린 얼굴(Game.face). 얼굴은 글자보다 조금 크게
static func avatar(p: Dictionary, size := 16) -> PanelContainer:
	return icon_chip(Game.face(p), "", Color.html(p.color), int(size * 1.15), INK)

## 아이콘 버튼: 아이콘은 글자 앞(right 면 글자 뒤 오른쪽 끝)
static func icon_button(icon: String, text: String, bg := PAPER, size := 20, cb: Callable = Callable(), right := false) -> Button:
	var b := button(text, bg, size, cb)
	b.icon = GameIcon.tex(icon, int(size * 1.15))
	b.add_theme_constant_override("h_separation", 6)
	if right:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return b

static func chip(text: String, bg: Color, size := 16, fg := Color.WHITE) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, INK, 10, 2, 0)
	# 알약 모양: 좌우 여백은 글자 크기에 비례(둥근 끝에 글자가 닿지 않게), 위아래는 얇게
	s.content_margin_left = maxf(12.0, roundf(size * 0.72))
	s.content_margin_right = s.content_margin_left
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	if THEME == 2 and bg.a >= 0.5 and bg.get_luminance() <= 0.85:
		# 젤리 테마의 색 칩은 광택만 있고 윤곽이 없어 배경(초상화 등)에 묻힘 → 같은 계열의 진한 테두리
		s.border_blend = false
		s.set_border_width_all(2)
		s.border_color = bg.darkened(0.38)
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, size, fg)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER # 칩을 키워도 글자·아이콘이 가운데
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func hex(c: String) -> Color:
	return Color.html(c)
