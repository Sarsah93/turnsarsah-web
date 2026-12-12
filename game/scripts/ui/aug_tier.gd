## 은총 등급(실버·골드·프리즘)의 겉모습. 고르기 카드 바탕과 등급 칩을 그린다.
## 시안 세 가지(LOOKS)를 바꿔 볼 수 있게 남겨 둔다: 정해지면 LOOK만 바꾸면 된다.
##   metal  : 흰 카드 + 등급 금속 테두리(실버 은빛, 골드 금빛, 프리즘 무지개가 천천히 돈다)
##   gem    : 카드 전체를 등급 빛깔로 물들이고 테두리는 얇게
##   ribbon : 흰 카드 + 위쪽에 등급 색 띠(등급 칩이 띠 위에 얹힌다)
class_name AugTier
extends Control

const LOOKS := ["metal", "gem", "ribbon"]
static var LOOK := "metal"

const NAME_COL := [Color.WHITE, Color("#7d8ca3"), Color("#d4961a"), Color("#a46bff")] # 칩·글자용 진한 색
const RIM := [ # 테두리 위→아래 (프리즘은 무지개라 따로)
	[], [Color("#dde5f0"), Color("#8796ae")], [Color("#ffe58a"), Color("#d99a1c")], [],
]
const FILL := [Color.WHITE, Color("#f3f6fb"), Color("#fff8e2"), Color("#fbf6ff")]
const GEM := [ # gem 바탕 위→아래
	[], [Color("#f1f5fb"), Color("#d8e0ec")], [Color("#fff5cf"), Color("#ffd977")], [],
]
const PRISM := [Color("#ff8fb8"), Color("#ffc46b"), Color("#fff08a"), Color("#8fe3a0"), Color("#7fd3ff"), Color("#b69bff")]

var tier := 1
var hot := false
var radius := 24.0
var _t := 0.0

static func make(t: int) -> AugTier:
	var c := AugTier.new()
	c.tier = clampi(t, 1, 3)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.show_behind_parent = true
	return c

## 등급 칩 (카드 위쪽, 도감 등)
static func chip(t: int, size := 15) -> PanelContainer:
	return Style.chip(TranslationServer.translate("LBL_TIER_%d" % t), NAME_COL[clampi(t, 1, 3)], size)

## 프리즘 무지개: u(0..1)를 따라 색이 돈다
static func prism_at(u: float) -> Color:
	u = fposmod(u, 1.0) * PRISM.size()
	var i := int(u)
	return PRISM[i].lerp(PRISM[(i + 1) % PRISM.size()], u - i)

func _ready() -> void:
	set_process(tier == 3) # 프리즘만 무지개가 돈다

func _process(dt: float) -> void:
	_t += dt * 0.12
	queue_redraw()

func set_hot(v: bool) -> void:
	hot = v
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# 그림자
	_rrect_fill(Rect2(r.position + Vector2(0, 6), r.size), radius, Color(0.16, 0.1, 0.24, 0.18))
	match LOOK:
		"gem": _draw_gem(r)
		"ribbon": _draw_ribbon(r)
		_: _draw_metal(r)

func _draw_metal(r: Rect2) -> void:
	_rim(r, radius)
	var inner := r.grow(-7)
	var f: Color = FILL[tier]
	_rrect_fill(inner, radius - 5, f.lerp(Color("#fffbe8"), 0.7) if hot else f)
	if tier == 3:
		_sparkles(inner)

func _draw_gem(r: Rect2) -> void:
	_rim(r, radius)
	var inner := r.grow(-4)
	var pts := _rrect_pts(inner, radius - 3)
	var cols := PackedColorArray()
	for p in pts:
		var v := (p.y - inner.position.y) / inner.size.y
		var u := (p.x - inner.position.x) / inner.size.x
		var c: Color
		if tier == 3:
			c = prism_at(u * 0.5 + v * 0.35 + _t).lerp(Color.WHITE, 0.62)
		else:
			c = GEM[tier][0].lerp(GEM[tier][1], v)
		cols.append(c.lightened(0.35) if hot else c)
	draw_polygon(pts, cols)
	if tier == 3:
		_sparkles(inner)

func _draw_ribbon(r: Rect2) -> void:
	_rrect_fill(r, radius, NAME_COL[tier].darkened(0.2))
	var inner := r.grow(-5)
	_rrect_fill(inner, radius - 4, Color("#fffbe8") if hot else Color.WHITE)
	# 위쪽 띠: 카드의 둥근 위 모서리를 따라가다 아래는 곧게 자른다
	var cut := inner.position.y + 58.0
	var head := PackedVector2Array() # 오른쪽 위 둥근 모서리 (목록 앞쪽)
	var tail := PackedVector2Array() # 왼쪽 위 둥근 모서리 (목록 뒤쪽)
	var gap := false
	for p in _rrect_pts(inner, radius - 4):
		if p.y > cut:
			gap = true
		elif gap:
			tail.append(p)
		else:
			head.append(p)
	var band := tail + head
	band.append(Vector2(inner.end.x, cut))
	band.append(Vector2(inner.position.x, cut))
	var cols := PackedColorArray()
	for p in band:
		var u := (p.x - inner.position.x) / inner.size.x
		cols.append(prism_at(u * 0.8 + _t) if tier == 3 else RIM[tier][0].lerp(RIM[tier][1], 0.55 + 0.25 * u))
	draw_polygon(band, cols)
	if tier == 3:
		_sparkles(inner)

# ───────────────────────── 그리기 도구 ─────────────────────────
func _rim(r: Rect2, rad: float) -> void:
	var pts := _rrect_pts(r, rad)
	var cols := PackedColorArray()
	var c := r.get_center()
	for p in pts:
		if tier == 3:
			cols.append(prism_at((p - c).angle() / TAU + _t))
		else:
			cols.append(RIM[tier][0].lerp(RIM[tier][1], (p.y - r.position.y) / r.size.y))
	draw_polygon(pts, cols)

func _rrect_pts(r: Rect2, rad: float, seg := 6) -> PackedVector2Array:
	rad = minf(rad, minf(r.size.x, r.size.y) / 2)
	var pts := PackedVector2Array()
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad), Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	for i in 4:
		for k in seg + 1:
			var a := -PI / 2 + i * PI / 2 + k * (PI / 2) / seg
			pts.append(cs[i] + Vector2(cos(a), sin(a)) * rad)
	return pts

func _rrect_fill(r: Rect2, rad: float, col: Color) -> void:
	draw_colored_polygon(_rrect_pts(r, rad), col)

## 프리즘: 네 귀퉁이에 반짝이 (천천히 깜빡)
func _sparkles(r: Rect2) -> void:
	var spots := [Vector2(22, 22), Vector2(r.size.x - 22, 30), Vector2(26, r.size.y - 26), Vector2(r.size.x - 24, r.size.y - 22)]
	for i in spots.size():
		var a := 0.45 + 0.45 * sin(_t * 40.0 + i * 1.7)
		var p: Vector2 = r.position + spots[i]
		var s := 7.0 + 2.0 * a
		var col := prism_at(i * 0.25 + _t)
		col.a = 0.55 + 0.4 * a
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.28, -s * 0.28), p + Vector2(s, 0), p + Vector2(s * 0.28, s * 0.28), p + Vector2(0, s), p + Vector2(-s * 0.28, s * 0.28), p + Vector2(-s, 0), p + Vector2(-s * 0.28, -s * 0.28)]), col)
