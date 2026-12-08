# 타이틀 로고: "Gapday" 글자 + 로고 마크(부채꼴 카드 13장 중 가운데 한 장이 빈 자리 = 틈새날)
class_name GapdayLogo
extends Control

const SEASON := [Color("#ff6f91"), Color("#ffb21e"), Color("#3fbf7f"), Color("#5b8def")] # ♥ ♦ ♣ ♠ 계절색
const CARD := Vector2(30, 44)

var mode := "fan"       # fan: 부채꼴 카드 + 글자 / card: 카드 한 장에 인쇄된 로고 / plain: 글자만
var word_size := 108
var _t := 0.0

func _init(m := "fan", size_px := 108) -> void:
	mode = m
	word_size = size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var w := Style.label("Gapday", word_size, Color.WHITE if mode != "card" else Style.INK, 20 if mode != "card" else 0)
	if mode != "card":
		w.add_theme_color_override("font_outline_color", Style.INK)
	w.add_theme_font_override("font", load("res://assets/fonts/Jua-Regular.ttf")) # 로고는 언어와 상관없이 같은 글꼴
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	match mode:
		"fan":
			custom_minimum_size = Vector2(620, 236)
			w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			w.offset_top = 96
		"card":
			custom_minimum_size = Vector2(470, 230)
			w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			w.offset_top = 8
		_:
			custom_minimum_size = Vector2(420, 120)
			w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(w)

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()

func _draw() -> void:
	match mode:
		"fan": _draw_fan()
		"card": _draw_card()

# 13장(한 계절)을 부채꼴로. 가운데 7번째 자리는 비어 있고 점선 테두리만 은은하게 숨 쉰다.
func _draw_fan() -> void:
	var c := Vector2(size.x / 2, 310)
	var r := 270.0
	for i in 13:
		var a := deg_to_rad(-36.0 + i * 6.0)
		var p := c + Vector2(sin(a), -cos(a)) * r
		draw_set_transform(p, a, Vector2.ONE)
		var rect := Rect2(-CARD / 2, CARD)
		if i == 6:
			var glow := 0.55 + 0.45 * sin(_t * 2.4)
			draw_rect(rect, Color(1, 0.9, 0.55, 0.18 * glow))
			_dashed_rect(rect.grow(1), Color(1, 0.78, 0.25, glow), 3.0)
		else:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Style.PAPER
			sb.border_color = Style.INK
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(6)
			draw_style_box(sb, rect)
			draw_circle(Vector2(0, 3), 5.5, SEASON[i % 4])
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

# 오래된 카드 한 장에 인쇄된 로고. 모서리 숫자 자리는 비어 있다(53번째 카드).
func _draw_card() -> void:
	draw_set_transform(size / 2, deg_to_rad(-3.0), Vector2.ONE)
	var rect := Rect2(-size / 2, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fff6e4")
	sb.border_color = Style.INK
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(26)
	sb.shadow_color = Color(0.23, 0.18, 0.31, 0.35)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 8)
	draw_style_box(sb, rect)
	var inner := rect.grow(-16)
	_dashed_rect(inner, Color(Style.INK, 0.25), 2.0)
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
		var corner: Vector2 = Vector2(inner.size.x / 2 - 20, inner.size.y / 2 - 26) * k
		_dashed_rect(Rect2(corner - Vector2(9, 13), Vector2(18, 26)), Color(Style.INK, 0.45), 2.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _dashed_rect(r: Rect2, col: Color, w: float) -> void:
	var pts: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		draw_dashed_line(pts[i], pts[(i + 1) % 4], col, w, 6.0)
