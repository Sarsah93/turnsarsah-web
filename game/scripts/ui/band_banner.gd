extends Control
## 화면을 비스듬히 가로지르는 줄무늬 띠 배너 (셔플 게이트 · 승리 · 패배 · 무승부)
##  - 띠가 왼쪽에서 휙 들어와 잠깐 머문 뒤 오른쪽으로 빠진다
##  - 승리: 띠 위로 하얀 광택이 한 번 지나간다
##  - 패배: 띠에 금이 가고 조각이 떨어지며 글자가 살짝 흔들린다
##  - 띠가 떠 있는 동안 뒤 배경을 살짝 어둡게

const TILT := -6.0 # 도
const BAND_H := 118.0
const STRIPE := 26.0
const EDGE := 6.0
const IN_T := 0.28
const OUT_T := 0.26
const SKEW := 0.2 # 라디안, 양수 = 글자 윗부분이 오른쪽으로 (이탤릭)

var fx := "" # "", "shine", "crack"
var c1 := Color("#ffb21e")
var c2 := Color("#ffc94d")
var life := 1.8
var t := 0.0

var _dim: ColorRect
var _band: Control
var _title: Label
var _tnode: Node2D # 제목을 기울이는 틀: 글꼴 변형은 한글(Jua)과 CJK 대체 글꼴에서 기울기 방향이 달라 노드째 기울인다
var _sub: PanelContainer
var _crack: PackedVector2Array
var _chips: Array = [] # [pos, vel, rot, size]
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.color = Color(0.12, 0.08, 0.2, 0.0)
	add_child(_dim)
	_band = Control.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.rotation_degrees = TILT
	_band.draw.connect(_draw_band)
	add_child(_band)
	visible = false

