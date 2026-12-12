## 은총 등급(실버·골드·프리즘)의 겉모습: 흰 바탕 + 등급 금속 테두리
## (실버 은빛, 골드 금빛, 프리즘은 무지개가 천천히 돈다). 고르기 카드·은총 줄 작은 틀·등급 칩.
class_name AugTier
extends Control

const NAME_COL := [Color.WHITE, Color("#7d8ca3"), Color("#d4961a"), Color("#a46bff")] # 칩·글자용 진한 색
const RIM := [ # 테두리 위→아래 (프리즘은 무지개라 따로)
	[], [Color("#dde5f0"), Color("#8796ae")], [Color("#ffe58a"), Color("#d99a1c")], [],
]
const FILL := [Color.WHITE, Color("#f3f6fb"), Color("#fff8e2"), Color("#fbf6ff")]
const PRISM := [Color("#ff8fb8"), Color("#ffc46b"), Color("#fff08a"), Color("#8fe3a0"), Color("#7fd3ff"), Color("#b69bff")]

var tier := 1
var hot := false
var radius := 24.0
var rim := 7.0       # 테두리 두께
var sparkle := true  # 프리즘 귀퉁이 반짝이 (작은 틀에서는 끈다)
var _t := 0.0

## 카드 바탕 (부모를 꽉 채움). 작은 틀은 radius·rim 을 줄여 쓴다
static func make(t: int, p_radius := 24.0, p_rim := 7.0) -> AugTier:
	var c := AugTier.new()
	c.tier = clampi(t, 1, 3)
	c.radius = p_radius
	c.rim = p_rim
	c.sparkle = p_radius >= 16.0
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
	_rrect_fill(Rect2(r.position + Vector2(0, rim * 0.85), r.size), radius, Color(0.16, 0.1, 0.24, 0.18)) # 그림자
	_rim(r, radius)
	var inner := r.grow(-rim)
	var f: Color = FILL[tier]
	_rrect_fill(inner, maxf(2.0, radius - rim * 0.7), f.lerp(Color("#fffbe8"), 0.7) if hot else f)
	if tier == 3 and sparkle:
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
