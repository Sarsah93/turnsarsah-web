# 전투 이펙트: 투사체(포물선) / 확산 링 / 사망 펑 — 짧게 살다 사라지는 메시
class_name Fx
extends Node3D

var _items: Array = []   # {kind, t, life, from, to, node, size}
static var _mats := {}

static func _mat(c: Color, alpha := false) -> StandardMaterial3D:
	var key := c.to_html() + ("a" if alpha else "")
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = false
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m

static var _sphere: SphereMesh
static var _ring: TorusMesh

func _ready() -> void:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 1.0
		_sphere.height = 2.0
		_sphere.radial_segments = 10
		_sphere.rings = 6
		_ring = TorusMesh.new()
		_ring.inner_radius = 0.86
		_ring.outer_radius = 1.0
		_ring.rings = 32
		_ring.ring_segments = 3

func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func projectile(from: Vector3, to: Vector3, color: String, life := 0.28, size := 0.1) -> void:
	var n := _mesh(_sphere, _mat(Color.html(color).lightened(0.2)))
	n.scale = Vector3.ONE * size
	n.position = from
	_items.append({"kind": "proj", "t": 0.0, "life": life, "from": from, "to": to, "node": n, "size": size})

func ring(at: Vector3, radius: float, color: String) -> void:
	var m := _mat(Color.html(color), true).duplicate() as StandardMaterial3D
	var n := _mesh(_ring, m)
	n.position = at
	_items.append({"kind": "ring", "t": 0.0, "life": 0.5, "from": at, "to": at, "node": n, "size": radius})

func poof(at: Vector3, color: String) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	for j in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = _mat(Color.html(color))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
	_items.append({"kind": "poof", "t": 0.0, "life": 0.6, "from": at, "to": at, "node": g, "size": 1.0})

## 휘두르기 호: 시전자 앞쪽으로 작은 조각들이 차례로 나타났다 사라짐 (때리기·베기)
func slash(at: Vector3, dir: Vector3, color: String, radius := 0.8, wide := 1.6, thick := 1.0) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	var base := atan2(dir.x, dir.z)
	var nd := 9 if wide < 3.0 else 18 # 한 바퀴 베기는 조각을 더 촘촘히
	for j in nd:
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = _mat(Color.html(color).lightened(0.45), true).duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := base - wide / 2.0 + wide * j / float(nd - 1)
		mi.position = Vector3(sin(a), 0.0, cos(a)) * radius
		mi.set_meta("th", thick)
		mi.scale = Vector3(0.06, 0.06, 0.06)
		g.add_child(mi)
	_items.append({"kind": "slash", "t": 0.0, "life": 0.32 + (0.08 if thick > 1.0 else 0.0), "from": at, "to": at, "node": g, "size": radius})

## 반투명 반구 (방패)
func dome(at: Vector3, radius: float, color: String) -> void:
	var m := _mat(Color(Color.html(color).lightened(0.5), 0.35), true).duplicate() as StandardMaterial3D
	var n := _mesh(_sphere, m)
	n.position = at
	_items.append({"kind": "dome", "t": 0.0, "life": 0.7, "from": at, "to": at, "node": n, "size": radius})

## 위로 떠오르는 반짝이 (회복·격려·골드·마법 적중)
func sparkles(at: Vector3, color: String, n := 8, spread := 0.5, life := 0.8, up := 1.1) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	for j in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = _mat(Color.html(color).lightened(0.3))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := j / float(n) * TAU + randf() * 0.5
		mi.set_meta("o", Vector3(cos(a) * spread * randf_range(0.4, 1.0), randf() * 0.2, sin(a) * spread * randf_range(0.4, 1.0)))
		mi.set_meta("v", randf_range(0.7, 1.3) * up)
		g.add_child(mi)
	_items.append({"kind": "sparkles", "t": 0.0, "life": life, "from": at, "to": at, "node": g, "size": 1.0})

## 머리 위를 도는 별 (기절)
func stars(at: Vector3, life := 1.0) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	for j in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = _mat(Color("#ffe14d"))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * 0.07
		g.add_child(mi)
	_items.append({"kind": "stars", "t": 0.0, "life": life, "from": at, "to": at, "node": g, "size": 0.35})