func play(title: String, sub: String, col: Color, kind_fx: String, secs: float) -> void:
	fx = kind_fx
	c1 = col
	c2 = col.lightened(0.18)
	life = maxf(secs, IN_T + OUT_T + 0.6)
	t = 0.0
	for c in _band.get_children():
		c.queue_free()
	var italic := FontVariation.new()
	italic.base_font = Style.font()
	italic.variation_embolden = 0.4
	_title = Style.label(title, 58 if kind_fx == "" else 70, Color.WHITE, 14)
	_title.add_theme_font_override("font", italic)
	_title.add_theme_color_override("font_outline_color", Style.INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tnode = Node2D.new()
	_tnode.skew = SKEW
	_band.add_child(_tnode)
	_tnode.add_child(_title)
	_sub = null
	if sub != "":
		_sub = PanelContainer.new()
		_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := Style.box(Style.INK, Style.INK, 18, 0, 0)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 4
		sb.content_margin_bottom = 6
		_sub.add_theme_stylebox_override("panel", sb)
		_sub.add_child(Style.label(sub, 19, Color.WHITE))
		_band.add_child(_sub)
	_make_crack()
	_chips.clear()
	visible = true
	_layout()
	_band.queue_redraw()

func stop() -> void:
	visible = false

func _layout() -> void:
	var par := get_parent() as Control
	if par:
		position = Vector2.ZERO
		size = par.size
	var vs := size
	_band.position = Vector2(vs.x * 0.5, vs.y * 0.3)
	_title.reset_size()
	_tnode.position = Vector2(0, -2)
	_title.position = -_title.size / 2
	_title.pivot_offset = _title.size / 2
	if _sub:
		_sub.reset_size()
		_sub.position = Vector2(-_sub.size.x / 2, BAND_H / 2 + 10)

func _band_w() -> float:
	return size.length() * 1.15 # 기울어져도 화면 끝까지 덮게

func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	if t >= life:
		visible = false
		return
	_layout()
	var w := _band_w()
	var out_at := life - OUT_T
	# 띠 위치: 들어올 때 살짝 지나쳤다 돌아오고(백), 나갈 때 가속
	var x := 0.0
	if t < IN_T:
		x = -w * (1.0 - _ease_out_back(t / IN_T))
	elif t > out_at:
		var k := (t - out_at) / OUT_T
		x = w * k * k
	var dir := Vector2.RIGHT.rotated(deg_to_rad(TILT))
	_band.position += dir * x
	# 글자: 띠보다 한 박자 늦게 들어와 통 튀김
	var tk := clampf((t - IN_T * 0.55) / 0.22, 0.0, 1.0)
	var s := lerpf(1.6, 1.0, _ease_out_back(tk)) if tk < 1.0 else 1.0
	s *= minf(1.0, size.x * 0.86 / maxf(1.0, _title.size.x)) # 좁은 화면에서는 줄여서 띠 안에
	_title.scale = Vector2(s, s)
	_title.modulate.a = tk
	_title.position.x += sin(t * 70.0) * 5.0 * _shake()
	if _sub:
		_sub.modulate.a = clampf((t - IN_T) / 0.2, 0.0, 1.0)
	# 배경 어둡게
	var da := clampf(t / 0.15, 0.0, 1.0) * clampf((life - t) / 0.2, 0.0, 1.0)
	_dim.color.a = 0.32 * da
	# 깨진 조각 떨어뜨리기
	if fx == "crack":
		var cp := _crack_progress()
		if cp >= 1.0 and _chips.is_empty() and t < out_at:
			_spawn_chips()
		for c in _chips:
			c[1].y += 900.0 * dt
			c[0] += c[1] * dt
			c[2] += dt * 6.0
	_band.queue_redraw()

func _shake() -> float:
	if fx != "crack":
		return 0.0
	var at := IN_T + 0.45
	return clampf(1.0 - absf(t - at) / 0.18, 0.0, 1.0)

func _crack_progress() -> float:
	return clampf((t - IN_T - 0.25) / 0.2, 0.0, 1.0)

static func _ease_out_back(k: float) -> float:
	var c := 1.70158
	var u := k - 1.0
	return 1.0 + (c + 1.0) * u * u * u + c * u * u

func _make_crack() -> void:
	# 띠를 위에서 아래로 가르는 지그재그 금 (제목 오른쪽 조금 옆)
	_rng.seed = 7
	_crack = PackedVector2Array()
	var hx := 150.0
	var y := -BAND_H / 2
	_crack.append(Vector2(hx, y))
	var n := 6
	for i in range(1, n + 1):
		y = -BAND_H / 2 + BAND_H * float(i) / n
		hx += _rng.randf_range(-26, 26)
		_crack.append(Vector2(hx, y))

func _spawn_chips() -> void:
	_rng.seed = 11
	for i in 6:
		var p: Vector2 = _crack[_rng.randi_range(1, _crack.size() - 1)]
		_chips.append([p + Vector2(_rng.randf_range(-6, 6), 0), Vector2(_rng.randf_range(-120, 160), _rng.randf_range(-240, -80)), _rng.randf() * TAU, _rng.randf_range(7, 13)])

func _draw_band() -> void:
	var w := _band_w()
	var hw := w / 2
	var hh := BAND_H / 2
	var cracked := fx == "crack" and _crack_progress() >= 1.0
	var base := c1
	var alt := c2
	if cracked: # 금이 간 뒤 빛이 빠진다
		base = c1.darkened(0.08)
		alt = c2.darkened(0.08)
	# 그림자
	_band.draw_rect(Rect2(-hw, -hh + 8, w, BAND_H + 2 * EDGE), Color(0, 0, 0, 0.18))
	_band.draw_rect(Rect2(-hw, -hh, w, BAND_H), base)
	# 사선 줄무늬 (평행사변형)
	var x := -hw - BAND_H
	var i := 0
	while x < hw + BAND_H:
		if i % 2 == 1:
			var a := Vector2(x, hh)
			var b := Vector2(x + STRIPE, hh)
			var c := Vector2(x + STRIPE + BAND_H, -hh)
			var d := Vector2(x + BAND_H, -hh)
			_band.draw_colored_polygon(PackedVector2Array([a, b, c, d]), alt)
		x += STRIPE
		i += 1
	# 광택: 하얀 사선이 왼쪽에서 오른쪽으로 한 번 지나감
	if fx == "shine":
		var sk := clampf((t - IN_T - 0.15) / 0.55, 0.0, 1.0)
		if sk > 0.0 and sk < 1.0:
			var sx := lerpf(-hw * 0.55, hw * 0.55, sk)
			for pass_ in [[90.0, 0.3], [34.0, 0.7]]:
				var sw: float = pass_[0]
				var col := Color(1, 1, 1, pass_[1])
				_band.draw_colored_polygon(PackedVector2Array([
					Vector2(sx - sw / 2 - 40, hh), Vector2(sx + sw / 2 - 40, hh),
					Vector2(sx + sw / 2 + 40, -hh), Vector2(sx - sw / 2 + 40, -hh)]), col)
	# 테두리
	_band.draw_rect(Rect2(-hw, -hh - EDGE, w, EDGE), Style.INK)
	_band.draw_rect(Rect2(-hw, hh, w, EDGE), Style.INK)
	# 금
	if fx == "crack":
		var cp := _crack_progress()
		if cp > 0.0:
			var m := 1 + int(ceil(cp * (_crack.size() - 1)))
			var pts := _crack.slice(0, m)
			_band.draw_polyline(pts, Style.INK, 6.0, true)
			_band.draw_polyline(pts, Color(1, 1, 1, 0.35), 2.0, true)
			if cp >= 1.0: # 곁가지 금
				_band.draw_polyline(PackedVector2Array([_crack[2], _crack[2] + Vector2(34, -10), _crack[2] + Vector2(52, 6)]), Style.INK, 4.0, true)
				_band.draw_polyline(PackedVector2Array([_crack[4], _crack[4] + Vector2(-30, 8), _crack[4] + Vector2(-48, -4)]), Style.INK, 4.0, true)
		for ch in _chips:
			var p: Vector2 = ch[0]
			var r: float = ch[2]
			var sz: float = ch[3]
			var tri := PackedVector2Array([p + Vector2(sz, 0).rotated(r), p + Vector2(sz, 0).rotated(r + 2.2), p + Vector2(sz * 0.7, 0).rotated(r + 4.1)])
			_band.draw_colored_polygon(tri, c1)
			_band.draw_polyline(tri + PackedVector2Array([tri[0]]), Style.INK, 2.0, true)
