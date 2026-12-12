# 은총(증강) 카드 그림: 이모지 대신 직접 그린 스티커풍 그림 (docs/DESIGN_RULES.md 1장)
# ItemIcon 과 같은 잉크 외곽선 + 파스텔 속. 카드 바탕이 흰색이라 물건마다 흰 여백은 두지 않는다
# (겹친 물건 사이에 흰 띠가 생겨 따로 오려 붙인 것처럼 보였다). 디자인 좌표 0..100.
# 비유(🌈)가 아니라 게임 속 물건(카드, 와일디, 슈틀링)으로 효과를 보여 준다.
class_name AugIcon
extends Control

const INK := Color("#3a2d4f")
const PAPER := Color("#fffdf8")
const W_INK := 2.8   # 잉크 선 굵기

var aug_id := ""

static func make(id: String, px: float) -> AugIcon:
	var c := AugIcon.new()
	c.aug_id = id
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _draw() -> void:
	var s := minf(size.x, size.y)
	paint(self, aug_id, Rect2((size - Vector2(s, s)) / 2, Vector2(s, s)))

static func paint(ci: CanvasItem, id: String, r: Rect2) -> void:
	var base := Transform2D(0.0, Vector2(r.size.x / 100.0, r.size.x / 100.0), 0.0, r.position)
	match id:
		"bottom_deal": _bottom_deal(ci, base)
		"dyschromatopsia": _dyschromatopsia(ci, base)
		"oneness": _oneness(ci, base)
		"prepper": _prepper(ci, base)
		"sharp_cards": _sharp_cards(ci, base)
		"chip_invest": _chip_invest(ci, base)
		"utilization": _utilization(ci, base)
		"biorhythm": _biorhythm(ci, base)
		"gear": _gear(ci, base)
		"prob_warp": _prob_warp(ci, base)
		"phase_shift": _phase_shift(ci, base)
		"pattern_jam": _pattern_jam(ci, base)
		"overload": _overload(ci, base)
		"unstable_sync": _unstable_sync(ci, base)
		"thick_hide": _thick_hide(ci, base)
		"quick_hands": _quick_hands(ci, base)
		"study_notes": _study_notes(ci, base)
		"mana_tea": _mana_tea(ci, base)
		"vampire_chip": _vampire_chip(ci, base)
		"magnifier": _magnifier(ci, base)
		"royal_seal": _royal_seal(ci, base)
		"treasure_chest": _treasure_chest(ci, base)
		"opening_guard": _opening_guard(ci, base)
		"full_deck": _full_deck(ci, base)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ───────────────────────── 그리기 도구 ─────────────────────────
static func _at(ci: CanvasItem, base: Transform2D, pos: Vector2, rot_deg := 0.0) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(deg_to_rad(rot_deg), pos))

## 둥근 사각형 꼭짓점 (중심 0,0)
static func _rrect(w: float, h: float, rad: float, seg := 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs := [Vector2(w / 2 - rad, -h / 2 + rad), Vector2(w / 2 - rad, h / 2 - rad), Vector2(-w / 2 + rad, h / 2 - rad), Vector2(-w / 2 + rad, -h / 2 + rad)]
	for i in 4:
		for k in seg + 1:
			var a := -PI / 2 + i * PI / 2 + k * (PI / 2) / seg
			pts.append(cs[i] + Vector2(cos(a), sin(a)) * rad)
	return pts

static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var c := pts.duplicate()
	c.append(pts[0])
	return c

## 모양: 속 → 잉크 선
static func _shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	var c := _closed(pts)
	ci.draw_colored_polygon(pts, fill)
	ci.draw_polyline(c, INK, W_INK, true)

static func _dot(ci: CanvasItem, p: Vector2, rad: float, fill: Color) -> void:
	ci.draw_circle(p, rad + W_INK / 2, INK)
	ci.draw_circle(p, rad - W_INK / 2, fill)

static func _diamond(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.72, 0), c + Vector2(0, s), c + Vector2(-s * 0.72, 0)]), col)

static func _heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(-s * 0.45, -s * 0.2), s * 0.5, col)
	ci.draw_circle(c + Vector2(s * 0.45, -s * 0.2), s * 0.5, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.93, -s * 0.05), c + Vector2(s * 0.93, -s * 0.05), c + Vector2(0, s * 0.95)]), col)

static func _speed(ci: CanvasItem, a: Vector2, b: Vector2, w := 3.0, col := INK) -> void:
	ci.draw_line(a, b, col, w, true)
	ci.draw_circle(a, w / 2, col)
	ci.draw_circle(b, w / 2, col)

# ───────────────────────── 밑장빼기 ─────────────────────────
# 카드 더미 맨 아래에서 와일디(조커) 카드가 쓱 빠져나온다.
static func _card_back(ci: CanvasItem) -> void:
	_shape(ci, _rrect(34, 48, 6), Color("#ffe1ec"))
	ci.draw_polyline(_closed(_rrect(25, 39, 3.5)), Color("#ff8fbd"), 1.8, true)
	for i in 3:
		_diamond(ci, Vector2(0, -10 + i * 10), 3.4, Color("#ff8fbd"))

