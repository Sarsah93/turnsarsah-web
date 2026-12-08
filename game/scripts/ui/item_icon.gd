# 아이템 아이콘: 이모지 대신 직접 그린 스티커풍 배지 (잉크 외곽선 + 파스텔 원판 + 단계 테두리)
# 어느 CanvasItem 에서나 ItemIcon.paint(ci, id, rect) 로 그릴 수 있고, UI 에는 ItemIcon.make(id, px) 컨트롤을 쓴다.
# 1단계: 잉크 테두리 / 2단계: 은빛 테두리 + 점 2개 / 3단계: 금빛 테두리 + 반짝이 + 점 3개
class_name ItemIcon
extends Control

const INK := Color("#3a2d4f")
const TIER_RIM := [Color(), Color("#3a2d4f"), Color("#9fb4d6"), Color("#ffb21e")]

var item_id := ""

static func make(id: String, px: float) -> ItemIcon:
	var c := ItemIcon.new()
	c.item_id = id
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _draw() -> void:
	var s := minf(size.x, size.y)
	paint(self, item_id, Rect2((size - Vector2(s, s)) / 2, Vector2(s, s)))

## rect 안에 아이콘을 그린다(정사각형 기준, 디자인 좌표 0..100)
static func paint(ci: CanvasItem, id: String, r: Rect2) -> void:
	var d: Dictionary = Defs.item_def(id)
	if d.is_empty():
		return
	var k := r.size.x / 100.0
	ci.draw_set_transform(r.position, 0.0, Vector2(k, k))
	var col := Color.html(d.color)
	var tier: int = d.tier
	# 원판: 흰 스티커 여백 → 단계 테두리 → 파스텔 속
	ci.draw_circle(Vector2(50, 50), 49, Color.WHITE)
	if tier >= 2:
		ci.draw_circle(Vector2(50, 50), 46, INK)
		ci.draw_circle(Vector2(50, 50), 43.5, TIER_RIM[tier])
		ci.draw_circle(Vector2(50, 50), 37.5, INK)
		ci.draw_circle(Vector2(50, 50), 35.5, col.lerp(Color.WHITE, 0.72))
	else:
		ci.draw_circle(Vector2(50, 50), 45, INK)
		ci.draw_circle(Vector2(50, 50), 41, col.lerp(Color.WHITE, 0.72))
	var g := 1.0 if tier < 2 else 0.86 # 테두리가 두꺼워지면 그림을 조금 줄인다
	ci.draw_set_transform(r.position + Vector2(50, 50) * k * (1.0 - g), 0.0, Vector2(k * g, k * g))
	match d.base:
		"dagger": _dagger(ci, col)
		"staff": _staff(ci, col)
		"vest": _vest(ci, col)
		"cloak": _cloak(ci, col)
		"belt": _belt(ci, col)
		"feather": _feather(ci, col)
		"tear": _tear(ci, col)
		"coin": _coin(ci, col)
	ci.draw_set_transform(r.position, 0.0, Vector2(k, k))
	if tier == 3:
		_sparkle(ci, Vector2(84, 16), 9)
		_sparkle(ci, Vector2(15, 80), 6)
	if tier >= 2: # 아래쪽 단계 점
		for i in tier:
			var p := Vector2(50 + (i - (tier - 1) / 2.0) * 13, 92)
			ci.draw_circle(p, 6.5, INK)
			ci.draw_circle(p, 4.2, TIER_RIM[tier] if tier == 3 else Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO)

# ───────── 그리기 도우미 ─────────
static func _shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color, w := 4.0) -> void:
	ci.draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, INK, w, true)

static func _rot(pts: Array, deg: float, c := Vector2(50, 50)) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c).rotated(deg_to_rad(deg)))
	return out

static func _disc(ci: CanvasItem, c: Vector2, rad: float, fill: Color, w := 4.0) -> void:
	ci.draw_circle(c, rad + w * 0.5, INK)
	ci.draw_circle(c, rad - w * 0.5, fill)

static func _stroke(ci: CanvasItem, a: Vector2, b: Vector2, fill: Color, w: float) -> void:
	ci.draw_line(a, b, INK, w + 7.0, true)
	ci.draw_circle(a, (w + 7.0) / 2, INK)
	ci.draw_circle(b, (w + 7.0) / 2, INK)
	ci.draw_line(a, b, fill, w, true)
	ci.draw_circle(a, w / 2, fill)
	ci.draw_circle(b, w / 2, fill)

