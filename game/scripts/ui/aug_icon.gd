# 은총(증강) 카드 그림: 이모지 대신 직접 그린 스티커풍 그림 (docs/DESIGN_RULES.md 1장)
# ItemIcon 과 같은 화풍: 흰 스티커 여백 → 잉크 외곽선 → 파스텔 속. 디자인 좌표 0..100.
# 비유(🌈)가 아니라 게임 속 물건(카드, 와일디, 슈틀링)으로 효과를 보여 준다.
class_name AugIcon
extends Control

const INK := Color("#3a2d4f")
const PAPER := Color("#fffdf8")
const W_INK := 2.8   # 잉크 선 굵기
const W_RIM := 4.0   # 흰 스티커 여백(잉크 선 바깥)
const DRAWN := ["bottom_deal", "dyschromatopsia", "oneness"]

var aug_id := ""

static func has(id: String) -> bool:
	return id in DRAWN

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

## 스티커 모양: 흰 여백 → 속 → 잉크 선
static func _shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color, rim := true) -> void:
	var c := _closed(pts)
	if rim:
		ci.draw_polyline(c, Color.WHITE, W_INK + W_RIM * 2, true)
	ci.draw_colored_polygon(pts, fill)
	ci.draw_polyline(c, INK, W_INK, true)

static func _dot(ci: CanvasItem, p: Vector2, rad: float, fill: Color, rim := false) -> void:
	if rim:
		ci.draw_circle(p, rad + W_INK / 2 + W_RIM, Color.WHITE)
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
	_shape(ci, _rrect(21, 16, 6), INK, false)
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
		ci.draw_circle(c, rad + W_INK / 2 + W_RIM, Color.WHITE)
	ci.draw_line(l, r, Color.WHITE, W_INK + W_RIM * 2, true)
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
	ci.draw_line(a0, a1, Color.WHITE, 2.6 + W_RIM * 2, true)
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
