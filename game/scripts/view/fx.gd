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
func slash(at: Vector3, dir: Vector3, color: String, radius := 0.8, wide := 1.6) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	var base := atan2(dir.x, dir.z)
	for j in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere
		mi.material_override = _mat(Color.html(color).lightened(0.45), true).duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := base - wide / 2.0 + wide * j / 8.0
		mi.position = Vector3(sin(a), 0.0, cos(a)) * radius
		mi.scale = Vector3(0.06, 0.06, 0.06)
		g.add_child(mi)
	_items.append({"kind": "slash", "t": 0.0, "life": 0.32, "from": at, "to": at, "node": g, "size": radius})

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
					var show_k := clampf((k * 1.6 - j / 12.0) * 3.0, 0.0, 1.0)
					var fade := 1.0 - clampf((k - 0.45) / 0.55, 0.0, 1.0)
					(c as Node3D).scale = Vector3(0.11, 0.05, 0.11) * show_k * (0.6 + 0.4 * sin(j / 8.0 * PI))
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
			"poof":
				var j := 0
				for c in n.get_children():
					var a := j / 6.0 * TAU
					(c as Node3D).position = Vector3(cos(a) * k * 0.6, k * 0.5 + sin(a * 2.0) * 0.1, sin(a) * k * 0.6)
					(c as Node3D).scale = Vector3.ONE * (0.2 * (1.0 - k) + 0.05)
					j += 1
		i -= 1