static func _star(c: Vector2, ro: float, ri: float, n := 5, rot := -90.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var a := deg_to_rad(rot + i * 180.0 / n)
		pts.append(c + Vector2(cos(a), sin(a)) * (ro if i % 2 == 0 else ri))
	return pts

static func _sparkle(ci: CanvasItem, c: Vector2, s: float) -> void:
	_shape(ci, _star(c, s, s * 0.32, 4), Color.WHITE, 2.5)

static func _heart(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var t := i / 28.0 * TAU
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
		pts.append(c + Vector2(x, -y) * s / 16.0)
	return pts

# ───────── 아이템별 그림 ─────────
static func _dagger(ci: CanvasItem, col: Color) -> void:
	var blade := _rot([Vector2(50, 14), Vector2(59, 27), Vector2(59, 58), Vector2(41, 58), Vector2(41, 27)], 40)
	_shape(ci, blade, Color("#eef3fb"))
	ci.draw_polyline(_rot([Vector2(50, 22), Vector2(50, 54)], 40), Color("#b8c4d8"), 3.0, true)
	_shape(ci, _rot([Vector2(31, 57), Vector2(69, 57), Vector2(69, 66), Vector2(31, 66)], 40), col)
	_shape(ci, _rot([Vector2(45, 66), Vector2(55, 66), Vector2(55, 80), Vector2(45, 80)], 40), Color("#8a5a3c"))
	var pm := _rot([Vector2(50, 85)], 40)[0]
	_disc(ci, pm, 6.0, col)

static func _staff(ci: CanvasItem, col: Color) -> void:
	_stroke(ci, Vector2(32, 82), Vector2(58, 40), Color("#a8704a"), 6.0)
	_shape(ci, _star(Vector2(62, 32), 19, 8.5, 5, -80), col)
	ci.draw_circle(Vector2(58, 28), 3.2, Color(1, 1, 1, 0.85))
	_sparkle(ci, Vector2(28, 30), 7)
	_sparkle(ci, Vector2(82, 58), 5)

static func _vest(ci: CanvasItem, col: Color) -> void:
	var body := PackedVector2Array([Vector2(36, 20), Vector2(44, 20), Vector2(50, 38), Vector2(56, 20), Vector2(64, 20),
		Vector2(77, 32), Vector2(70, 44), Vector2(70, 80), Vector2(30, 80), Vector2(30, 44), Vector2(23, 32)])
	_shape(ci, body, col)
	ci.draw_line(Vector2(50, 38), Vector2(50, 80), INK, 3.0, true)
	for y in [50.0, 63.0]:
		ci.draw_circle(Vector2(56, y), 3.0, INK)
	ci.draw_polyline(PackedVector2Array([Vector2(35, 62), Vector2(44, 62), Vector2(44, 70), Vector2(35, 70)]), INK, 2.5, true)

static func _cloak(ci: CanvasItem, col: Color) -> void:
	var cape := PackedVector2Array([Vector2(40, 22), Vector2(60, 22), Vector2(75, 74), Vector2(67, 81), Vector2(58, 75),
		Vector2(50, 82), Vector2(42, 75), Vector2(33, 81), Vector2(25, 74)])
	_shape(ci, cape, col)
	ci.draw_polyline(PackedVector2Array([Vector2(45, 30), Vector2(41, 72)]), col.darkened(0.3), 3.0, true)
	ci.draw_polyline(PackedVector2Array([Vector2(55, 30), Vector2(59, 72)]), col.darkened(0.3), 3.0, true)
	_disc(ci, Vector2(50, 25), 6.0, Color("#ffd166"), 3.5)

static func _belt(ci: CanvasItem, col: Color) -> void:
	_shape(ci, PackedVector2Array([Vector2(13, 41), Vector2(87, 41), Vector2(87, 61), Vector2(13, 61)]), Color("#c98a5a"))
	for x in [20.0, 27.0, 74.0, 81.0]:
		ci.draw_circle(Vector2(x, 51), 2.2, INK)
	_shape(ci, _heart(Vector2(50, 52), 21), Color("#ff5f6d"))
	ci.draw_circle(Vector2(43, 46), 3.0, Color(1, 1, 1, 0.8))

static func _feather(ci: CanvasItem, col: Color) -> void:
	var a := Vector2(30, 84)
	var c1 := Vector2(28, 50)
	var b := Vector2(72, 16)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var spine := PackedVector2Array()
	var n := 16
	for i in n + 1:
		var t := i / float(n)
		var p := a.lerp(c1, t).lerp(c1.lerp(b, t), t)
		var dir := (c1 - a).lerp(b - c1, t).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var w := sin(PI * clampf((t - 0.18) / 0.82, 0.0, 1.0)) * 15.0 * (1.0 - t * 0.25)
		left.append(p + nrm * w)
		right.append(p - nrm * w)
		spine.append(p)
	# 폭이 0인 점(깃 시작·끝)은 한 번만 넣어야 삼각분할이 된다
	var vane := PackedVector2Array()
	var rr := PackedVector2Array()
	for i in spine.size():
		if left[i].distance_to(right[i]) > 0.5:
			vane.append(left[i])
			rr.append(right[i])
		elif vane.is_empty():
			continue
	rr.reverse()
	vane.append(spine[spine.size() - 1])
	vane.append_array(rr)
	vane.append(spine[3])
	_shape(ci, vane, col)
	ci.draw_polyline(spine, INK, 3.0, true)
	for i in [7, 11]: # 깃 갈라짐
		ci.draw_line(spine[i], left[i] + (left[i] - spine[i]) * 0.1, INK, 2.5, true)
	ci.draw_line(spine[9], right[9], INK, 2.5, true)

static func _tear(ci: CanvasItem, col: Color) -> void:
	var c := Vector2(50, 60)
	var rad := 22.0
	var pts := PackedVector2Array([Vector2(50, 14)])
	for i in 21:
		var ang := deg_to_rad(-35.0 + i * (250.0 / 20.0))
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	_shape(ci, pts, col)
	ci.draw_circle(Vector2(42, 56), 5.0, Color(1, 1, 1, 0.85))
	ci.draw_circle(Vector2(39, 66), 2.5, Color(1, 1, 1, 0.7))

static func _coin(ci: CanvasItem, col: Color) -> void:
	var c := Vector2(50, 50)
	_disc(ci, c, 30, col)
	for i in 6: # 칩 가장자리 무늬
		var a := deg_to_rad(i * 60.0)
		var d := Vector2(cos(a), sin(a))
		var t := Vector2(-d.y, d.x)
		var p := c + d * 25.0
		ci.draw_colored_polygon(PackedVector2Array([p - t * 4.5 - d * 4, p + t * 4.5 - d * 4, p + t * 4.5 + d * 4.5, p - t * 4.5 + d * 4.5]), Color.WHITE)
	_disc(ci, c, 17, Color("#fff4d6"), 3.0)
	_shape(ci, _star(c, 12, 4, 4, -90), Color("#ff5fa2"), 3.0)