## 착지 충격: 바닥 링 + 흙먼지 (도약)
func shock(at: Vector3, radius: float) -> void:
	ring(at, radius, "#fff3c4")
	poof(at, "#c9a27a")

## 보글보글 거품 (지속 피해·중독)
func bubbles(at: Vector3, color: String) -> void:
	sparkles(at, color, 7, 0.45, 0.9, 0.6)

# ───────── 스킬 개성용 재료 (SkillFx 가 조합해 씀) ─────────
static var _box: BoxMesh
static var _quad: QuadMesh
static var _cyl: CylinderMesh

static func _ensure_more() -> void:
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3.ONE * 2.0
		_quad = QuadMesh.new()
		_quad.size = Vector2(2.0, 2.0)
		_cyl = CylinderMesh.new()
		_cyl.top_radius = 1.0
		_cyl.bottom_radius = 1.0
		_cyl.height = 1.0
		_cyl.radial_segments = 8
		_cyl.rings = 1

## 떠오르는 이모지 (💤 ❓ 🍄 💋 …): 톡 튀어나와 떠오르며 사라짐
func emoji(at: Vector3, text: String, size := 0.5, life := 1.0, rise := 0.6, drift := Vector3.ZERO) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Style.font()
	l.font_size = 64
	l.outline_size = 10
	l.outline_modulate = Color(1, 1, 1, 0.9)
	l.pixel_size = size / 64.0
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 3
	l.position = at
	add_child(l)
	_items.append({"kind": "emoji", "t": 0.0, "life": life, "from": at, "to": at + Vector3(0, rise, 0) + drift, "node": l, "size": size})

## 파편 튀기기: 사방으로 튀어 중력으로 떨어짐. shape = ball / cube / flake(납작 회전) / coin
func burst(at: Vector3, colors: Array, n := 10, speed := 2.0, up := 2.0, grav := 6.0, size := 0.07, life := 0.9, shape := "ball", dir := Vector3.ZERO, spread := 1.0) -> void:
	_ensure_more()
	if not Settings.fx_full():
		n = maxi(3, n / 2)
	var g := Node3D.new()
	g.position = at
	add_child(g)
	for j in n:
		var col := Color.html(str(colors[j % colors.size()]))
		var mi: Node3D
		if shape in PROPS:
			mi = prop(shape, col)
		else:
			var mm := MeshInstance3D.new()
			mm.mesh = _sphere if shape == "ball" else (_box if shape in ["cube", "card"] else (_cyl if shape == "coin" else _quad))
			mm.material_override = _mat(col, shape == "flake").duplicate() if shape == "flake" else _mat(col)
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi = mm
		var a := randf() * TAU
		var hv := Vector3(cos(a), 0, sin(a)) * randf_range(0.35, 1.0) * spread
		if dir != Vector3.ZERO:
			hv = (dir.normalized() + hv * 0.45)
		mi.set_meta("v", hv * speed + Vector3(0, up * randf_range(0.6, 1.2), 0))
		mi.set_meta("spin", Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)) * (0.25 if shape in PROPS else 1.0))
		var sz := size * randf_range(0.7, 1.3)
		mi.set_meta("sz", Vector3(sz * 0.75, sz, sz * 0.06) if shape == "card" else (Vector3.ONE * sz if shape in PROPS else Vector3(sz, sz * (0.25 if shape == "coin" else 1.0), sz)))
		mi.scale = mi.get_meta("sz")
		g.add_child(mi)
	_items.append({"kind": "burst", "t": 0.0, "life": life, "from": at, "to": at, "node": g, "size": grav})