static func _bottom_deal(ci: CanvasItem, base: Transform2D) -> void:
	# 빠져나오는 조커 카드 (더미 아래 → 먼저 그린다)
	_at(ci, base, Vector2(67, 66), 14)
	_shape(ci, _rrect(36, 50, 6), PAPER)
	# 와일디 얼굴: 머리띠 + 둥근 모니터 머리 + 하늘색 눈 + 귀마개
	ci.draw_arc(Vector2(0, 1), 12.5, PI * 1.08, PI * 1.92, 14, INK, 2.6, true)
	_shape(ci, _rrect(21, 16, 6), INK)
	ci.draw_circle(Vector2(-4.6, 2), 2.5, Color("#7ff0ff"))
	ci.draw_circle(Vector2(4.6, 2), 2.5, Color("#7ff0ff"))
	ci.draw_arc(Vector2(0, 5.5), 2.2, 0.3, PI - 0.3, 6, Color("#7ff0ff"), 1.4, true)
	_dot(ci, Vector2(-12.5, 1), 3.3, Color("#ff5fa2"))
	_dot(ci, Vector2(12.5, 1), 3.3, Color("#ff5fa2"))
	var f := Style.font()
	ci.draw_string(f, Vector2(-15, -13), "J", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#a35cff"))
	ci.draw_string(f, Vector2(9, 22), "J", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#a35cff"))
	# 카드 더미 (뒤 → 앞)
	_at(ci, base, Vector2(32, 35), -12)
	_card_back(ci)
	_at(ci, base, Vector2(30, 32), -6)
	_card_back(ci)
	_at(ci, base, Vector2(29, 29), 0)
	_card_back(ci)
	# 쓱 빠지는 선
	_at(ci, base, Vector2.ZERO)
	_speed(ci, Vector2(24, 66), Vector2(38, 69), 2.6)
	_speed(ci, Vector2(20, 76), Vector2(40, 80), 2.6)
	_speed(ci, Vector2(30, 87), Vector2(46, 89), 2.2)

# ───────────────────────── 색각이상 ─────────────────────────
# ♦ 카드를 분홍 안경 너머로 보면, 렌즈 안쪽만 ♥ 빛깔로 보인다.
static func _circle_pts(c: Vector2, rad: float, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(c + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * rad)
	return p

static func _dyschromatopsia(ci: CanvasItem, base: Transform2D) -> void:
	var dia := Color("#ff8a3d")
	var hrt := Color("#e2475f")
	# 뒤의 ♥ 카드
	_at(ci, base, Vector2(63, 36), 12)
	_shape(ci, _rrect(34, 48, 6), PAPER)
	_heart(ci, Vector2(0, -5), 8.5, hrt)
	# 앞의 ♦ 카드 (월드 좌표로 그려야 렌즈와 겹쳐 자를 수 있다)
	_at(ci, base, Vector2.ZERO)
	var card := Transform2D(deg_to_rad(-9), Vector2(37, 40))
	var cpts := PackedVector2Array()
	for p in _rrect(34, 48, 6):
		cpts.append(card * p)
	_shape(ci, cpts, PAPER)
	var dpts := PackedVector2Array()
	for p in [Vector2(0, -15), Vector2(10.5, 0), Vector2(0, 15), Vector2(-10.5, 0)]:
		dpts.append(card * (p + Vector2(0, 3)))
	ci.draw_colored_polygon(dpts, dia)
	# 안경
	var l := Vector2(38, 59)
	var r := Vector2(66, 55)
	var rad := 13.0
	for c in [l, r]:
		ci.draw_circle(c, rad, Color(1, 0.72, 0.84, 0.42))
	for part in Geometry2D.intersect_polygons(dpts, _circle_pts(l, rad)): # 렌즈 안의 ♦ 는 ♥ 빛깔
		ci.draw_colored_polygon(part, hrt)
	ci.draw_arc(l, rad, 0, TAU, 32, INK, W_INK, true)
	ci.draw_arc(r, rad, 0, TAU, 32, INK, W_INK, true)
	var mid := (l + r) / 2
	ci.draw_arc(mid + Vector2(0, 2), 4.5, PI * 1.15, PI * 1.85, 8, INK, W_INK, true)
	ci.draw_line(l + Vector2(-rad, -3), l + Vector2(-rad - 6, -7), INK, W_INK, true)
	ci.draw_line(r + Vector2(rad, -3), r + Vector2(rad + 6, -8), INK, W_INK, true)
	for c in [l, r]: # 렌즈 반짝임
		ci.draw_arc(c + Vector2(-3, -3), 7, PI * 1.05, PI * 1.45, 6, Color(1, 1, 1, 0.95), 2.2, true)

# ───────────────────────── 물아일체 ─────────────────────────
# 슈틀링이 옆으로 몸을 비키고, 원래 자리에는 잎사귀 잔상만 남아 화살이 지나간다.
static func _blob(ci: CanvasItem, c: Vector2, col: Color, alpha := 1.0) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var rx := 20.0
		var ry := 18.0 + (2.0 if sin(a) > 0 else 0.0) # 아래가 살짝 퍼진 물방울 몸
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	if alpha >= 1.0:
		_shape(ci, pts, col)
	else:
		ci.draw_colored_polygon(pts, Color(col, alpha))
		var cl := _closed(pts)
		for i in range(0, cl.size() - 1, 2): # 점선 잔상
			ci.draw_line(cl[i], cl[i + 1], Color(INK, 0.55), 2.2, true)

static func _leaf(ci: CanvasItem, c: Vector2, rot: float, s: float, col: Color) -> void:
	var x := Transform2D(rot, c)
	var pts := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		pts.append(x * Vector2(lerpf(-s, s, t), -sin(t * PI) * s * 0.45))
	for i in range(11, 0, -1):
		var t := i / 12.0
		pts.append(x * Vector2(lerpf(-s, s, t), sin(t * PI) * s * 0.45))
	ci.draw_colored_polygon(pts, col)
	ci.draw_polyline(_closed(pts), INK, 2.2, true)
	ci.draw_line(x * Vector2(-s * 0.8, 0), x * Vector2(s * 0.8, 0), INK, 1.6, true)

static func _oneness(ci: CanvasItem, base: Transform2D) -> void:
	var mint := Color("#8fe3b8")
	_at(ci, base, Vector2.ZERO)
	# 잔상 (원래 자리): 흐린 몸 + 점선 + 흩날리는 잎
	_blob(ci, Vector2(36, 50), mint, 0.45)
	_leaf(ci, Vector2(24, 38), -0.6, 6.5, Color("#b6ef9a"))
	_leaf(ci, Vector2(48, 63), 0.8, 5.5, Color("#9ee08a"))
	_leaf(ci, Vector2(20, 62), 0.2, 4.5, Color("#c8f5a8"))
	# 잔상을 꿰뚫고 지나가는 화살
	var a0 := Vector2(8, 52)
	var a1 := Vector2(60, 46)
	ci.draw_line(a0, a1, INK, 2.6, true)
	_shape(ci, PackedVector2Array([Vector2(70, 45), Vector2(58, 40), Vector2(60, 52)]), Color("#c8d4e8"))
	ci.draw_colored_polygon(PackedVector2Array([a0, Vector2(2, 45), Vector2(14, 50)]), Color("#ff8fbd"))
	ci.draw_colored_polygon(PackedVector2Array([a0, Vector2(3, 59), Vector2(14, 54)]), Color("#ff8fbd"))
	# 옆으로 비킨 슈틀링 (기울어진 몸)
	_at(ci, base, Vector2(72, 72), 18)
	_blob(ci, Vector2.ZERO, mint)
	ci.draw_circle(Vector2(-7, -3), 2.8, INK)
	ci.draw_circle(Vector2(7, -3), 2.8, INK)
	ci.draw_circle(Vector2(-6, -4.1), 1.0, Color.WHITE)
	ci.draw_circle(Vector2(8, -4.1), 1.0, Color.WHITE)
	ci.draw_circle(Vector2(-12, 4), 3.0, Color(1, 0.5, 0.6, 0.55))
	ci.draw_circle(Vector2(12, 4), 3.0, Color(1, 0.5, 0.6, 0.55))
	ci.draw_arc(Vector2(0, 3), 3.0, 0.2, PI - 0.2, 8, INK, 1.8, true)
	_leaf(ci, Vector2(3, -21), -0.35, 7.5, Color("#9ee08a")) # 머리 위 새싹 잎
	# 비키는 움직임 선
	_at(ci, base, Vector2.ZERO)
	_speed(ci, Vector2(46, 82), Vector2(53, 80), 2.4)
	_speed(ci, Vector2(45, 72), Vector2(51, 71), 2.4)

# ───────────────────────── 공용 조각 ─────────────────────────
static func _glyph(ci: CanvasItem, c: Vector2, ch: String, sz: int, col: Color) -> void:
	var f := Style.font()
	var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
	ci.draw_string(f, c + Vector2(-w.x / 2, sz * 0.36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

static func _ellipse(c: Vector2, rx: float, ry: float, a0 := 0.0, a1 := TAU, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p

static func _drop(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -s * 1.5)])
	for i in 15:
		var a := lerpf(-0.15, PI + 0.15, i / 14.0)
		pts.append(c + Vector2(cos(a) * s, sin(a) * s))
	_shape(ci, pts, col)
	ci.draw_arc(c + Vector2(-s * 0.15, s * 0.1), s * 0.55, PI * 0.6, PI * 0.95, 5, Color(1, 1, 1, 0.85), 1.8, true)

static func _plus(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_line(c + Vector2(-s, 0), c + Vector2(s, 0), INK, s * 0.9 + 2.4, true)
	ci.draw_line(c + Vector2(0, -s), c + Vector2(0, s), INK, s * 0.9 + 2.4, true)
	ci.draw_line(c + Vector2(-s + 1, 0), c + Vector2(s - 1, 0), col, s * 0.9 - 0.6, true)
	ci.draw_line(c + Vector2(0, -s + 1), c + Vector2(0, s - 1), col, s * 0.9 - 0.6, true)

static func _twinkle(ci: CanvasItem, c: Vector2, s: float, col := Color("#ffd35c")) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := -PI / 2 + i * PI / 4
		pts.append(c + Vector2(cos(a), sin(a)) * (s if i % 2 == 0 else s * 0.32))
	_shape(ci, pts, col)

static func _mini_face(ci: CanvasItem, c: Vector2, sleepy := false) -> void:
	if sleepy:
		ci.draw_arc(c + Vector2(-7, -2), 2.6, 0.2, PI - 0.2, 6, INK, 1.8, true)
		ci.draw_arc(c + Vector2(7, -2), 2.6, 0.2, PI - 0.2, 6, INK, 1.8, true)
	else:
		ci.draw_circle(c + Vector2(-7, -3), 2.8, INK)
		ci.draw_circle(c + Vector2(7, -3), 2.8, INK)
		ci.draw_circle(c + Vector2(-6, -4.1), 1.0, Color.WHITE)
		ci.draw_circle(c + Vector2(8, -4.1), 1.0, Color.WHITE)
	ci.draw_circle(c + Vector2(-12, 4), 3.0, Color(1, 0.5, 0.6, 0.55))
	ci.draw_circle(c + Vector2(12, 4), 3.0, Color(1, 0.5, 0.6, 0.55))
	ci.draw_arc(c + Vector2(0, 3), 3.0, 0.2, PI - 0.2, 8, INK, 1.8, true)

# ───────────────────────── 생존주의자 ─────────────────────────
# 침낭을 얹은 빵빵한 배낭. 앞주머니에 하트 패치.
static func _prepper(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	ci.draw_arc(Vector2(50, 27), 10, PI, TAU, 12, INK, 4.5, true) # 손잡이
	ci.draw_arc(Vector2(50, 27), 10, PI, TAU, 12, Color("#c9874a"), 2.0, true)
	_at(ci, base, Vector2(50, 59))
	_shape(ci, _rrect(56, 58, 14), Color("#ffb46b")) # 몸통
	_shape(ci, PackedVector2Array([Vector2(-26, -14), Vector2(-24, -27), Vector2(24, -27), Vector2(26, -14), Vector2(14, -4), Vector2(-14, -4)]), Color("#ff9a4d")) # 덮개
	ci.draw_line(Vector2(-14, -4), Vector2(-14, 4), INK, W_INK, true) # 끈
	ci.draw_line(Vector2(14, -4), Vector2(14, 4), INK, W_INK, true)
	_dot(ci, Vector2(-14, 5), 2.6, Color("#ffd35c"))
	_dot(ci, Vector2(14, 5), 2.6, Color("#ffd35c"))
	_at(ci, base, Vector2(50, 73))
	_shape(ci, _rrect(34, 20, 6), Color("#ffd29a")) # 앞주머니
	_heart(ci, Vector2(0, -1), 6.5, Color("#e2475f"))
	_at(ci, base, Vector2(50, 27))
	_shape(ci, _rrect(62, 14, 7), Color("#8fd3ff")) # 침낭
	ci.draw_line(Vector2(-14, -7), Vector2(-14, 7), INK, 2.0, true)
	ci.draw_line(Vector2(14, -7), Vector2(14, 7), INK, 2.0, true)
	ci.draw_arc(Vector2(-31, 0), 4, -PI / 2, PI / 2, 6, INK, 1.8, true)
	_at(ci, base, Vector2.ZERO)
	_plus(ci, Vector2(86, 52), 6, Color("#7be08f"))
	_plus(ci, Vector2(14, 66), 4.5, Color("#7be08f"))

# ───────────────────────── 날카로운 카드 ─────────────────────────
# 가장자리가 칼날처럼 번쩍이는 ♠ 카드가 허공을 벤다.
static func _sharp_cards(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	for i in 3: # 베는 궤적
		ci.draw_arc(Vector2(40, 64), 40 - i * 7, PI * 1.05, PI * 1.6, 14, Color("#c8d4e8") if i else Color("#a9b7d0"), 3.2 - i * 0.6, true)
	_at(ci, base, Vector2(56, 50), 22)
	var card := _rrect(38, 54, 6)
	_shape(ci, card, PAPER)
	# 오른쪽·위 가장자리 칼날
	var edge := PackedVector2Array([Vector2(19, -21), Vector2(19, 21), Vector2(13, 21), Vector2(13, -21)])
	ci.draw_colored_polygon(edge, Color("#c8d4e8"))
	ci.draw_line(Vector2(16, -21), Vector2(16, 21), Color.WHITE, 1.6, true)
	ci.draw_polyline(_closed(card), INK, W_INK, true)
	ci.draw_line(Vector2(13, -24), Vector2(13, 24), INK, 1.6, true)
	_glyph(ci, Vector2(-3, 2), "♠", 30, Color("#3b4a6b"))
	_glyph(ci, Vector2(-11, -17), "A", 10, Color("#3b4a6b"))
	_at(ci, base, Vector2.ZERO)
	_twinkle(ci, Vector2(80, 20), 8, Color.WHITE)
	_twinkle(ci, Vector2(66, 84), 5, Color.WHITE)

# ───────────────────────── 칩 투자 ─────────────────────────
# 쌓인 칩 맨 위에서 새싹이 돋는다.
static func _chip(ci: CanvasItem, c: Vector2) -> void:
	var rx := 26.0
	var ry := 9.0
	var h := 8.0
	var side := _ellipse(c + Vector2(0, h), rx, ry, 0, PI, 16)
	side.append(c + Vector2(-rx, 0))
	var top := _ellipse(c, rx, ry, PI, 0, 16)
	for p in top:
		side.append(p)
	ci.draw_colored_polygon(side, Color("#f2b632"))
	for k in 5: # 칩 테두리 줄무늬
		var a := lerpf(0.35, PI - 0.35, k / 4.0)
		var p := c + Vector2(cos(a) * rx, sin(a) * ry)
		ci.draw_line(p + Vector2(0, 1.5), p + Vector2(0, h - 0.5), Color("#fff6d0"), 3.2, true)
	ci.draw_polyline(_closed(side), INK, W_INK, true)
	var face := _ellipse(c, rx, ry, 0, TAU, 28)
	ci.draw_colored_polygon(face, Color("#ffd35c"))
	ci.draw_polyline(face, INK, W_INK, true)
	ci.draw_polyline(_ellipse(c, rx * 0.62, ry * 0.62, 0, TAU, 24), Color("#e0a020"), 1.8, true)

static func _chip_invest(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	for i in 3:
		_chip(ci, Vector2(46, 80 - i * 12))
	# 새싹
	var root := Vector2(46, 56)
	ci.draw_polyline(PackedVector2Array([root, Vector2(47, 46), Vector2(50, 34)]), INK, 4.6, true)
	ci.draw_polyline(PackedVector2Array([root, Vector2(47, 46), Vector2(50, 34)]), Color("#5fcf62"), 2.2, true)
	_leaf(ci, Vector2(39, 32), 0.5, 10, Color("#9be35a"))
	_leaf(ci, Vector2(61, 27), -0.55, 12, Color("#7fd24a"))
	_twinkle(ci, Vector2(82, 36), 7)
	_twinkle(ci, Vector2(16, 44), 5)

# ───────────────────────── 응용 ─────────────────────────
# 단검 끝에서 빨간 출혈 방울과 초록 독 방울이 떨어진다.
static func _utilization(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2(60, 40), 220)
	_shape(ci, PackedVector2Array([Vector2(0, -34), Vector2(7, -26), Vector2(6, 8), Vector2(-6, 8), Vector2(-7, -26)]), Color("#e6ecf5")) # 날
	ci.draw_line(Vector2(0, -26), Vector2(0, 4), Color("#b4c2da"), 2.0, true)
	_shape(ci, _rrect(30, 7, 3), Color("#ffd35c")) # 날밑
	ci.draw_set_transform_matrix(base * Transform2D(deg_to_rad(220), Vector2(60, 40)) * Transform2D(0, Vector2(0, 11)))
	_shape(ci, _rrect(9, 18, 4), Color("#a35cff")) # 손잡이
	_dot(ci, Vector2(0, 12), 4, Color("#ff5fa2"))
	_at(ci, base, Vector2.ZERO)
	# 날 끝(좌하단)에 맺힌 방울들
	_drop(ci, Vector2(24, 82), 8.5, Color("#e2475f"))
	_drop(ci, Vector2(46, 86), 7, Color("#7be04a"))
	for d in [[Vector2(60, 76), Color("#7be04a")], [Vector2(14, 66), Color("#e2475f")]]:
		ci.draw_circle(d[0], 3.0, d[1])
		ci.draw_arc(d[0], 3.0, 0, TAU, 10, INK, 1.6, true)

# ───────────────────────── 생체 리듬 가속 ─────────────────────────
# 하트를 가로지르는 심전도 선 + 회복 더하기.
static func _biorhythm(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	var c := Vector2(50, 52)
	var s := 30.0
	var hp := PackedVector2Array()
	for i in 41:
		var t := TAU * i / 40.0
		var x := 16 * pow(sin(t), 3)
		var y := -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
		hp.append(c + Vector2(x, y) * (s / 16.0))
	_shape(ci, hp, Color("#ff7a8c"))
	ci.draw_arc(c + Vector2(-14, -12), 8, PI * 1.05, PI * 1.5, 6, Color("#ffd0d6"), 3.0, true)
	var ecg := PackedVector2Array([Vector2(4, 56), Vector2(28, 56), Vector2(34, 44), Vector2(42, 70), Vector2(51, 26), Vector2(59, 64), Vector2(65, 52), Vector2(70, 56), Vector2(96, 56)])
	ci.draw_polyline(ecg, Color.WHITE, 8.0, true)
	ci.draw_polyline(ecg, INK, 3.4, true)
	_plus(ci, Vector2(84, 24), 6, Color("#7be08f"))
	_plus(ci, Vector2(17, 28), 4.5, Color("#7be08f"))

# ───────────────────────── 보호구 장착 ─────────────────────────
# 둥근 냄비 뚜껑 방패에 화살이 튕겨 나간다.
static func _gear(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	var c := Vector2(44, 56)
	ci.draw_circle(c, 32 + W_INK / 2, INK)
	ci.draw_circle(c, 32 - W_INK / 2, Color("#9fd0ff"))
	ci.draw_arc(c, 23, 0, TAU, 32, Color("#6fb4f0"), 3.0, true)
	ci.draw_arc(c + Vector2(-4, -4), 26, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.9), 3.0, true)
	ci.draw_circle(c, 9 + W_INK / 2, INK)
	ci.draw_circle(c, 9 - W_INK / 2, Color("#ffd35c"))
	ci.draw_circle(c + Vector2(-2.5, -2.5), 2.6, Color("#fff6d0"))
	# 튕겨 나가는 화살 (꺾인 화살대)
	_at(ci, base, Vector2(76, 28), -35)
	ci.draw_line(Vector2(-14, 0), Vector2(12, 0), INK, 2.8, true)
	_shape(ci, PackedVector2Array([Vector2(-20, 0), Vector2(-11, -5), Vector2(-11, 5)]), Color("#c8d4e8"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(18, -6), Vector2(8, -2)]), Color("#ff8fbd"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(18, 6), Vector2(8, 2)]), Color("#ff8fbd"))
	_at(ci, base, Vector2.ZERO)
	for a in [-0.9, -0.45, 0.0]: # 팅! 충격선
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(Vector2(66, 44) + d * 7, Vector2(66, 44) + d * 14, INK, 2.6, true)

# ───────────────────────── 확률왜곡 ─────────────────────────
# 소용돌이 속의 주사위, 들어갈 뻔한 칩은 점선만 남고 사라진다.
static func _prob_warp(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	var sp := PackedVector2Array()
	for i in 60:
		var t := i / 59.0
		var a := t * TAU * 1.7
		sp.append(Vector2(44, 50) + Vector2(cos(a), sin(a)) * (8 + t * 34))
	ci.draw_polyline(sp, Color("#d6b8ff"), 5.0, true)
	# 주사위 (위·왼·오른 면)
	var c := Vector2(44, 52)
	var s := 18.0
	var top := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, -s * 0.5), c, c + Vector2(-s, -s * 0.5)])
	var left := PackedVector2Array([c + Vector2(-s, -s * 0.5), c, c + Vector2(0, s * 1.1), c + Vector2(-s, s * 0.6)])
	var right := PackedVector2Array([c, c + Vector2(s, -s * 0.5), c + Vector2(s, s * 0.6), c + Vector2(0, s * 1.1)])
	_shape(ci, left, Color("#ffe1ec"))
	_shape(ci, right, Color("#ffc2da"))
	_shape(ci, top, PAPER)
	ci.draw_circle(c + Vector2(0, -s * 0.5), 3.0, Color("#e2475f"))
	for t in [0.25, 0.5, 0.75]: # 왼쪽 면 3
		ci.draw_circle(left[0] + (left[1] - left[0]) * t + (left[3] - left[0]) * t, 2.2, INK)
	for t in [0.3, 0.7]: # 오른쪽 면 2
		ci.draw_circle(right[0] + (right[1] - right[0]) * t + (right[3] - right[0]) * t, 2.2, INK)
	# 사라지는 칩 (점선 + 반짝)
	var cc := Vector2(80, 76)
	ci.draw_circle(cc, 11, Color(1, 0.83, 0.36, 0.35))
	for i in 12:
		var a0 := TAU * i / 12.0
		ci.draw_arc(cc, 11, a0, a0 + TAU / 24.0, 4, INK, 2.2, true)
	_twinkle(ci, Vector2(66, 88), 5)
	_twinkle(ci, Vector2(92, 62), 4)

# ───────────────────────── 위상전이 ─────────────────────────
# 쓰러진 슈틀링 위로 같은 아이가 반짝이며 다시 일어난다.
static func _phase_shift(ci: CanvasItem, base: Transform2D) -> void:
	var mint := Color("#8fe3b8")
	_at(ci, base, Vector2(36, 82))
	var flat := _ellipse(Vector2.ZERO, 22, 9, 0, TAU, 28)
	_shape(ci, flat, Color("#c9d6cf"))
	ci.draw_arc(Vector2(-6, -1), 2.4, 0.2, PI - 0.2, 6, INK, 1.8, true)
	ci.draw_arc(Vector2(6, -1), 2.4, 0.2, PI - 0.2, 6, INK, 1.8, true)
	_at(ci, base, Vector2.ZERO)
	for i in 3: # 위로 오르는 점선 화살
		ci.draw_line(Vector2(50, 70 - i * 7), Vector2(53, 66 - i * 7), Color(INK, 0.6), 2.4, true)
	_at(ci, base, Vector2(62, 40))
	ci.draw_arc(Vector2(0, -27), 11, 0, TAU, 24, Color("#ffd35c"), 3.4, true) # 머리 위 고리
	_blob(ci, Vector2.ZERO, mint)
	_mini_face(ci, Vector2.ZERO)
	_leaf(ci, Vector2(3, -21), -0.35, 7, Color("#9ee08a"))
	_at(ci, base, Vector2.ZERO)
	_twinkle(ci, Vector2(88, 28), 6)
	_twinkle(ci, Vector2(36, 26), 5)
	# 반만 찬 하트
	var hc := Vector2(87, 62)
	_heart(ci, hc, 9, INK)
	_heart(ci, hc + Vector2(0, -0.5), 7, Color("#f1eaf6"))
	ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-8, 1.2), hc + Vector2(8, 1.2), hc + Vector2(0, 6.6)]), Color("#ff5f6d"))

# ───────────────────────── 패턴 교란 ─────────────────────────
# 계단처럼 한 칸씩 올라가는 카드 세 장, 그 위로 크게 휘는 화살.
static func _pattern_jam(ci: CanvasItem, base: Transform2D) -> void:
	var suits := [["♣", Color("#2f9e6e")], ["♦", Color("#ff8a3d")], ["♥", Color("#e2475f")]]
	for i in 3:
		_at(ci, base, Vector2(24 + i * 24, 72 - i * 13), -8 + i * 8)
		_shape(ci, _rrect(26, 36, 5), PAPER)
		_glyph(ci, Vector2(0, 1), suits[i][0], 20, suits[i][1])
	_at(ci, base, Vector2.ZERO)
	var arc := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		arc.append(Vector2(lerpf(14, 74, t), 40 - sin(t * PI * 0.85) * 26 + t * 0))
	ci.draw_polyline(arc, INK, 7.5, true)
	ci.draw_polyline(arc, Color("#ff5fa2"), 4.0, true)
	var tip := arc[arc.size() - 1]
	var d := (tip - arc[arc.size() - 3]).normalized()
	var n := Vector2(-d.y, d.x)
	_shape(ci, PackedVector2Array([tip + d * 12, tip + n * 8, tip - n * 8]), Color("#ff5fa2"))

# ───────────────────────── 과부하 ─────────────────────────
# 칸이 꽉 찬 건전지에서 번개가 튄다.
static func _overload(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2(46, 56))
	_shape(ci, _rrect(64, 34, 8), PAPER)
	ci.draw_set_transform_matrix(base * Transform2D(0, Vector2(80.5, 56)))
	_shape(ci, _rrect(7, 14, 2.5), Color("#c8d4e8"))
	_at(ci, base, Vector2(46, 56))
	var cols := [Color("#ffd35c"), Color("#ffa53d"), Color("#ff5f4d")]
	for i in 3:
		var cell := _rrect(16, 24, 3.5)
		var off := Vector2(-19 + i * 19, 0)
		var pts := PackedVector2Array()
		for p in cell:
			pts.append(p + off)
		ci.draw_colored_polygon(pts, cols[i])
		ci.draw_polyline(_closed(pts), INK, 1.8, true)
	_at(ci, base, Vector2.ZERO)
	_shape(ci, PackedVector2Array([Vector2(58, 14), Vector2(40, 46), Vector2(52, 46), Vector2(42, 84), Vector2(66, 44), Vector2(54, 44), Vector2(66, 14)]), Color("#fff07a"))
	for a in [-0.6, 0.0, 0.6]:
		var dd := Vector2(cos(a), sin(a))
		ci.draw_line(Vector2(86, 56) + dd * 6, Vector2(86, 56) + dd * 12, INK, 2.6, true)

# ───────────────────────── 불안정 동조 ─────────────────────────
# 절반 아래로 깎인 적의 체력 바 위에 조준선이 겹친다.
static func _unstable_sync(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2(50, 70))
	var bar := _rrect(76, 16, 8)
	ci.draw_colored_polygon(bar, Color("#efe6f3"))
	var fill := PackedVector2Array()
	for p in _rrect(30, 16, 8):
		fill.append(p + Vector2(-23, 0))
	ci.draw_colored_polygon(fill, Color("#ff5f6d"))
	ci.draw_line(Vector2(-34, -3), Vector2(-14, -3), Color(1, 1, 1, 0.7), 2.4, true)
	for k in 3: # 깎인 자리의 금
		ci.draw_line(Vector2(-7 + k * 4, -8 + k * 6), Vector2(-4 + k * 4, -3 + k * 6), INK, 1.8, true)
	ci.draw_polyline(_closed(bar), INK, W_INK, true)
	_at(ci, base, Vector2.ZERO)
	var c := Vector2(58, 38)
	ci.draw_arc(c, 20, 0, TAU, 36, INK, 5.6, true)
	ci.draw_arc(c, 20, 0, TAU, 36, Color("#ff5fa2"), 3.0, true)
	ci.draw_arc(c, 8, 0, TAU, 20, Color("#ff5fa2"), 2.4, true)
	for dd in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		ci.draw_line(c + dd * 14, c + dd * 27, INK, 5.0, true)
		ci.draw_line(c + dd * 15, c + dd * 26, Color("#ff5fa2"), 2.2, true)
	ci.draw_circle(c, 2.6, INK)

# ───────────────────────── 두꺼운 털가죽 ─────────────────────────
# 북슬북슬한 털이 덮인 방패.
static func _thick_hide(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2(50, 54))
	var sh := PackedVector2Array() # 방패: 위는 살짝 둥글고 아래는 뾰족
	for i in 9:
		var a := lerpf(PI * 1.15, PI * 1.85, i / 8.0)
		sh.append(Vector2(cos(a) * 44, 18 + sin(a) * 44))
	sh.append(Vector2(36, 10))
	sh.append(Vector2(22, 26))
	sh.append(Vector2(0, 38))
	sh.append(Vector2(-22, 26))
	sh.append(Vector2(-36, 10))
	_shape(ci, sh, Color("#d39a63"))
	# 북슬한 털: 가장자리를 따라 작은 털 뭉치
	for p in [Vector2(-24, -16), Vector2(-12, -21), Vector2(0, -23), Vector2(12, -21), Vector2(24, -16)]:
		ci.draw_circle(p, 6.8, INK)
		ci.draw_circle(p, 5.0, Color("#f3d3a6"))
	for k in 3: # 털결
		ci.draw_arc(Vector2(-14 + k * 14, 0), 5, PI * 0.15, PI * 0.85, 6, Color("#a86c3a"), 2.0, true)
	# 가운데 발바닥 도장
	ci.draw_circle(Vector2(0, 16), 6.5, Color("#fff1dc"))
	for p in [Vector2(-7, 6), Vector2(-2.5, 3.5), Vector2(2.5, 3.5), Vector2(7, 6)]:
		ci.draw_circle(p, 2.4, Color("#fff1dc"))
	_at(ci, base, Vector2.ZERO)
	_plus(ci, Vector2(86, 24), 6, Color("#8fd3ff"))
	_plus(ci, Vector2(14, 30), 4.5, Color("#c9b6ff"))

# ───────────────────────── 재빠른 손놀림 ─────────────────────────
# 카드 세 장이 휙휙 날아간다.
static func _quick_hands(ci: CanvasItem, base: Transform2D) -> void:
	for i in 3:
		_at(ci, base, Vector2(36 + i * 18, 62 - i * 12), -14 + i * 12)
		_shape(ci, _rrect(26, 36, 5), PAPER)
		_glyph(ci, Vector2(0, 1), ["♣", "♦", "♠"][i], 18, Color("#3b4a6b") if i != 1 else Color("#e2475f"))
	_at(ci, base, Vector2.ZERO)
	for k in 3:
		_speed(ci, Vector2(8, 46 + k * 12), Vector2(20 - k * 3, 46 + k * 12), 2.6)
	_twinkle(ci, Vector2(86, 24), 7)

# ───────────────────────── 연습 일지 ─────────────────────────
# 펼친 공책과 연필, 위로 오르는 화살표.
static func _study_notes(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2(44, 62))
	_shape(ci, PackedVector2Array([Vector2(0, -22), Vector2(-34, -26), Vector2(-34, 22), Vector2(0, 26)]), PAPER)
	_shape(ci, PackedVector2Array([Vector2(0, -22), Vector2(34, -26), Vector2(34, 22), Vector2(0, 26)]), Color("#fff4dc"))
	for k in 4:
		ci.draw_line(Vector2(-28, -14 + k * 9), Vector2(-6, -12 + k * 9), Color("#b9c6e0"), 1.8, true)
	_glyph(ci, Vector2(16, -9), "XP", 12, Color("#4a9df8"))
	for k in 2:
		ci.draw_line(Vector2(6, 4 + k * 9), Vector2(28, 2 + k * 9), Color("#b9c6e0"), 1.8, true)
	_at(ci, base, Vector2(82, 52), 25)
	_shape(ci, _rrect(9, 40, 2), Color("#ffd35c")) # 연필
	_shape(ci, PackedVector2Array([Vector2(-4.5, 20), Vector2(4.5, 20), Vector2(0, 29)]), Color("#ffd29a"))
	_shape(ci, _rrect(9, 7, 2), Color("#ff8fbd"))
	_at(ci, base, Vector2.ZERO)
	_shape(ci, PackedVector2Array([Vector2(18, 26), Vector2(28, 12), Vector2(38, 26), Vector2(32, 26), Vector2(32, 36), Vector2(24, 36), Vector2(24, 26)]), Color("#7be08f"))

# ───────────────────────── 마나 차 ─────────────────────────
# 푸른 김이 오르는 찻잔.
static func _mana_tea(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	ci.draw_arc(Vector2(74, 58), 10, -PI / 2, PI / 2, 12, INK, 6.0, true) # 손잡이
	ci.draw_arc(Vector2(74, 58), 10, -PI / 2, PI / 2, 12, Color("#ffd1e3"), 2.4, true)
	var cup := PackedVector2Array([Vector2(24, 46), Vector2(76, 46)])
	for i in 13:
		var a := lerpf(0.0, PI, i / 12.0)
		cup.append(Vector2(50 + cos(a) * 26, 46 + sin(a) * 30))
	_shape(ci, cup, Color("#ffd1e3"))
	ci.draw_colored_polygon(_ellipse(Vector2(50, 47), 24, 5, 0, TAU, 20), Color("#6fc3ff")) # 차
	_shape(ci, _ellipse(Vector2(50, 84), 34, 6, 0, TAU, 24), Color("#c9b6ff")) # 받침
	_drop(ci, Vector2(50, 62), 6.5, Color("#6fc3ff"))
	for k in 3: # 김
		var x := 36.0 + k * 14
		ci.draw_polyline(PackedVector2Array([Vector2(x, 38), Vector2(x - 4, 30), Vector2(x + 3, 22), Vector2(x - 2, 13)]), Color("#8fd3ff"), 3.2, true)

# ───────────────────────── 흡혈 칩 ─────────────────────────
# 송곳니가 난 칩과 빨간 방울.
static func _vampire_chip(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	_chip(ci, Vector2(48, 56))
	for x in [40.0, 56.0]: # 송곳니
		_shape(ci, PackedVector2Array([Vector2(x - 4, 63), Vector2(x + 4, 63), Vector2(x, 75)]), Color.WHITE)
	ci.draw_circle(Vector2(41, 54), 2.6, INK)
	ci.draw_circle(Vector2(55, 54), 2.6, INK)
	_drop(ci, Vector2(78, 76), 7.5, Color("#e2475f"))
	_heart(ci, Vector2(80, 30), 8, INK)
	_heart(ci, Vector2(80, 30), 6.2, Color("#ff5f8a"))
	_twinkle(ci, Vector2(18, 30), 6)

# ───────────────────────── 돋보기 ─────────────────────────
# 돋보기 안에서 카드의 약점(별)이 크게 보인다.
static func _magnifier(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2(30, 34), -10)
	_shape(ci, _rrect(30, 42, 5), PAPER)
	_glyph(ci, Vector2(0, 2), "♥", 20, Color("#e2475f"))
	_at(ci, base, Vector2.ZERO)
	ci.draw_line(Vector2(66, 66), Vector2(86, 88), INK, 12.0, true) # 손잡이
	ci.draw_line(Vector2(67, 67), Vector2(85, 87), Color("#a35cff"), 7.0, true)
	ci.draw_circle(Vector2(52, 52), 24, INK)
	ci.draw_circle(Vector2(52, 52), 20.5, Color("#dff3ff"))
	_twinkle(ci, Vector2(52, 52), 13, Color("#ff7a3d"))
	ci.draw_arc(Vector2(52, 52), 15, PI * 1.1, PI * 1.45, 6, Color.WHITE, 3.0, true)

# ───────────────────────── 왕의 인장 ─────────────────────────
# 왕관이 찍힌 붉은 밀랍 인장과 리본.
static func _royal_seal(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	_shape(ci, PackedVector2Array([Vector2(36, 62), Vector2(46, 66), Vector2(38, 92), Vector2(32, 84), Vector2(24, 88)]), Color("#4a9df8"))
	_shape(ci, PackedVector2Array([Vector2(64, 62), Vector2(54, 66), Vector2(62, 92), Vector2(68, 84), Vector2(76, 88)]), Color("#4a9df8"))
	var seal := PackedVector2Array()
	for i in 24: # 울퉁불퉁한 밀랍 가장자리
		var a := TAU * i / 24.0
		seal.append(Vector2(50, 46) + Vector2(cos(a), sin(a)) * (30.0 if i % 2 == 0 else 27.0))
	_shape(ci, seal, Color("#e2475f"))
	ci.draw_arc(Vector2(50, 46), 20, 0, TAU, 28, Color("#b8304a"), 2.4, true)
	_at(ci, base, Vector2(50, 47))
	_shape(ci, PackedVector2Array([Vector2(-13, 7), Vector2(-14, -8), Vector2(-6, -1), Vector2(0, -12), Vector2(6, -1), Vector2(14, -8), Vector2(13, 7)]), Color("#ffd35c"))
	_at(ci, base, Vector2.ZERO)
	_twinkle(ci, Vector2(84, 18), 7, Color.WHITE)

# ───────────────────────── 보물 상자 ─────────────────────────
# 뚜껑이 열린 상자에 칩이 넘친다.
static func _treasure_chest(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2(50, 66))
	_shape(ci, PackedVector2Array([Vector2(-32, -22), Vector2(-26, -44), Vector2(26, -44), Vector2(32, -22)]), Color("#b8743f")) # 열린 뚜껑
	_at(ci, base, Vector2.ZERO)
	for c in [Vector2(36, 46), Vector2(52, 40), Vector2(66, 46), Vector2(44, 34)]:
		ci.draw_circle(c, 9.5, INK)
		ci.draw_circle(c, 7.6, Color("#ffd35c"))
		ci.draw_arc(c, 4.6, 0, TAU, 12, Color("#e0a020"), 1.6, true)
	_at(ci, base, Vector2(50, 66))
	_shape(ci, _rrect(64, 34, 6), Color("#c98a55"))
	ci.draw_line(Vector2(-32, -6), Vector2(32, -6), INK, 2.0, true)
	_shape(ci, _rrect(12, 14, 3), Color("#ffd35c")) # 자물쇠
	_at(ci, base, Vector2.ZERO)
	_twinkle(ci, Vector2(18, 26), 7)
	_twinkle(ci, Vector2(84, 28), 9)

# ───────────────────────── 개전 방어막 ─────────────────────────
# 비눗방울 같은 방어막 안의 슈틀링.
static func _opening_guard(ci: CanvasItem, base: Transform2D) -> void:
	_at(ci, base, Vector2.ZERO)
	ci.draw_circle(Vector2(50, 52), 38, Color(0.56, 0.83, 1.0, 0.35))
	_blob(ci, Vector2(50, 58), Color("#ffc4dd"))
	ci.draw_circle(Vector2(43, 55), 2.8, INK)
	ci.draw_circle(Vector2(57, 55), 2.8, INK)
	ci.draw_arc(Vector2(50, 61), 3.0, 0.2, PI - 0.2, 8, INK, 1.8, true)
	ci.draw_arc(Vector2(50, 52), 38, 0, TAU, 40, INK, W_INK, true)
	ci.draw_arc(Vector2(50, 52), 32, PI * 1.08, PI * 1.42, 8, Color.WHITE, 4.0, true)
	for k in 3: # 튕겨 나가는 공격
		var a := -0.6 + k * 0.5
		var c := Vector2(50, 52) + Vector2(cos(a), sin(a)) * 44
		_speed(ci, c, c + Vector2(cos(a), sin(a)) * 8, 2.6)

# ───────────────────────── 풀 덱 ─────────────────────────
# 네 가지 무늬 카드가 부채처럼 펼쳐진다.
static func _full_deck(ci: CanvasItem, base: Transform2D) -> void:
	var suits := [["♠", "#3b4a6b"], ["♥", "#e2475f"], ["♦", "#ff7a3d"], ["♣", "#3a8a4f"]]
	for i in 4:
		var ang := -33.0 + i * 22.0
		ci.draw_set_transform_matrix(base * Transform2D(deg_to_rad(ang), Vector2(50, 84)) * Transform2D(0, Vector2(0, -34)))
		_shape(ci, _rrect(28, 40, 5), PAPER)
		_glyph(ci, Vector2(0, -2), suits[i][0], 20, Color(suits[i][1]))
	_at(ci, base, Vector2.ZERO)
	_twinkle(ci, Vector2(16, 22), 6)
	_twinkle(ci, Vector2(86, 20), 8)
