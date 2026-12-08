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

func clear() -> void:
	for it in _items:
		(it.node as Node).queue_free()
	_items.clear()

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
			"poof":
				var j := 0
				for c in n.get_children():
					var a := j / 6.0 * TAU
					(c as Node3D).position = Vector3(cos(a) * k * 0.6, k * 0.5 + sin(a * 2.0) * 0.1, sin(a) * k * 0.6)
					(c as Node3D).scale = Vector3.ONE * (0.2 * (1.0 - k) + 0.05)
					j += 1
		i -= 1