## 광선: 시전자 → 대상 굵은 빛줄기가 번쩍
func beam(from: Vector3, to: Vector3, color: String, width := 0.08, life := 0.45) -> void:
	_ensure_more()
	var m := _mat(Color(Color.html(color).lightened(0.3), 0.9), true).duplicate() as StandardMaterial3D
	var n := _mesh(_cyl, m)
	var d := to - from
	n.position = (from + to) / 2.0
	if d.length() > 0.01:
		n.look_at_from_position(n.position, to, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
		n.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	n.set_meta("len", d.length())
	_items.append({"kind": "beam", "t": 0.0, "life": life, "from": from, "to": to, "node": n, "size": width})

## 나선: 빛 알갱이가 몸을 감으며 올라감 (붕대·명상)
func spiral(at: Vector3, color: String, radius := 0.5, height := 1.2, life := 0.9, n := 14, size := 0.06) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	if not Settings.fx_full():
		n = maxi(5, n / 2)
	for j in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = _mat(Color.html(color))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * size
		mi.set_meta("j", float(j) / n)
		g.add_child(mi)
	g.set_meta("r", radius)
	g.set_meta("h", height)
	_items.append({"kind": "spiral", "t": 0.0, "life": life, "from": at, "to": at, "node": g, "size": size})

## 기둥: 바닥에서 솟았다 가라앉는 덩어리들 (모래성·수정)
func pillars(at: Vector3, color: String, n := 6, radius := 0.7, height := 0.6, life := 1.0, shape := "cube") -> void:
	_ensure_more()
	var g := Node3D.new()
	g.position = at
	add_child(g)
	for j in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _box if shape == "cube" else _cyl
		var col := Color.html(color).lerp(Color.WHITE, randf() * 0.25)
		mi.material_override = _mat(col)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := j / float(n) * TAU
		mi.position = Vector3(cos(a), 0, sin(a)) * radius
		mi.rotation = Vector3(randf_range(-0.2, 0.2), a, randf_range(-0.2, 0.2))
		mi.set_meta("h", height * randf_range(0.7, 1.2))
		mi.set_meta("w", 0.09 + randf() * 0.05)
		mi.scale = Vector3.ONE * 0.001 # 첫 프레임(크기 갱신 전)에 1m 상자가 번쩍 보이지 않게
		g.add_child(mi)
	_items.append({"kind": "pillars", "t": 0.0, "life": life, "from": at, "to": at, "node": g, "size": 1.0})

## 브레스: 원뿔로 퍼져 나가는 알갱이
func cone(from: Vector3, to: Vector3, colors: Array, n := 18, spread := 0.5, life := 0.6, size := 0.08) -> void:
	var g := Node3D.new()
	g.position = from
	add_child(g)
	if not Settings.fx_full():
		n = maxi(6, n / 2)
	var d := to - from
	var side := d.cross(Vector3.UP).normalized()
	for j in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = _mat(Color.html(str(colors[j % colors.size()])))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * 0.001
		mi.set_meta("to", d * randf_range(0.8, 1.15) + side * randf_range(-spread, spread) + Vector3(0, randf_range(-0.15, 0.3), 0))
		mi.set_meta("delay", randf() * 0.4)
		mi.set_meta("sz", size * randf_range(0.7, 1.4))
		g.add_child(mi)
	_items.append({"kind": "cone", "t": 0.0, "life": life, "from": from, "to": to, "node": g, "size": size})

## 거미줄: 대상 발밑에 방사형 줄 + 동심원
func web(at: Vector3, radius := 0.7, life := 1.2) -> void:
	_ensure_more()
	var g := Node3D.new()
	g.position = at
	add_child(g)
	var m := _mat(Color(1, 1, 1, 0.85), true)
	for j in 8:
		var mi := MeshInstance3D.new()
		mi.mesh = _box
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.y = j * PI / 8.0
		g.add_child(mi)
	for j in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _ring
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ring", 0.45 + j * 0.4)
		g.add_child(mi)
	_items.append({"kind": "web", "t": 0.0, "life": life, "from": at, "to": at, "node": g, "size": radius})

## 앙! 위아래 턱이 닫힘
func jaws(at: Vector3, dir: Vector3, color := "#ffffff", size := 0.5, life := 0.45) -> void:
	_ensure_more()
	var g := Node3D.new()
	g.position = at
	add_child(g)
	g.rotation.y = atan2(dir.x, dir.z)
	for j in 2:
		var half := Node3D.new()
		g.add_child(half)
		for t_i in 4: # 이빨
			var mi := MeshInstance3D.new()
			mi.mesh = _box
			mi.material_override = _mat(Color.html(color))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3((t_i - 1.5) * size * 0.3, (-1 if j == 0 else 1) * -size * 0.12, 0)
			mi.rotation.z = PI / 4.0
			mi.scale = Vector3.ONE * size * 0.09
			half.add_child(mi)
		half.set_meta("side", 1.0 if j == 0 else -1.0)
	_items.append({"kind": "jaws", "t": 0.0, "life": life, "from": at, "to": at, "node": g, "size": size})

## 던진 창: 포물선으로 날아가 바닥에 꽂혔다가 사라짐 (창 자루 + 촉)
func spear(from: Vector3, to: Vector3, life := 1.0, shaft := "#a8783a", tip := "#e8eef8", length := 0.75) -> void:
	_ensure_more()
	var g := Node3D.new()
	g.position = from
	add_child(g)
	var sh := MeshInstance3D.new()
	sh.mesh = _cyl
	sh.material_override = _mat(Color.html(shaft))
	sh.scale = Vector3(0.025, length, 0.025)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(sh)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 4
	var tp := MeshInstance3D.new()
	tp.mesh = cm
	tp.material_override = _mat(Color.html(tip))
	tp.position = Vector3(0, length * 0.5 + 0.07, 0)
	tp.scale = Vector3(0.06, 0.15, 0.06)
	tp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(tp)
	_items.append({"kind": "spear", "t": 0.0, "life": life, "from": from, "to": to, "node": g, "size": length})

static func _basis_y(y: Vector3) -> Basis:
	y = y.normalized()
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y))

## 콧방울: 반투명 방울이 부풀었다 톡 터짐 (낮잠)
func bubble(at: Vector3, color := "#bfe8ff", size := 0.22, life := 1.1) -> void:
	var m := _mat(Color(Color.html(color), 0.5), true).duplicate() as StandardMaterial3D
	var n := _mesh(_sphere, m)
	n.position = at
	n.scale = Vector3.ONE * 0.01
	_items.append({"kind": "bubble", "t": 0.0, "life": life, "from": at, "to": at, "node": n, "size": size, "col": color})

## 쪽! 입술: 통통한 위아래 입술이 톡 나타나 살짝 떠오르며 사라짐
func lips(at: Vector3, color := "#ff4f7a", size := 0.3, life := 0.9) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	var mt := _mat(Color.html(color))
	for sx in [-1.0, 1.0]: # 윗입술 두 봉우리
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = mt
		mi.position = Vector3(sx * 0.22, 0.09, 0)
		mi.scale = Vector3(0.3, 0.13, 0.12)
		mi.rotation.z = -sx * 0.25
		g.add_child(mi)
	var lo := MeshInstance3D.new() # 아랫입술
	lo.mesh = _sphere
	lo.material_override = mt
	lo.position = Vector3(0, -0.1, 0)
	lo.scale = Vector3(0.42, 0.15, 0.13)
	g.add_child(lo)
	var hi := MeshInstance3D.new() # 반짝 하이라이트
	hi.mesh = _sphere
	hi.material_override = _mat(Color("#ffd1dc"))
	hi.position = Vector3(0.12, -0.08, 0.1)
	hi.scale = Vector3(0.08, 0.035, 0.03)
	g.add_child(hi)
	_items.append({"kind": "lips", "t": 0.0, "life": life, "from": at, "to": at + Vector3(0, 0.45, 0), "node": g, "size": size})

## ── 3D 소품 (말랑한 장난감 느낌, 빛을 받는 재질) ─────────────────────────
const PROPS := ["gift", "heart", "candy", "pumpkin", "star", "snowflake", "lollipop", "macaron", "gem", "petal", "berry", "bat", "marsh", "snowball"]
static var _pmats := {}
static var _cone: CylinderMesh
static var _gem: SphereMesh

static func _pmat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if _pmats.has(key):
		return _pmats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.45
	m.rim_enabled = true
	m.rim = 0.35
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.18
	_pmats[key] = m
	return m

static func _part(g: Node3D, mesh: Mesh, c: Color, pos: Vector3, sc: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _pmat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = sc
	mi.rotation = rot
	g.add_child(mi)
	return mi

## 소품 하나 (반지름 약 1 기준, 바깥에서 scale 로 크기 조절)
static func prop(kind: String, col: Color) -> Node3D:
	_ensure_more()
	if _cone == null:
		_cone = CylinderMesh.new()
		_cone.top_radius = 0.0
		_cone.bottom_radius = 1.0
		_cone.height = 1.0
		_cone.radial_segments = 8
		_gem = SphereMesh.new()
		_gem.radius = 1.0
		_gem.height = 2.0
		_gem.radial_segments = 6
		_gem.rings = 2
	var g := Node3D.new()
	var lt := col.lightened(0.45)
	var W := Color.WHITE
	match kind:
		"gift":
			_part(g, _box, col, Vector3.ZERO, Vector3.ONE * 0.62)
			_part(g, _box, Color("#ffe066"), Vector3.ZERO, Vector3(0.64, 0.63, 0.12))
			_part(g, _box, Color("#ffe066"), Vector3.ZERO, Vector3(0.12, 0.63, 0.64))
			_part(g, _sphere, Color("#ffe066"), Vector3(-0.2, 0.72, 0), Vector3(0.22, 0.14, 0.12), Vector3(0, 0, 0.5))
			_part(g, _sphere, Color("#ffe066"), Vector3(0.2, 0.72, 0), Vector3(0.22, 0.14, 0.12), Vector3(0, 0, -0.5))
		"heart":
			_part(g, _sphere, col, Vector3(-0.3, 0.18, 0), Vector3(0.52, 0.52, 0.42))
			_part(g, _sphere, col, Vector3(0.3, 0.18, 0), Vector3(0.52, 0.52, 0.42))
			_part(g, _box, col, Vector3(0, -0.2, 0), Vector3(0.5, 0.5, 0.4), Vector3(0, 0, PI / 4))
			_part(g, _sphere, lt, Vector3(-0.38, 0.35, 0.3), Vector3(0.14, 0.1, 0.06))
		"candy":
			_part(g, _sphere, col, Vector3.ZERO, Vector3(0.6, 0.5, 0.5))
			_part(g, _cone, lt, Vector3(-0.75, 0, 0), Vector3(0.38, 0.4, 0.38), Vector3(0, 0, -PI / 2))
			_part(g, _cone, lt, Vector3(0.75, 0, 0), Vector3(0.38, 0.4, 0.38), Vector3(0, 0, PI / 2))
		"pumpkin":
			for j in 4:
				_part(g, _sphere, col, Vector3(0, 0, 0), Vector3(0.95 - j * 0.12, 0.72, 0.55 + j * 0.13), Vector3(0, j * PI / 4, 0))
			_part(g, _cyl, Color("#4a8a3a"), Vector3(0, 0.78, 0), Vector3(0.1, 0.3, 0.1), Vector3(0, 0, 0.25))
		"star":
			_part(g, _sphere, col, Vector3.ZERO, Vector3(0.38, 0.38, 0.22))
			for j in 5:
				var a := j * TAU / 5.0
				_part(g, _cone, col, Vector3(sin(a), cos(a), 0) * 0.5, Vector3(0.24, 0.6, 0.14), Vector3(0, 0, -a))
		"snowflake":
			_part(g, _sphere, W, Vector3.ZERO, Vector3.ONE * 0.16)
			for j in 3:
				_part(g, _box, col, Vector3.ZERO, Vector3(0.05, 0.95, 0.04), Vector3(0, 0, j * PI / 3.0))
		"lollipop":
			_part(g, _cyl, col, Vector3(0, 0.35, 0), Vector3(0.62, 0.16, 0.62), Vector3(PI / 2, 0, 0))
			_part(g, _cyl, W, Vector3(0, 0.35, 0.02), Vector3(0.36, 0.17, 0.36), Vector3(PI / 2, 0, 0))
			_part(g, _cyl, col.lightened(0.2), Vector3(0, 0.35, 0.04), Vector3(0.16, 0.18, 0.16), Vector3(PI / 2, 0, 0))
			_part(g, _cyl, W, Vector3(0, -0.45, 0), Vector3(0.06, 1.0, 0.06))
		"macaron":
			_part(g, _cyl, col, Vector3(0, 0.22, 0), Vector3(0.8, 0.3, 0.8))
			_part(g, _cyl, col, Vector3(0, -0.22, 0), Vector3(0.8, 0.3, 0.8))
			_part(g, _cyl, Color("#fff8f0"), Vector3.ZERO, Vector3(0.72, 0.18, 0.72))
		"gem":
			_part(g, _gem, col, Vector3.ZERO, Vector3(0.6, 0.95, 0.6))
			_part(g, _gem, lt, Vector3(0.12, 0.2, 0.25), Vector3(0.15, 0.25, 0.1))
		"petal":
			_part(g, _sphere, col, Vector3.ZERO, Vector3(0.45, 0.09, 0.8))
		"berry":
			_part(g, _sphere, col, Vector3(0, -0.05, 0), Vector3(0.62, 0.75, 0.62))
			_part(g, _cone, Color("#5ab05a"), Vector3(0, 0.66, 0), Vector3(0.4, 0.2, 0.4), Vector3(PI, 0, 0))
			for j in 6:
				var a := j * TAU / 6.0
				_part(g, _sphere, Color("#ffe066"), Vector3(cos(a) * 0.6, -0.1 + (j % 2) * 0.25, sin(a) * 0.6), Vector3.ONE * 0.06)
		"bat":
			_part(g, _sphere, col, Vector3.ZERO, Vector3(0.32, 0.3, 0.3))
			_part(g, _box, col, Vector3(-0.5, 0.05, 0), Vector3(0.42, 0.05, 0.26), Vector3(0, 0, 0.35))
			_part(g, _box, col, Vector3(0.5, 0.05, 0), Vector3(0.42, 0.05, 0.26), Vector3(0, 0, -0.35))
			_part(g, _sphere, Color("#ff5f6d"), Vector3(-0.1, 0.06, 0.27), Vector3.ONE * 0.05)
			_part(g, _sphere, Color("#ff5f6d"), Vector3(0.1, 0.06, 0.27), Vector3.ONE * 0.05)
		"marsh":
			_part(g, _cyl, col, Vector3.ZERO, Vector3(0.6, 0.75, 0.6))
		_: # snowball
			_part(g, _sphere, col, Vector3.ZERO, Vector3.ONE * 0.8)
			_part(g, _sphere, col, Vector3(0.35, 0.3, 0.3), Vector3.ONE * 0.4)
	return g

## 소품 던지기: 빙글 돌며 포물선으로 날아가 대상에서 톡 터짐 (손에 든 무기면 hide 로 숨김)
func toss(from: Vector3, to: Vector3, kind: String, color: String, size := 0.2, life := 0.5) -> void:
	var col := Color.html(color)
	var g := prop(kind, col)
	g.scale = Vector3.ONE * size
	g.position = from
	add_child(g)
	_items.append({"kind": "toss", "t": 0.0, "life": life + 0.05, "from": from, "to": to, "node": g, "size": size, "col": color})

## 하늘에서 소품 쿵: 떨어져 찌그러졌다가 펑 터지며 색종이
func drop(at: Vector3, kind: String, color: String, size := 0.35, height := 2.6, life := 0.8) -> void:
	var g := prop(kind, Color.html(color))
	g.scale = Vector3.ONE * size
	g.position = at + Vector3(0, height, 0)
	add_child(g)
	_items.append({"kind": "drop", "t": 0.0, "life": life, "from": at + Vector3(0, height, 0), "to": at + Vector3(0, size * 0.6, 0), "node": g, "size": size, "col": color})

func clear() -> void:
	for it in _items:
		(it.node as Node).queue_free()
	_items.clear()

static func t_now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _process(dt: float) -> void:
	var i := _items.size() - 1
	while i >= 0:
		var e: Dictionary = _items[i]
		e.t += dt
		if e.t >= e.life:
			(e.node as Node).queue_free()
			_items.remove_at(i)
			i -= 1
			continue
		var k: float = e.t / e.life
		var n: Node3D = e.node
		match e.kind:
			"proj":
				var p: Vector3 = (e.from as Vector3).lerp(e.to, k)
				p.y += sin(k * PI) * 0.35
				n.position = p
				n.scale = Vector3.ONE * float(e.size) * (1.0 + sin(k * PI) * 0.4)
			"ring":
				var r: float = float(e.size) * (0.3 + k * 0.9)
				n.scale = Vector3(r, 0.05, r)
				var m := (n as MeshInstance3D).material_override as StandardMaterial3D
				m.albedo_color.a = 0.9 * (1.0 - k)
			"slash":
				var j := 0
				for c in n.get_children():
					var nd := n.get_child_count()
					var show_k := clampf((k * 1.6 - j / (nd * 1.33)) * 3.0, 0.0, 1.0)
					var fade := 1.0 - clampf((k - 0.45) / 0.55, 0.0, 1.0)
					var th: float = c.get_meta("th", 1.0)
					(c as Node3D).scale = Vector3(0.11, 0.05, 0.11) * th * show_k * (0.6 + 0.4 * sin(j / float(nd - 1) * PI))
					((c as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.95 * fade
					j += 1
			"dome":
				var r: float = float(e.size) * (0.6 + 0.4 * minf(1.0, k * 4.0))
				n.scale = Vector3(r, r * 0.8, r)
				((n as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.35 * (1.0 - k)
			"sparkles":
				for c in n.get_children():
					var o: Vector3 = c.get_meta("o")
					(c as Node3D).position = o + Vector3(0, float(c.get_meta("v")) * k, 0)
					(c as Node3D).scale = Vector3.ONE * 0.06 * sin(PI * minf(1.0, k * 1.2))
			"stars":
				var j := 0
				for c in n.get_children():
					var a := t_now() * 6.0 + j * TAU / 3.0
					(c as Node3D).position = Vector3(cos(a), 0.05 * sin(a * 2.0), sin(a)) * float(e.size)
					j += 1
			"emoji":
				var l := n as Label3D
				var pop := minf(1.0, k * 6.0)
				var sc := (0.4 + 0.75 * pop - 0.15 * maxf(0.0, pop - 0.85)) * (1.0 - maxf(0.0, k - 0.75) * 2.0)
				l.position = (e.from as Vector3).lerp(e.to, 1.0 - pow(1.0 - k, 2.0))
				l.scale = Vector3.ONE * maxf(0.01, sc)
				l.modulate.a = 1.0 - maxf(0.0, k - 0.7) / 0.3
				l.outline_modulate.a = l.modulate.a * 0.9
			"burst":
				var grav: float = e.size
				var tt: float = e.t
				for c in n.get_children():
					var v: Vector3 = c.get_meta("v")
					var p := v * tt + Vector3(0, -0.5 * grav * tt * tt, 0)
					p.y = maxf(p.y, -(e.from as Vector3).y + 0.02)
					(c as Node3D).position = p
					(c as Node3D).rotation += (c.get_meta("spin") as Vector3) * dt
					(c as Node3D).scale = (c.get_meta("sz") as Vector3) * (1.0 - maxf(0.0, k - 0.7) / 0.3)
			"beam":
				var w: float = float(e.size) * sin(minf(1.0, k * 3.0) * PI / 2.0) * (1.0 - k)
				n.scale = Vector3(w, float(n.get_meta("len")), w)
				((n as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.9 * (1.0 - k)
			"spiral":
				var r: float = n.get_meta("r")
				var h: float = n.get_meta("h")
				for c in n.get_children():
					var jj: float = c.get_meta("j")
					var u := clampf(k * 1.4 - jj * 0.4, 0.0, 1.0)
					var a := jj * TAU * 2.0 + k * 9.0
					(c as Node3D).position = Vector3(cos(a) * r * (1.0 - u * 0.4), u * h, sin(a) * r * (1.0 - u * 0.4))
					(c as Node3D).scale = Vector3.ONE * float(e.size) * sin(u * PI)
			"pillars":
				var up := sin(minf(1.0, k * 4.0) * PI / 2.0) * (1.0 - maxf(0.0, k - 0.7) / 0.3)
				for c in n.get_children():
					var h: float = c.get_meta("h")
					var w: float = c.get_meta("w")
					(c as Node3D).scale = Vector3(w, h * 0.5 * up, w)
					(c as Node3D).position.y = h * 0.5 * up
			"cone":
				for c in n.get_children():
					var u := clampf((e.t - float(c.get_meta("delay"))) / (float(e.life) * 0.6), 0.0, 1.0)
					(c as Node3D).position = (c.get_meta("to") as Vector3) * u
					(c as Node3D).scale = Vector3.ONE * float(c.get_meta("sz")) * sin(u * PI) * (1.0 + u)
			"web":
				var r: float = float(e.size) * minf(1.0, k * 5.0)
				var fade := 1.0 - maxf(0.0, k - 0.7) / 0.3
				for c in n.get_children():
					if c.has_meta("ring"):
						var rr: float = r * float(c.get_meta("ring"))
						(c as Node3D).scale = Vector3(rr, 0.02, rr) * fade
					else:
						(c as Node3D).scale = Vector3(r, 0.006, 0.012) * fade
			"jaws":
				var close := sin(minf(1.0, k * 2.5) * PI / 2.0)
				var fade := 1.0 - maxf(0.0, k - 0.6) / 0.4
				for half in n.get_children():
					(half as Node3D).position.y = float(half.get_meta("side")) * float(e.size) * 0.45 * (1.0 - close)
					(half as Node3D).scale = Vector3.ONE * maxf(0.01, fade)
			"spear":
				var fk := minf(1.0, k / 0.55) # 날아가는 구간
				var d: Vector3 = (e.to as Vector3) - (e.from as Vector3)
				var arc := 0.25 + d.length() * 0.18
				var p: Vector3 = (e.from as Vector3).lerp(e.to, fk) + Vector3(0, sin(fk * PI) * arc, 0)
				var vel := d + Vector3(0, cos(fk * PI) * PI * arc, 0)
				if fk >= 1.0:
					vel = d + Vector3(0, -PI * arc * 0.7, 0) # 꽂힌 각도 유지
				n.position = p
				n.basis = _basis_y(vel)
				var fade := 1.0 - maxf(0.0, k - 0.8) / 0.2
				n.scale = Vector3.ONE * maxf(0.01, fade)
			"bubble":
				var grow := minf(1.0, k / 0.8)
				var wob := 1.0 + sin(e.t * 14.0) * 0.06
				var r: float = float(e.size) * grow
				n.scale = Vector3(r * wob, r / wob, r * wob)
				if k >= 0.8 and not e.has("popped"):
					e["popped"] = true
					burst(n.position, [e.col, "#ffffff"], 8, 1.4, 1.0, 4.0, 0.035, 0.5)
				if k >= 0.8:
					n.scale = Vector3.ONE * 0.001
			"lips":
				var pop := minf(1.0, k * 5.0)
				var sc := (0.3 + 0.85 * pop - 0.15 * maxf(0.0, pop - 0.8)) * (1.0 - maxf(0.0, k - 0.7) / 0.3)
				n.scale = Vector3.ONE * float(e.size) * maxf(0.01, sc) * 2.2
				n.position = (e.from as Vector3).lerp(e.to, 1.0 - pow(1.0 - k, 2.0))
				n.rotation.z = sin(e.t * 9.0) * 0.12
			"toss":
				var fk := minf(1.0, k / 0.9)
				var d: Vector3 = (e.to as Vector3) - (e.from as Vector3)
				n.position = (e.from as Vector3).lerp(e.to, fk) + Vector3(0, sin(fk * PI) * (0.3 + d.length() * 0.15), 0)
				n.rotation = Vector3(e.t * 4.0, e.t * 7.0, e.t * 11.0)
				if fk >= 1.0 and not e.has("popped"):
					e["popped"] = true
					n.scale = Vector3.ONE * 0.001
					burst(e.to, [e.col, "#ffffff"], 10, 1.8, 1.6, 6.0, 0.045, 0.55, "cube")
			"drop":
				var sz: float = e.size
				if k < 0.5:
					var u := k / 0.5
					n.position = (e.from as Vector3).lerp(e.to, u * u)
					n.rotation.y = u * 2.5
					n.scale = Vector3.ONE * sz
				elif k < 0.7:
					var u := (k - 0.5) / 0.2
					var sq := sin(u * PI) * 0.35
					n.position = e.to
					n.scale = Vector3(sz * (1.0 + sq), sz * (1.0 - sq), sz * (1.0 + sq))
				else:
					if not e.has("popped"):
						e["popped"] = true
						burst(e.to, [e.col, "#ffe066", "#ffffff", "#3fa65a"], 16, 2.0, 2.6, 6.0, 0.05, 0.8, "cube")
					n.scale = Vector3.ONE * sz * maxf(0.01, 1.0 - (k - 0.7) / 0.08)
			"poof":
				var j := 0
				for c in n.get_children():
					var a := j / 6.0 * TAU
					(c as Node3D).position = Vector3(cos(a) * k * 0.6, k * 0.5 + sin(a * 2.0) * 0.1, sin(a) * k * 0.6)
					(c as Node3D).scale = Vector3.ONE * (0.2 * (1.0 - k) + 0.05)
					j += 1
		i -= 1
