# 귀여운 로우폴리 '슈틀링' 캐릭터를 코드로 조립한다.
# - 2~2.5등신 치비, 둥근 형태, 툰 셰이딩 + 외곽선
# - 애니메이션 피벗(몸·머리·팔·날개)마다 파츠를 한 메시로 합쳐 모바일 드로우콜을 줄인다.
#   (정점 색 = 파츠 색, 정점 알파 = 외곽선 여부, UV2.x = 발광)
# - 모델은 +Z 방향을 바라본다.
class_name Chibi
extends RefCounted

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

# ───────────────────────── 기본 도형 (캐시) ─────────────────────────
static var _geo := {}

static func _arrays_of(m: PrimitiveMesh) -> Array:
	var a := m.get_mesh_arrays()
	return [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX]]

static func geo(kind: String) -> Array:
	if _geo.has(kind):
		return _geo[kind]
	var g: Array
	var parts := kind.split(":")
	var seg := int(parts[1]) if parts.size() > 1 else 12
	match parts[0]:
		"sphere":
			var m := SphereMesh.new()
			m.radius = 1.0
			m.height = 2.0
			m.radial_segments = seg
			m.rings = maxi(6, roundi(seg * 0.6))
			g = _arrays_of(m)
		"cone":
			var m := CylinderMesh.new()
			m.top_radius = 0.0
			m.bottom_radius = 1.0
			m.height = 1.0
			m.radial_segments = seg
			m.rings = 0
			g = _arrays_of(m)
		"cyl":
			var m := CylinderMesh.new()
			m.top_radius = 1.0
			m.bottom_radius = 1.0
			m.height = 1.0
			m.radial_segments = seg
			m.rings = 0
			g = _arrays_of(m)
		"capsule":
			var m := CapsuleMesh.new()
			m.radius = 1.0
			m.height = 3.0
			m.radial_segments = 10
			m.rings = 4
			g = _arrays_of(m)
		"box":
			var m := BoxMesh.new()
			m.size = Vector3.ONE
			g = _arrays_of(m)
		"torus", "smile":
			# Three.js 의 TorusGeometry 처럼 XY 평면에 눕힌 고리 (smile = 위쪽 반원)
			var tube := 0.12 if parts[0] == "torus" else 0.28
			var m := TorusMesh.new()
			m.inner_radius = 1.0 - tube
			m.outer_radius = 1.0 + tube
			m.rings = 18
			m.ring_segments = 6
			var a := _arrays_of(m)
			var rot := Basis(Vector3.RIGHT, PI / 2.0)
			var v: PackedVector3Array = a[0]
			var n: PackedVector3Array = a[1]
			for i in v.size():
				v[i] = rot * v[i]
				n[i] = rot * n[i]
			var idx: PackedInt32Array = a[2]
			if parts[0] == "smile":
				var keep := PackedInt32Array()
				for t in range(0, idx.size(), 3):
					if v[idx[t]].y >= -0.02 and v[idx[t + 1]].y >= -0.02 and v[idx[t + 2]].y >= -0.02:
						keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
				idx = keep
			g = [v, n, idx]
		"octa":
			var P := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
			var faces := [[2, 4, 0], [2, 0, 5], [2, 5, 1], [2, 1, 4], [3, 0, 4], [3, 5, 0], [3, 1, 5], [3, 4, 1]]
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var idx := PackedInt32Array()
			for f in faces:
				var a: Vector3 = P[f[0]]
				var b: Vector3 = P[f[1]]
				var c: Vector3 = P[f[2]]
				var nn := (a + b + c).normalized()
				if (b - a).cross(c - a).dot(nn) > 0.0: # Godot 앞면 = 시계 방향
					var t := b
					b = c
					c = t
				var base := v.size()
				v.append_array([a, b, c])
				n.append_array([nn, nn, nn])
				idx.append_array([base, base + 1, base + 2])
			g = [v, n, idx]
	_geo[kind] = g
	return g

# ───────────────────────── 조립 도구 ─────────────────────────
## 가상 파츠 핸들: 실제 노드(group) + 그 안에서의 변환
class P:
	var g: Node3D
	var xf: Transform3D
	func _init(gg: Node3D, x: Transform3D = Transform3D.IDENTITY) -> void:
		g = gg
		xf = x

var _surfaces := {}   # Node3D → {v, n, c, u2, i}
var root: Node3D

static func _euler(r: Vector3) -> Basis:
	# Three.js 기본 XYZ 오일러와 동일한 행렬: Rx * Ry * Rz
	return Basis(Vector3.RIGHT, r.x) * Basis(Vector3.UP, r.y) * Basis(Vector3.BACK, r.z)

static func _local(o: Dictionary) -> Transform3D:
	var b := _euler(o.get("rot", Vector3.ZERO))
	var s = o.get("scale", Vector3.ONE)
	if s is float or s is int:
		s = Vector3.ONE * float(s)
	b = b.scaled_local(s)
	return Transform3D(b, o.get("pos", Vector3.ZERO))

func _surf(g: Node3D) -> Dictionary:
	if not _surfaces.has(g):
		_surfaces[g] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u2": PackedVector2Array(), "i": PackedInt32Array()}
	return _surfaces[g]

## 파츠 추가. o: {pos, rot, scale, outline(bool), emissive(bool)}
func part(parent: P, kind: String, color: String, o: Dictionary = {}) -> P:
	var xf := parent.xf * _local(o)
	var gdata := geo(kind)
	var s := _surf(parent.g)
	var base: int = s.v.size()
	var nb := xf.basis.inverse().transposed()
	var col := Color.html(color)
	col.a = 1.0 if o.get("outline", true) else 0.0
	var emit := 1.0 if o.get("emissive", false) else 0.0
	var vs: PackedVector3Array = gdata[0]
	var ns: PackedVector3Array = gdata[1]
	for k in vs.size():
		s.v.append(xf * vs[k])
		s.n.append((nb * ns[k]).normalized())
		s.c.append(col)
		s.u2.append(Vector2(emit, 0))
	for k in gdata[2]:
		s.i.append(base + k)
	return P.new(parent.g, xf)

## 애니메이션 피벗(실제 노드) 생성
func group(parent: P, name: String, pos := Vector3.ZERO, rot := Vector3.ZERO, scale := 1.0) -> P:
	var n := Node3D.new()
	n.name = name
	n.transform = parent.xf * Transform3D(_euler(rot).scaled_local(Vector3.ONE * scale), pos)
	parent.g.add_child(n)
	return P.new(n)

func _commit(mat: ShaderMaterial) -> void:
	for g in _surfaces:
		var s: Dictionary = _surfaces[g]
		if s.v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_COLOR] = s.c
		arr[Mesh.ARRAY_TEX_UV2] = s.u2
		arr[Mesh.ARRAY_INDEX] = s.i
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = am
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		g.add_child(mi)

static func make_material(outline_width := 0.018) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	var o := ShaderMaterial.new()
	o.shader = OUTLINE
	o.set_shader_parameter("width", outline_width)
	m.next_pass = o
	return m

# ───────────────────────── 얼굴·장식 ─────────────────────────
## 얼굴. 기본 키: eyes(big/dot/angry/sleepy/glow).
## 개성 시안용 선택 키(없으면 기존과 동일): eyes 에 happy/wink/sparkle/half/teary,
## mouth(grin/open/fang/cat/flat/o/tongue), brows(bold/worried/up/elder), marks([freckles, bandaid, scar, patch, sweat, blush])
func face(head: P, spec: Dictionary, r: float, y := 0.0, z := 0.0) -> void:
	var style: String = spec.get("eyes", "big")
	var eye_y := y - r * 0.02
	var ex := r * 0.36
	var ez := z + r * 0.86
	var eye_color := "#7ff6ff" if style == "glow" else "#1d1630"
	var marks: Array = spec.get("marks", [])
	for sx in [-1.0, 1.0]:
		if style == "sleepy":
			part(head, "box", "#1d1630", {"pos": Vector3(sx * ex, eye_y, ez), "scale": Vector3(r * 0.22, r * 0.05, r * 0.05), "outline": false})
			continue
		if style == "happy" or (style == "wink" and sx > 0):
			# ^ ^ 웃는 눈(아래가 뚫린 반원)
			part(head, "smile", "#1d1630", {"pos": Vector3(sx * ex, eye_y - r * 0.04, ez), "scale": Vector3(r * 0.14, r * 0.12, r * 0.07), "outline": false})
			continue
		if "patch" in marks and sx > 0:
			continue
		var size := 0.11 if style == "dot" else (0.15 if style == "angry" else (0.22 if style in ["sparkle", "teary"] else 0.19))
		var squash := 0.55 if style == "half" else 1.25
		var eye := part(head, "sphere:10", eye_color, {"pos": Vector3(sx * ex, eye_y - (r * 0.03 if style == "half" else 0.0), ez), "scale": Vector3(r * size, r * size * squash, r * size * 0.6), "outline": false, "emissive": style == "glow"})
		if style != "glow":
			part(eye, "sphere:6", "#ffffff", {"pos": Vector3(0.35, 0.4, 0.75), "scale": 0.38, "outline": false, "emissive": true})
		if style in ["sparkle", "teary"]: # 반짝이는 눈: 아래쪽 작은 빛 하나 더
			part(eye, "sphere:6", "#ffffff", {"pos": Vector3(-0.35, -0.4, 0.8), "scale": 0.2, "outline": false, "emissive": true})
		if style == "half": # 반쯤 감은 눈꺼풀 선
			part(head, "box", "#1d1630", {"pos": Vector3(sx * ex, eye_y + r * 0.05, ez + r * 0.01), "scale": Vector3(r * 0.25, r * 0.035, r * 0.04), "outline": false})
		if style == "teary" and sx < 0:
			part(head, "sphere:8", "#8fe0ff", {"pos": Vector3(sx * (ex + r * 0.17), eye_y - r * 0.2, ez - r * 0.06), "scale": Vector3(r * 0.06, r * 0.085, r * 0.04), "outline": false, "emissive": true})
		if style == "angry":
			part(head, "box", "#1d1630", {"pos": Vector3(sx * ex, eye_y + r * 0.25, ez - r * 0.02), "rot": Vector3(0, 0, sx * -0.45), "scale": Vector3(r * 0.3, r * 0.06, r * 0.06), "outline": false})
	# 눈썹
	for sx in [-1.0, 1.0]:
		var by := eye_y + r * 0.27
		match spec.get("brows", ""):
			"bold":
				part(head, "box", "#1d1630", {"pos": Vector3(sx * ex, by, ez - r * 0.03), "rot": Vector3(0, 0, sx * -0.25), "scale": Vector3(r * 0.32, r * 0.11, r * 0.06), "outline": false})
			"worried":
				part(head, "box", "#1d1630", {"pos": Vector3(sx * ex, by, ez - r * 0.03), "rot": Vector3(0, 0, sx * 0.42), "scale": Vector3(r * 0.26, r * 0.06, r * 0.05), "outline": false})
			"up":
				part(head, "smile", "#1d1630", {"pos": Vector3(sx * ex, by + r * 0.04, ez - r * 0.04), "scale": Vector3(r * 0.1, r * 0.06, r * 0.05), "outline": false})
			"elder":
				part(head, "sphere:8", "#f7f3ff", {"pos": Vector3(sx * (ex + r * 0.04), by, ez - r * 0.02), "rot": Vector3(0, 0, sx * 0.3), "scale": Vector3(r * 0.2, r * 0.08, r * 0.06), "outline": false})
	# 볼
	var big_blush := "blush" in marks
	for sx in [-1.0, 1.0]:
		part(head, "sphere:8", "#ff9bb5", {"pos": Vector3(sx * r * 0.58, eye_y - r * 0.24, z + r * 0.72), "scale": Vector3(r * (0.18 if big_blush else 0.13), r * (0.1 if big_blush else 0.07), r * 0.04), "outline": false})
	# 입
	var my := eye_y - r * 0.26
	var mz := z + r * 0.94
	match spec.get("mouth", "smile"):
		"grin":
			part(head, "box", "#5a2a3a", {"pos": Vector3(0, my - r * 0.02, mz - r * 0.01), "scale": Vector3(r * 0.32, r * 0.15, r * 0.04), "outline": false})
			part(head, "box", "#ffffff", {"pos": Vector3(0, my + r * 0.01, mz), "scale": Vector3(r * 0.28, r * 0.06, r * 0.04), "outline": false})
		"open":
			part(head, "sphere:10", "#5a2a3a", {"pos": Vector3(0, my - r * 0.03, mz - r * 0.02), "scale": Vector3(r * 0.13, r * 0.12, r * 0.04), "outline": false})
			part(head, "sphere:8", "#ff7a95", {"pos": Vector3(0, my - r * 0.09, mz), "scale": Vector3(r * 0.085, r * 0.045, r * 0.03), "outline": false})
		"fang":
			part(head, "smile", "#5a2a3a", {"pos": Vector3(0, my, mz), "rot": Vector3(0, 0, PI), "scale": Vector3(r * 0.09, r * 0.06, r * 0.05), "outline": false})
			part(head, "cone:4", "#ffffff", {"pos": Vector3(r * 0.06, my - r * 0.06, mz + r * 0.005), "rot": Vector3(0, 0, PI), "scale": Vector3(r * 0.05, r * 0.09, r * 0.02), "outline": false})
		"cat":
			for sx in [-1.0, 1.0]:
				part(head, "smile", "#5a2a3a", {"pos": Vector3(sx * r * 0.07, my, mz), "rot": Vector3(0, 0, PI), "scale": Vector3(r * 0.07, r * 0.06, r * 0.04), "outline": false})
		"flat":
			part(head, "box", "#5a2a3a", {"pos": Vector3(0, my - r * 0.02, mz), "scale": Vector3(r * 0.16, r * 0.035, r * 0.03), "outline": false})
		"o":
			part(head, "sphere:8", "#5a2a3a", {"pos": Vector3(0, my - r * 0.03, mz), "scale": Vector3(r * 0.06, r * 0.075, r * 0.03), "outline": false})
		"tongue":
			part(head, "smile", "#5a2a3a", {"pos": Vector3(0, my, mz), "rot": Vector3(0, 0, PI), "scale": Vector3(r * 0.08, r * 0.055, r * 0.05), "outline": false})
			part(head, "sphere:8", "#ff7a95", {"pos": Vector3(r * 0.03, my - r * 0.075, mz - r * 0.01), "scale": Vector3(r * 0.06, r * 0.07, r * 0.03), "outline": false})
		_:
			part(head, "smile", "#5a2a3a", {"pos": Vector3(0, my, mz), "rot": Vector3(0, 0, PI), "scale": Vector3(r * 0.07, r * 0.05, r * 0.05), "outline": false})
	# 개성 표식
	for m in marks:
		match m:
			"freckles":
				for sx in [-1.0, 1.0]:
					for k in 3:
						part(head, "sphere:6", "#b9743f", {"pos": Vector3(sx * r * (0.5 + k * 0.08), eye_y - r * (0.16 + (k % 2) * 0.06), z + r * 0.86), "scale": r * 0.026, "outline": false})
			"bandaid":
				var bp := Vector3(-r * 0.55, eye_y - r * 0.12, z + r * 0.86)
				part(head, "box", "#f6d2a8", {"pos": bp, "rot": Vector3(0, -0.55, 0.5), "scale": Vector3(r * 0.3, r * 0.1, r * 0.04), "outline": false})
				part(head, "box", "#ffffff", {"pos": bp + Vector3(r * 0.01, 0, r * 0.012), "rot": Vector3(0, -0.55, 0.5), "scale": Vector3(r * 0.1, r * 0.075, r * 0.04), "outline": false})
			"scar":
				part(head, "box", "#c25a6a", {"pos": Vector3(-ex, eye_y + r * 0.03, ez + r * 0.02), "rot": Vector3(0, 0, -0.9), "scale": Vector3(r * 0.4, r * 0.035, r * 0.03), "outline": false})
				for k in [-1.0, 1.0]:
					part(head, "box", "#c25a6a", {"pos": Vector3(-ex + k * r * 0.07, eye_y + r * 0.03 - k * r * 0.09, ez + r * 0.025), "rot": Vector3(0, 0, 0.6), "scale": Vector3(r * 0.09, r * 0.03, r * 0.03), "outline": false})
			"patch":
				part(head, "sphere:10", "#2a2140", {"pos": Vector3(ex, eye_y, ez - r * 0.01), "scale": Vector3(r * 0.2, r * 0.2, r * 0.06), "outline": false})
				part(head, "box", "#2a2140", {"pos": Vector3(0, eye_y + r * 0.3, z + r * 0.75), "rot": Vector3(-0.3, 0, -0.55), "scale": Vector3(r * 1.0, r * 0.04, r * 0.04), "outline": false})
			"sweat":
				var sp := Vector3(r * 0.7, eye_y + r * 0.35, z + r * 0.6)
				part(head, "sphere:8", "#8fe0ff", {"pos": sp, "scale": Vector3(r * 0.08, r * 0.1, r * 0.06), "outline": false, "emissive": true})
				part(head, "cone:6", "#8fe0ff", {"pos": sp + Vector3(0, r * 0.11, 0), "scale": Vector3(r * 0.065, r * 0.1, r * 0.05), "outline": false, "emissive": true})

func ears(head: P, spec: Dictionary, r: float) -> void:
	if not spec.has("ears"):
		return
	for sx in [-1.0, 1.0]:
		match spec.ears:
			"pointy":
				part(head, "cone:6", spec.skin, {"pos": Vector3(sx * r * 1.12, r * 0.18, -r * 0.05), "rot": Vector3(0, sx * 0.25, sx * -1.15), "scale": Vector3(r * 0.3, r * 0.95, r * 0.14)})
			"long":
				part(head, "cone:6", spec.skin, {"pos": Vector3(sx * r * 1.15, -r * 0.02, 0), "rot": Vector3(0, 0, sx * -1.85), "scale": Vector3(r * 0.26, r * 1.0, r * 0.12)})
			"round":
				part(head, "sphere:10", spec.skin, {"pos": Vector3(sx * r * 0.72, r * 0.62, -r * 0.1), "scale": Vector3(r * 0.24, r * 0.24, r * 0.12)})
			"fin":
				part(head, "cone:4", spec.accent, {"pos": Vector3(sx * r * 0.8, r * 0.35, -r * 0.2), "rot": Vector3(0.3, 0, sx * -0.9), "scale": Vector3(r * 0.22, r * 0.5, r * 0.05)})

func headwear(head: P, spec: Dictionary, r: float) -> void:
	if spec.get("tusks", false):
		for sx in [-1.0, 1.0]:
			part(head, "cone:6", "#fffbe8", {"pos": Vector3(sx * r * 0.26, -r * 0.42, r * 0.78), "rot": Vector3(0.2, 0, sx * 0.15), "scale": Vector3(r * 0.07, r * 0.2, r * 0.07)})
	if spec.has("horns"):
		var big: bool = spec.horns == "big"
		var crown: bool = spec.horns == "crown"
		var n := 3 if crown else 2
		for i in n:
			var sx := float(i - 1) if n == 3 else (-1.0 if i == 0 else 1.0)
			part(head, "cone:6", "#ffd35c" if crown else "#fff1d6", {
				"pos": Vector3(sx * r * (0.35 if n == 3 else 0.5), r * 0.85, -r * 0.05), "rot": Vector3(-0.2, 0, sx * -0.35),
				"scale": Vector3(r * (0.16 if big else 0.11), r * (0.55 if big else 0.36), r * (0.16 if big else 0.11))})
	if spec.get("hood", "") != "":
		part(head, "sphere:14", spec.hood, {"pos": Vector3(0, r * 0.08, -r * 0.12), "scale": Vector3(r * 1.08, r * 1.08, r * 1.0)})
	match spec.get("hat", ""):
		"crown":
			var cc: String = spec.get("crown_color", "#ffd35c")
			var c := part(head, "cyl:10", cc, {"pos": Vector3(0, r * 0.95, 0), "scale": Vector3(r * 0.42, r * 0.22, r * 0.42)})
			for i in 5:
				var a := i / 5.0 * TAU
				part(c, "cone:4", cc, {"pos": Vector3(cos(a) * 0.9, 0.85, sin(a) * 0.9), "scale": Vector3(0.22, 0.9, 0.22), "outline": false})
			part(c, "sphere:6", "#ff5f8a", {"pos": Vector3(0, 0.1, 1), "scale": 0.22, "outline": false})
		"helmet":
			var hc := Color.html(spec.get("helmet_color", "#b8c2d6"))
			part(head, "sphere:14", "#" + hc.to_html(false), {"pos": Vector3(0, r * 0.22, -r * 0.02), "scale": Vector3(r * 1.06, r * 0.82, r * 1.06)})
			part(head, "box", "#" + hc.darkened(0.15).to_html(false), {"pos": Vector3(0, r * 0.34, r * 0.95), "scale": Vector3(r * 0.12, r * 0.42, r * 0.1)})
		"pharaoh":
			part(head, "sphere:14", spec.get("pharaoh_color", "#4a7fd1"), {"pos": Vector3(0, r * 0.3, -r * 0.3), "scale": Vector3(r * 1.1, r * 0.9, r * 0.85)})
			for sx in [-1.0, 1.0]:
				part(head, "box", "#ffd35c", {"pos": Vector3(sx * r * 0.95, -r * 0.35, -r * 0.05), "scale": Vector3(r * 0.22, r * 0.75, r * 0.4)})
			part(head, "sphere:8", "#ffd35c", {"pos": Vector3(0, r * 0.85, r * 0.72), "scale": r * 0.13})
		"feather":
			part(head, "torus", "#e0a040", {"pos": Vector3(0, r * 0.45, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(r * 0.92, r * 0.92, r * 1.4)})
			part(head, "sphere:8", "#ff6b6b", {"pos": Vector3(r * 0.3, r * 1.15, -r * 0.2), "rot": Vector3(0, 0, -0.4), "scale": Vector3(r * 0.12, r * 0.42, r * 0.06)})
			part(head, "sphere:8", "#4fd1c5", {"pos": Vector3(-r * 0.05, r * 1.2, -r * 0.25), "rot": Vector3(0, 0, 0.1), "scale": Vector3(r * 0.1, r * 0.38, r * 0.06)})
	if spec.get("bandage", false):
		for i in 3:
			part(head, "torus", spec.get("bandage_color", "#fffaf0"), {"pos": Vector3(0, r * (0.35 - i * 0.32), 0), "rot": Vector3(PI / 2 + (i - 1) * 0.15, 0.1 * i, 0), "scale": Vector3(r, r, r * 0.9), "outline": false})

## 꾸미기(스킨) 장식: spec.acc = ["flowers", "lotus", ...]. 모든 몸체 공통, 머리 반지름 r 기준.
func extras(head: P, spec: Dictionary, r: float) -> void:
	for a in spec.get("acc", []):
		match a:
			"flowers": # 화관: 초록 고리 + 꽃 여섯 송이
				part(head, "torus", "#5fae4a", {"pos": Vector3(0, r * 0.62, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(r * 0.86, r * 0.86, r * 1.2), "outline": false})
				var cols := ["#ff8fb8", "#ffe066", "#ffffff", "#ff8fb8", "#c9a6ff", "#ffe066"]
				for i in 6:
					var ang := i / 6.0 * TAU + 0.3
					var fp := Vector3(cos(ang) * r * 0.86, r * 0.66, sin(ang) * r * 0.86)
					part(head, "sphere:8", cols[i], {"pos": fp, "scale": Vector3(r * 0.2, r * 0.13, r * 0.2)})
					part(head, "sphere:6", "#ffb627", {"pos": fp + Vector3(0, r * 0.1, 0), "scale": r * 0.07, "outline": false})
			"lotus": # 머리 위 연꽃
				var base := Vector3(0, r * 0.98, 0)
				for i in 6:
					var ang := i / 6.0 * TAU
					part(head, "sphere:8", "#ffb3d1", {"pos": base + Vector3(cos(ang) * r * 0.2, r * 0.1, sin(ang) * r * 0.2), "rot": Vector3(sin(ang) * 0.6, 0, -cos(ang) * 0.6), "scale": Vector3(r * 0.13, r * 0.26, r * 0.08)})
				part(head, "sphere:8", "#ffe066", {"pos": base + Vector3(0, r * 0.12, 0), "scale": r * 0.1, "outline": false, "emissive": true})
				part(head, "cyl:10", "#6fbf6a", {"pos": base - Vector3(0, r * 0.02, 0), "scale": Vector3(r * 0.34, r * 0.04, r * 0.34)})
			"jester": # 광대 모자: 두 갈래 + 방울
				var jc := ["#7f5aa8", "#ffb627"]
				for i in 2:
					var sx := -1.0 if i == 0 else 1.0
					part(head, "cone:8", jc[i], {"pos": Vector3(sx * r * 0.45, r * 1.05, -r * 0.05), "rot": Vector3(0, 0, sx * -0.9), "scale": Vector3(r * 0.32, r * 0.75, r * 0.32)})
					part(head, "sphere:8", "#ffe066", {"pos": Vector3(sx * r * 1.02, r * 1.32, -r * 0.05), "scale": r * 0.13, "emissive": true})
				part(head, "cyl:12", "#ff5fa2", {"pos": Vector3(0, r * 0.78, 0), "scale": Vector3(r * 0.62, r * 0.16, r * 0.62)})
			"leaf": # 딸기 꼭지
				for i in 5:
					var ang := i / 5.0 * TAU
					part(head, "sphere:6", "#4fae5a", {"pos": Vector3(cos(ang) * r * 0.22, r * 0.96, sin(ang) * r * 0.22), "rot": Vector3(sin(ang) * 1.1, 0, -cos(ang) * 1.1), "scale": Vector3(r * 0.09, r * 0.24, r * 0.05)})
				part(head, "cyl:6", "#3d8a46", {"pos": Vector3(0, r * 1.08, 0), "scale": Vector3(r * 0.04, r * 0.22, r * 0.04)})
			"seeds": # 딸기 씨
				for i in 9:
					var ang := i * 2.4
					var yy := -0.2 + (i % 3) * 0.28
					var rr := sqrt(maxf(0.0, 1.0 - yy * yy))
					part(head, "sphere:4", "#fff3a0", {"pos": Vector3(cos(ang) * rr * r * 0.98, yy * r, absf(sin(ang)) * rr * r * 0.98), "scale": r * 0.04, "outline": false})
			"beanie": # 털모자 + 방울
				var bc: String = spec.get("acc_color", "#ff6b8a")
				part(head, "sphere:14", bc, {"pos": Vector3(0, r * 0.38, -r * 0.02), "scale": Vector3(r * 1.04, r * 0.78, r * 1.04)})
				part(head, "torus", "#ffffff", {"pos": Vector3(0, r * 0.42, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(r * 1.0, r * 1.0, r * 1.6)})
				part(head, "sphere:10", "#ffffff", {"pos": Vector3(0, r * 1.18, -r * 0.05), "scale": r * 0.2})
			"headband": # 머리띠 + 매듭
				var hb: String = spec.get("acc_color", "#ff5f6d")
				part(head, "torus", hb, {"pos": Vector3(0, r * 0.45, 0), "rot": Vector3(PI / 2 - 0.12, 0, 0), "scale": Vector3(r * 0.98, r * 0.98, r * 1.5)})
				for sx in [-1.0, 1.0]:
					part(head, "sphere:6", hb, {"pos": Vector3(sx * r * 0.14, r * 0.42, -r * 1.02), "rot": Vector3(0, 0, sx * 0.9), "scale": Vector3(r * 0.08, r * 0.2, r * 0.05)})
			"sparkles": # 머리 주위를 도는 반짝이 별
				for i in 3:
					var ang := i / 3.0 * TAU + 0.5
					part(head, "octa", spec.get("acc_color", "#fff3a0"), {"pos": Vector3(cos(ang) * r * 1.35, r * (0.6 + 0.25 * i), sin(ang) * r * 0.6), "rot": Vector3(0.3, 0.6 * i, 0.2), "scale": Vector3(r * 0.09, r * 0.16, r * 0.09), "outline": false, "emissive": true})
			"gems": # 귀·이마의 작은 수정
				var gc: String = spec.get("acc_color", "#a0e0ff")
				for sx in [-1.0, 1.0]:
					part(head, "octa", gc, {"pos": Vector3(sx * r * 0.55, r * 0.8, -r * 0.1), "rot": Vector3(0, 0, sx * -0.4), "scale": Vector3(r * 0.1, r * 0.24, r * 0.1), "emissive": true})
				part(head, "octa", gc, {"pos": Vector3(0, r * 0.62, r * 0.82), "scale": Vector3(r * 0.08, r * 0.12, r * 0.06), "emissive": true})
			# ── 시즌 스킨 장식 (크리스마스·할로윈·발렌타인·화이트데이) ──
			"santa": # 산타 모자: 뒤로 꺾인 원뿔 + 흰 털 테 + 방울
				var rot := Vector3(-0.55, 0, 0.3)
				var cp := Vector3(0, r * 0.98, -r * 0.18)
				part(head, "cone:10", spec.get("santa_color", "#e0404a"), {"pos": cp, "rot": rot, "scale": Vector3(r * 0.8, r * 0.95, r * 0.8)})
				part(head, "torus", "#ffffff", {"pos": Vector3(0, r * 0.6, -r * 0.02), "rot": Vector3(PI / 2 - 0.15, 0, 0), "scale": Vector3(r * 0.9, r * 0.9, r * 2.2)})
				part(head, "sphere:10", "#ffffff", {"pos": cp + _euler(rot) * Vector3(0, r * 0.48, 0), "scale": r * 0.17})
			"elf_hat": # 요정 모자: 길쭉한 초록 원뿔 + 빨간 테 + 금방울
				var rot := Vector3(-0.3, 0, -0.45)
				var cp := Vector3(-r * 0.12, r * 1.08, -r * 0.1)
				part(head, "cone:10", spec.get("elf_color", "#3fa05a"), {"pos": cp, "rot": rot, "scale": Vector3(r * 0.72, r * 1.15, r * 0.72)})
				part(head, "torus", "#e0404a", {"pos": Vector3(0, r * 0.56, -r * 0.02), "rot": Vector3(PI / 2 - 0.12, 0, 0), "scale": Vector3(r * 0.86, r * 0.86, r * 1.6)})
				part(head, "sphere:8", "#ffd35c", {"pos": cp + _euler(rot) * Vector3(0, r * 0.6, 0), "scale": r * 0.13, "emissive": true})
			"holly": # 호랑가시 잎 + 빨간 열매
				var hp := Vector3(r * 0.5, r * 0.74, r * 0.3)
				for sx in [-1.0, 1.0]:
					part(head, "sphere:6", "#2f8a52", {"pos": hp + Vector3(sx * r * 0.14, 0, 0), "rot": Vector3(0, 0, sx * 1.1), "scale": Vector3(r * 0.08, r * 0.22, r * 0.05)})
				for i in 3:
					part(head, "sphere:6", "#e0304a", {"pos": hp + Vector3((i - 1) * r * 0.07, r * 0.06 + (i % 2) * r * 0.05, r * 0.05), "scale": r * 0.065})
			"scarf": # 목도리 + 늘어진 끝자락
				var sc: String = spec.get("scarf_color", "#e0404a")
				part(head, "torus", sc, {"pos": Vector3(0, -r * 0.8, 0.0), "rot": Vector3(PI / 2 + 0.12, 0, 0), "scale": Vector3(r * 0.74, r * 0.74, r * 2.6)})
				part(head, "box", sc, {"pos": Vector3(r * 0.32, -r * 1.12, r * 0.6), "rot": Vector3(0.25, 0, 0.18), "scale": Vector3(r * 0.24, r * 0.5, r * 0.08)})
				part(head, "box", "#ffffff", {"pos": Vector3(r * 0.37, -r * 1.3, r * 0.66), "rot": Vector3(0.25, 0, 0.18), "scale": Vector3(r * 0.25, r * 0.06, r * 0.09), "outline": false})
			"tophat": # 실크해트
				var tc: String = spec.get("tophat_color", "#2a2438")
				part(head, "cyl:14", tc, {"pos": Vector3(0, r * 0.8, 0), "rot": Vector3(-0.1, 0, 0.12), "scale": Vector3(r * 0.78, r * 0.06, r * 0.78)})
				part(head, "cyl:14", tc, {"pos": Vector3(r * 0.06, r * 1.14, -r * 0.03), "rot": Vector3(-0.1, 0, 0.12), "scale": Vector3(r * 0.5, r * 0.66, r * 0.5)})
				part(head, "cyl:14", spec.get("band_color", "#e0404a"), {"pos": Vector3(r * 0.02, r * 0.93, -r * 0.01), "rot": Vector3(-0.1, 0, 0.12), "scale": Vector3(r * 0.52, r * 0.13, r * 0.52), "outline": false})
			"carrot_nose": # 당근 코
				part(head, "cone:8", "#ff8a2a", {"pos": Vector3(0, -r * 0.14, r * 1.08), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(r * 0.11, r * 0.5, r * 0.11)})
			"rednose": # 루돌프 코
				part(head, "sphere:10", "#ff3a4a", {"pos": Vector3(0, -r * 0.16, r * 0.96), "scale": r * 0.15, "emissive": true})
			"antlers": # 사슴뿔
				var ac: String = spec.get("antler_color", "#9a6a42")
				for sx in [-1.0, 1.0]:
					var bp := Vector3(sx * r * 0.46, r * 1.0, -r * 0.08)
					part(head, "cone:6", ac, {"pos": bp, "rot": Vector3(0, 0, sx * -0.3), "scale": Vector3(r * 0.09, r * 0.75, r * 0.09)})
					part(head, "cone:6", ac, {"pos": bp + Vector3(sx * r * 0.2, r * 0.05, 0), "rot": Vector3(0, 0, sx * -1.15), "scale": Vector3(r * 0.07, r * 0.4, r * 0.07)})
					part(head, "cone:6", ac, {"pos": bp + Vector3(sx * r * 0.02, r * 0.22, 0), "rot": Vector3(0, 0, sx * 0.45), "scale": Vector3(r * 0.06, r * 0.32, r * 0.06)})
			"lights": # 꼬마전구 줄
				part(head, "torus", "#2f6a3a", {"pos": Vector3(0, r * 0.48, 0), "rot": Vector3(PI / 2 - 0.1, 0, 0), "scale": Vector3(r * 0.95, r * 0.95, r * 0.5), "outline": false})
				var lc := ["#ff5f6d", "#ffd35c", "#5ac8e0", "#8fe07a", "#c4a8ff"]
				for i in 9:
					var ang := i / 9.0 * TAU
					part(head, "sphere:6", lc[i % 5], {"pos": Vector3(cos(ang) * r * 0.95, r * 0.46 + sin(ang) * r * 0.1, sin(ang) * r * 0.95), "scale": Vector3(r * 0.08, r * 0.11, r * 0.08), "outline": false, "emissive": true})
			"star_top": # 트리 꼭대기 별
				part(head, "octa", "#ffd35c", {"pos": Vector3(0, r * 1.3, 0), "scale": Vector3(r * 0.24, r * 0.32, r * 0.12), "emissive": true})
				part(head, "octa", "#fff3a0", {"pos": Vector3(0, r * 1.3, 0), "rot": Vector3(0, 0, PI / 4), "scale": Vector3(r * 0.2, r * 0.27, r * 0.1), "emissive": true, "outline": false})
			"beard": # 산타 수염
				part(head, "sphere:12", "#ffffff", {"pos": Vector3(0, -r * 0.55, r * 0.6), "scale": Vector3(r * 0.62, r * 0.48, r * 0.38)})
				for sx in [-1.0, 1.0]:
					part(head, "sphere:8", "#ffffff", {"pos": Vector3(sx * r * 0.17, -r * 0.26, r * 0.9), "rot": Vector3(0, 0, sx * 0.35), "scale": Vector3(r * 0.22, r * 0.1, r * 0.09)})
			"icing": # 진저브레드 아이싱 물결
				for i in 12:
					var ang := i / 12.0 * TAU
					part(head, "sphere:6", "#ffffff", {"pos": Vector3(cos(ang) * r * 0.9, r * (0.42 + (i % 2) * 0.09), sin(ang) * r * 0.9), "scale": Vector3(r * 0.09, r * 0.05, r * 0.09), "outline": false})
				for sx in [-1.0, 1.0]:
					part(head, "sphere:6", "#ff7a9a", {"pos": Vector3(sx * r * 0.52, -r * 0.22, r * 0.78), "scale": Vector3(r * 0.1, r * 0.07, r * 0.05), "outline": false})
			"bowtie": # 나비넥타이
				var bt: String = spec.get("bowtie_color", "#e0404a")
				var bp := Vector3(0, -r * 0.9, r * 0.5)
				for sx in [-1.0, 1.0]:
					part(head, "cone:4", bt, {"pos": bp + Vector3(sx * r * 0.2, 0, 0), "rot": Vector3(0, 0, sx * PI / 2), "scale": Vector3(r * 0.15, r * 0.28, r * 0.09)})
				part(head, "sphere:8", bt, {"pos": bp, "scale": r * 0.09})
			"witch_hat": # 마녀 모자: 넓은 챙 + 휘어진 원뿔 + 금띠
				var wc: String = spec.get("witch_color", "#5a3a8a")
				part(head, "cyl:16", wc, {"pos": Vector3(0, r * 0.78, 0), "rot": Vector3(-0.08, 0, 0.1), "scale": Vector3(r * 1.3, r * 0.05, r * 1.3)})
				part(head, "cone:12", wc, {"pos": Vector3(r * 0.08, r * 1.35, -r * 0.05), "rot": Vector3(-0.18, 0, -0.2), "scale": Vector3(r * 0.66, r * 1.15, r * 0.66)})
				part(head, "cyl:12", spec.get("band_color", "#ffd35c"), {"pos": Vector3(r * 0.02, r * 0.88, 0), "rot": Vector3(-0.08, 0, 0.1), "scale": Vector3(r * 0.64, r * 0.11, r * 0.64), "outline": false})
			"pumpkin_hat": # 머리 위 작은 잭오랜턴
				var pc := Vector3(0, r * 1.05, 0)
				for i in 6:
					var ang := i / 6.0 * TAU
					part(head, "sphere:10", "#ff8a2a", {"pos": pc + Vector3(cos(ang) * r * 0.17, 0, sin(ang) * r * 0.17), "scale": Vector3(r * 0.25, r * 0.27, r * 0.25)})
				part(head, "cyl:6", "#4a7a3a", {"pos": pc + Vector3(0, r * 0.3, 0), "rot": Vector3(0, 0, 0.25), "scale": Vector3(r * 0.05, r * 0.16, r * 0.05)})
				for sx in [-1.0, 1.0]:
					part(head, "octa", "#ffe066", {"pos": pc + Vector3(sx * r * 0.12, r * 0.05, r * 0.41), "scale": Vector3(r * 0.06, r * 0.06, r * 0.03), "emissive": true, "outline": false})
				part(head, "box", "#ffe066", {"pos": pc + Vector3(0, -r * 0.09, r * 0.41), "scale": Vector3(r * 0.2, r * 0.04, r * 0.03), "emissive": true, "outline": false})
			"stem": # 호박 꼭지 + 잎 + 덩굴
				part(head, "cyl:6", "#5a7a3a", {"pos": Vector3(0, r * 1.02, 0), "rot": Vector3(0, 0, 0.2), "scale": Vector3(r * 0.08, r * 0.26, r * 0.08)})
				part(head, "sphere:6", "#4fae5a", {"pos": Vector3(r * 0.2, r * 0.98, 0), "rot": Vector3(0, 0, -1.0), "scale": Vector3(r * 0.09, r * 0.22, r * 0.05)})
				part(head, "torus", "#4fae5a", {"pos": Vector3(-r * 0.16, r * 1.0, 0), "scale": Vector3(r * 0.1, r * 0.1, r * 0.4), "outline": false})
			"bolts": # 프랑켄 목 볼트
				for sx in [-1.0, 1.0]:
					part(head, "cyl:8", "#9aa3b5", {"pos": Vector3(sx * r * 0.95, -r * 0.35, 0), "rot": Vector3(0, 0, PI / 2), "scale": Vector3(r * 0.08, r * 0.32, r * 0.08)})
					part(head, "cyl:8", "#c8d0dc", {"pos": Vector3(sx * r * 1.1, -r * 0.35, 0), "rot": Vector3(0, 0, PI / 2), "scale": Vector3(r * 0.14, r * 0.06, r * 0.14)})
			"stitches": # 이마 꿰맨 자국
				var sp := Vector3(r * 0.18, r * 0.48, r * 0.86)
				part(head, "box", "#3a2a3a", {"pos": sp, "rot": Vector3(-0.55, 0, 0.18), "scale": Vector3(r * 0.42, r * 0.035, r * 0.03), "outline": false})
				for i in 3:
					part(head, "box", "#3a2a3a", {"pos": sp + Vector3((i - 1) * r * 0.13, (i - 1) * r * 0.025, 0.0), "rot": Vector3(-0.55, 0, 0.18), "scale": Vector3(r * 0.03, r * 0.15, r * 0.03), "outline": false})
			"collar": # 뱀파이어 망토 깃
				var cc: String = spec.get("collar_color", "#4a2a6a")
				for sx in [-1.0, 1.0]:
					var cp := Vector3(sx * r * 0.72, -r * 0.05, -r * 0.42)
					var rot := Vector3(0.2, sx * 0.75, sx * -0.55)
					part(head, "box", cc, {"pos": cp, "rot": rot, "scale": Vector3(r * 0.72, r * 1.05, r * 0.05)})
					part(head, "box", "#d0304a", {"pos": cp + _euler(rot) * Vector3(0, 0, r * 0.035), "rot": rot, "scale": Vector3(r * 0.6, r * 0.9, r * 0.02), "outline": false})
			"wisps": # 둥둥 떠다니는 도깨비불 (바깥 푸른 불꽃 + 안쪽 흰 심지)
				var wc: String = spec.get("wisp_color", "#b48cff")
				for i in 3:
					var ang := i / 3.0 * TAU + 0.9
					var wp := Vector3(cos(ang) * r * 1.4, r * (0.45 + 0.3 * i), sin(ang) * r * 0.75)
					part(head, "sphere:10", wc, {"pos": wp, "scale": r * 0.15, "emissive": true})
					part(head, "cone:10", wc, {"pos": wp + Vector3(0, r * 0.2, 0), "rot": Vector3(0, 0, 0.25 * (i - 1)), "scale": Vector3(r * 0.14, r * 0.36, r * 0.14), "emissive": true})
					part(head, "sphere:8", "#ffffff", {"pos": wp + Vector3(0, -r * 0.01, r * 0.06), "scale": r * 0.08, "emissive": true, "outline": false})
					part(head, "cone:8", "#ffffff", {"pos": wp + Vector3(0, r * 0.1, r * 0.06), "scale": Vector3(r * 0.07, r * 0.18, r * 0.07), "emissive": true, "outline": false})
			"candy_corn": # 캔디콘 (노랑·주황·흰 띠)
				part(head, "cone:10", "#ffd35c", {"pos": Vector3(0, r * 1.13, 0), "scale": Vector3(r * 0.24, r * 0.5, r * 0.24)})
				part(head, "cone:10", "#ff8a2a", {"pos": Vector3(0, r * 1.2, 0), "scale": Vector3(r * 0.178, r * 0.36, r * 0.178), "outline": false})
				part(head, "cone:10", "#ffffff", {"pos": Vector3(0, r * 1.29, 0), "scale": Vector3(r * 0.088, r * 0.18, r * 0.088), "outline": false})
			"heart_clip": # 하트 머리핀
				heart(head, Vector3(r * 0.55, r * 0.74, r * 0.35), r * 0.3, spec.get("heart_color", "#ff5f8a"), false, Vector3(0, 0.5, -0.35))
			"hearts_orbit": # 머리 주위를 도는 하트
				var hc := ["#ff5f8a", "#ff9ec4", "#ff3a5a"]
				for i in 3:
					var ang := i / 3.0 * TAU + 0.5
					heart(head, Vector3(cos(ang) * r * 1.4, r * (0.55 + 0.25 * i), sin(ang) * r * 0.6), r * 0.2, hc[i], true, Vector3(0, -ang * 0.3, 0.2 * (i - 1)))
			"halo": # 천사 고리
				part(head, "torus", "#ffe066", {"pos": Vector3(0, r * 1.32, -r * 0.05), "rot": Vector3(PI / 2 + 0.2, 0, 0), "scale": Vector3(r * 0.5, r * 0.5, r * 0.9), "emissive": true, "outline": false})
			"rose": # 장미 한 송이
				var rc: String = spec.get("rose_color", "#e0304a")
				var rp := Vector3(r * 0.5, r * 0.8, r * 0.42)
				part(head, "sphere:10", rc, {"pos": rp, "scale": Vector3(r * 0.24, r * 0.2, r * 0.24)})
				part(head, "torus", Color.html(rc).darkened(0.25).to_html(false), {"pos": rp + Vector3(0, r * 0.12, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(r * 0.1, r * 0.1, r * 0.8), "outline": false})
				for sx in [-1.0, 1.0]:
					part(head, "sphere:6", "#3f9a4a", {"pos": rp + Vector3(sx * r * 0.2, -r * 0.1, -r * 0.02), "rot": Vector3(0, 0, sx * 1.2), "scale": Vector3(r * 0.07, r * 0.17, r * 0.04)})
			"ribbon": # 커다란 리본
				var rb: String = spec.get("ribbon_color", "#ff5f8a")
				for sx in [-1.0, 1.0]:
					part(head, "sphere:10", rb, {"pos": Vector3(sx * r * 0.28, r * 1.0, 0), "rot": Vector3(0, 0, sx * 0.5), "scale": Vector3(r * 0.3, r * 0.18, r * 0.13)})
					part(head, "box", rb, {"pos": Vector3(sx * r * 0.12, r * 0.82, r * 0.05), "rot": Vector3(0, 0, sx * 0.35), "scale": Vector3(r * 0.09, r * 0.24, r * 0.04)})
				part(head, "sphere:8", rb, {"pos": Vector3(0, r * 0.98, 0.0), "scale": r * 0.11})
			"sprinkles": # 알록달록 스프링클
				var sc := ["#ff5f8a", "#ffd35c", "#5ac8e0", "#8fe07a", "#c4a8ff", "#ffffff"]
				for i in 16:
					var yy := 0.42 + (i % 6) * 0.1
					var ang := i * 2.39996
					var rr := sqrt(maxf(0.0, 1.0 - yy * yy)) * r * 1.03
					part(head, "box", sc[i % 6], {"pos": Vector3(cos(ang) * rr, yy * r * 1.03, sin(ang) * rr), "rot": Vector3(ang, ang * 1.7, 0.6), "scale": Vector3(r * 0.06, r * 0.17, r * 0.06), "outline": false})
			"choco_drip": # 초콜릿 코팅 + 흘러내림
				var dc: String = spec.get("choco_color", "#6a3c22")
				part(head, "sphere:16", dc, {"pos": Vector3(0, r * 0.4, -r * 0.02), "scale": Vector3(r * 1.04, r * 0.66, r * 1.04)})
				for i in 9:
					var ang := i / 9.0 * TAU + 0.2
					if sin(ang) > 0.55:
						continue # 얼굴 앞은 비움
					part(head, "sphere:8", dc, {"pos": Vector3(cos(ang) * r * 0.96, r * 0.12, sin(ang) * r * 0.96), "scale": Vector3(r * 0.13, r * 0.24, r * 0.12)})
			"cherry": # 체리
				part(head, "sphere:10", "#e0304a", {"pos": Vector3(r * 0.05, r * 1.1, 0), "scale": r * 0.16})
				part(head, "cyl:6", "#4a7a3a", {"pos": Vector3(r * 0.12, r * 1.32, 0), "rot": Vector3(0, 0, -0.5), "scale": Vector3(r * 0.025, r * 0.26, r * 0.025), "outline": false})
			"cadet_cap": # 훈련생 모자: 둥근 챙모자 + 앞챙 + 흰 띠 (와일디 펫 머리에 맞춤)
				var cp: String = spec.get("acc_color", "#3fbf8f")
				part(head, "sphere:16", cp, {"pos": Vector3(0, r * 0.42, -r * 0.04), "scale": Vector3(r * 0.74, r * 0.42, r * 0.66)})
				part(head, "cyl:16", "#ffffff", {"pos": Vector3(0, r * 0.42, -r * 0.04), "scale": Vector3(r * 0.75, r * 0.07, r * 0.67), "outline": false})
				part(head, "cyl:16", cp, {"pos": Vector3(0, r * 0.4, r * 0.6), "rot": Vector3(0.22, 0, 0), "scale": Vector3(r * 0.5, r * 0.05, r * 0.34)})
			"macaron": # 마카롱 모자
				var mc: String = spec.get("macaron_color", "#b8e8d0")
				part(head, "cyl:16", mc, {"pos": Vector3(0, r * 0.9, 0), "rot": Vector3(0, 0, 0.15), "scale": Vector3(r * 0.52, r * 0.15, r * 0.52)})
				part(head, "cyl:16", "#fffaf0", {"pos": Vector3(-r * 0.015, r * 1.02, 0), "rot": Vector3(0, 0, 0.15), "scale": Vector3(r * 0.48, r * 0.09, r * 0.48), "outline": false})
				part(head, "cyl:16", mc, {"pos": Vector3(-r * 0.03, r * 1.14, 0), "rot": Vector3(0, 0, 0.15), "scale": Vector3(r * 0.52, r * 0.15, r * 0.52)})
			"cotton_candy": # 솜사탕 구름
				var cc := ["#ffb3d9", "#b3d9ff", "#ffd6ec", "#c8e6ff"]
				for i in 7:
					var ang := i / 6.0 * TAU
					var cp := Vector3(0, r * 1.12, 0) if i == 6 else Vector3(cos(ang) * r * 0.42, r * 0.88, sin(ang) * r * 0.42)
					part(head, "sphere:10", cc[i % 4], {"pos": cp, "scale": r * (0.34 if i == 6 else 0.28)})
			"lolly": # 머리에 꽂은 롤리팝
				var lc: String = spec.get("lolly_color", "#ff7ab8")
				part(head, "cyl:6", "#ffffff", {"pos": Vector3(r * 0.25, r * 1.05, 0), "rot": Vector3(0, 0, -0.3), "scale": Vector3(r * 0.04, r * 0.55, r * 0.04)})
				var lp := Vector3(r * 0.4, r * 1.42, 0)
				part(head, "cyl:16", lc, {"pos": lp, "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(r * 0.3, r * 0.08, r * 0.3)})
				part(head, "torus", "#ffffff", {"pos": lp + Vector3(0, 0, r * 0.045), "scale": Vector3(r * 0.19, r * 0.19, r * 0.3), "outline": false})
				part(head, "torus", "#ffffff", {"pos": lp + Vector3(0, 0, r * 0.045), "scale": Vector3(r * 0.08, r * 0.08, r * 0.3), "outline": false})

## 하트 모양: 동그란 두 봉우리 + 아래로 뾰족한 원뿔 (s = 크기)
func heart(p: P, pos: Vector3, s: float, col: String, emissive := false, rot := Vector3.ZERO) -> void:
	var hp := P.new(p.g, p.xf * Transform3D(_euler(rot), pos))
	for sx in [-1.0, 1.0]:
		part(hp, "sphere:10", col, {"pos": Vector3(sx * s * 0.42, s * 0.15, 0), "scale": Vector3(s * 0.5, s * 0.5, s * 0.32), "emissive": emissive})
	part(hp, "cone:10", col, {"pos": Vector3(0, -s * 0.38, 0), "rot": Vector3(0, 0, PI), "scale": Vector3(s * 0.88, s * 0.72, s * 0.32), "emissive": emissive})

func weapon(hand: P, kind: String) -> void:
	match kind:
		"candy_cane": # 지팡이 사탕
			part(hand, "cyl:8", "#ffffff", {"pos": Vector3(0, 0.14, 0), "scale": Vector3(0.024, 0.44, 0.024)})
			for i in 4:
				part(hand, "torus", "#e0404a", {"pos": Vector3(0, -0.02 + i * 0.1, 0), "rot": Vector3(PI / 2 + 0.35, 0, 0), "scale": Vector3(0.026, 0.026, 0.14), "outline": false})
			part(hand, "smile", "#ffffff", {"pos": Vector3(0.07, 0.36, 0), "scale": Vector3(0.07, 0.07, 0.085)})
			part(hand, "cyl:8", "#e0404a", {"pos": Vector3(0.14, 0.33, 0), "scale": Vector3(0.024, 0.06, 0.024)})
		"lollipop": # 롤리팝
			part(hand, "cyl:6", "#ffffff", {"pos": Vector3(0, 0.12, 0), "scale": Vector3(0.018, 0.36, 0.018)})
			part(hand, "cyl:16", "#ff7ab8", {"pos": Vector3(0, 0.36, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(0.13, 0.035, 0.13)})
			part(hand, "torus", "#ffffff", {"pos": Vector3(0, 0.36, 0.02), "scale": Vector3(0.085, 0.085, 0.12), "outline": false})
			part(hand, "torus", "#ffffff", {"pos": Vector3(0, 0.36, 0.02), "scale": Vector3(0.04, 0.04, 0.12), "outline": false})
		"heart_wand": # 하트 지팡이
			part(hand, "cyl:6", "#ffd35c", {"pos": Vector3(0, 0.12, 0), "scale": Vector3(0.02, 0.42, 0.02)})
			heart(hand, Vector3(0, 0.4, 0), 0.11, "#ff5f8a", true)
		"sword":
			part(hand, "box", "#e8eef8", {"pos": Vector3(0, 0.22, 0), "scale": Vector3(0.06, 0.38, 0.025)})
			part(hand, "box", "#c49a5a", {"pos": Vector3(0, 0.02, 0), "scale": Vector3(0.18, 0.04, 0.05)})
			part(hand, "cyl:6", "#7a5a3a", {"pos": Vector3(0, -0.06, 0), "scale": Vector3(0.025, 0.12, 0.025)})
		"dagger":
			part(hand, "cone:4", "#d8c8ff", {"pos": Vector3(0, 0.14, 0), "scale": Vector3(0.05, 0.22, 0.02)})
			part(hand, "box", "#5a3d7a", {"pos": Vector3(0, 0.02, 0), "scale": Vector3(0.12, 0.03, 0.04)})
		"staff":
			part(hand, "cyl:6", "#8a6a4a", {"pos": Vector3(0, 0.12, 0), "scale": Vector3(0.025, 0.62, 0.025)})
			part(hand, "sphere:10", "#c08cff", {"pos": Vector3(0, 0.48, 0), "scale": 0.085, "emissive": true})
		"bow":
			part(hand, "torus", "#a8783a", {"pos": Vector3(0, 0.1, 0), "rot": Vector3(0, PI / 2, 0), "scale": Vector3(0.22, 0.26, 0.22)})
		"axe":
			part(hand, "cyl:6", "#8a6a4a", {"pos": Vector3(0, 0.12, 0), "scale": Vector3(0.025, 0.5, 0.025)})
			part(hand, "box", "#d8dee8", {"pos": Vector3(0.08, 0.32, 0), "scale": Vector3(0.16, 0.16, 0.03)})
		"spear":
			part(hand, "cyl:6", "#a8783a", {"pos": Vector3(0, 0.18, 0), "scale": Vector3(0.02, 0.75, 0.02)})
			part(hand, "cone:4", "#e8eef8", {"pos": Vector3(0, 0.6, 0), "scale": Vector3(0.05, 0.14, 0.05)})
		"chakram": # 둥근 날붙이 고리 + 바깥으로 뻗은 날 + 가운데 손잡이
			part(hand, "torus", "#d8dee8", {"scale": Vector3(0.2, 0.2, 0.4)})
			for i in 6:
				var a := i / 6.0 * TAU
				part(hand, "cone:3", "#eef2f8", {"pos": Vector3(cos(a) * 0.235, sin(a) * 0.235, 0), "rot": Vector3(0, 0, a - PI / 2 - 0.35), "scale": Vector3(0.05, 0.11, 0.02)})
			part(hand, "box", "#8a5a3a", {"scale": Vector3(0.34, 0.04, 0.035)})
			part(hand, "sphere:8", "#ffd35c", {"scale": 0.04, "emissive": true})
		"club":
			part(hand, "cone:8", "#a8783a", {"pos": Vector3(0, 0.2, 0), "rot": Vector3(PI, 0, 0), "scale": Vector3(0.09, 0.45, 0.09)})
		"drumstick":
			part(hand, "cyl:6", "#f4e3c6", {"pos": Vector3(0, 0.14, 0), "scale": Vector3(0.022, 0.42, 0.022)})
			part(hand, "sphere:10", "#ff5f6d", {"pos": Vector3(0, 0.36, 0), "scale": 0.055})
		"shield":
			part(hand, "cyl:12", "#c49a5a", {"pos": Vector3(0, 0.05, 0.05), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(0.2, 0.04, 0.2)})
			part(hand, "sphere:8", "#e8eef8", {"pos": Vector3(0, 0.05, 0.08), "scale": Vector3(0.07, 0.07, 0.04)})

func tail(rootp: P, spec: Dictionary, y: float, z: float, s := 1.0) -> void:
	if not spec.has("tail"):
		return
	if spec.tail == "stinger":
		var prev := P.new(rootp.g, rootp.xf * Transform3D(Basis.IDENTITY, Vector3(0, y, z)))
		for i in 4:
			prev = P.new(prev.g, prev.xf * Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(0, 0.1 * s, -0.06 * s)))
			part(prev, "sphere:8", spec.skin, {"scale": 0.08 * s})
		part(prev, "cone:6", spec.accent, {"pos": Vector3(0, 0.06 * s, 0.05 * s), "rot": Vector3(1.9, 0, 0), "scale": Vector3(0.05 * s, 0.14 * s, 0.05 * s)})
		return
	var long: bool = spec.tail == "long"
	part(rootp, "cone:8", spec.skin, {"pos": Vector3(0, y, z - (0.22 if long else 0.12) * s), "rot": Vector3(-PI / 2 - 0.25, 0, 0), "scale": Vector3(0.11 * s, (0.45 if long else 0.22) * s, 0.11 * s)})

func wings(rootp: P, spec: Dictionary, y: float, z: float, s := 1.0) -> Array:
	var out: Array = []
	if not spec.has("wings"):
		return out
	for sx in [-1.0, 1.0]:
		var w := group(rootp, "WingL" if sx < 0 else "WingR", Vector3(sx * 0.18 * s, y, z), Vector3(0, sx * 0.5, sx * -0.35))
		w.g.set_meta("side", sx)
		out.append(w.g)
		if spec.wings == "feather":
			part(w, "sphere:10", spec.skin, {"pos": Vector3(sx * 0.2 * s, 0, 0), "scale": Vector3(0.26 * s, 0.13 * s, 0.07 * s)})
			part(w, "sphere:10", spec.accent, {"pos": Vector3(sx * 0.3 * s, -0.04 * s, 0.02 * s), "scale": Vector3(0.16 * s, 0.07 * s, 0.05 * s), "outline": false})
		else:
			var col: String = spec.skin if spec.wings == "bat" else spec.accent
			for k in 3:
				part(w, "cone:3", col, {"pos": Vector3(sx * (0.12 + k * 0.11) * s, 0.06 * s - k * 0.04 * s, 0), "rot": Vector3(PI / 2, 0, sx * (1.2 + k * 0.25)), "scale": Vector3(0.1 * s, 0.32 * s, 0.02 * s)})
	return out

func crystals(rootp: P, color: String, y: float, z: float, s := 1.0) -> void:
	if color == "":
		return
	var spots := [Vector3(0, 0.12, -0.05), Vector3(-0.14, 0.05, -0.1), Vector3(0.14, 0.04, -0.1), Vector3(0.05, 0.0, -0.2)]
	for i in spots.size():
		var p: Vector3 = spots[i]
		part(rootp, "octa", color, {"pos": Vector3(p.x * s, y + p.y * s, z + p.z * s), "rot": Vector3(0.3 * i, 0.5 * i, 0.2), "scale": Vector3(0.07 * s, (0.15 + (i % 2) * 0.05) * s, 0.07 * s), "emissive": true})

# ───────────────────────── 몸체 타입별 ─────────────────────────
## 결과: Node3D (메타: body, head, arm_l, arm_r, wings, height)
static func build(spec: Dictionary, outline_width := 0.018) -> Node3D:
	var b := Chibi.new()
	return b._build(spec, outline_width)

func _build(spec: Dictionary, outline_width: float) -> Node3D:
	root = Node3D.new()
	root.name = "Chibi"
	var rp := P.new(root)
	var body := group(rp, "Body")
	var head: P = body
	var arm_l: P = null
	var arm_r: P = null
	var wing_nodes: Array = []
	var height := 1.1
	var belly: String = spec.get("belly", "#fff6e0")
	var finished := false
	var head_r := 0.3        # 장식(extras) 크기 기준
	var acc_head: P = null   # 장식을 붙일 곳 (null = head)
	match spec.body:
		"bean", "golem":
			var golem: bool = spec.body == "golem"
			var bw := 0.34 if golem else 0.24
			var hr := 0.27 if golem else 0.31
			if spec.has("mount"):
				var mc: String = spec.mount
				part(body, "sphere:14", mc, {"pos": Vector3(0, 0.26, 0), "scale": Vector3(0.26, 0.22, 0.38)})
				part(body, "sphere:14", mc, {"pos": Vector3(0, 0.38, 0.34), "scale": 0.18})
				for sx in [-1.0, 1.0]:
					part(body, "cone:4", mc, {"pos": Vector3(sx * 0.09, 0.55, 0.32), "scale": Vector3(0.05, 0.12, 0.04)})
					part(body, "sphere:6", "#1d1630", {"pos": Vector3(sx * 0.07, 0.42, 0.5), "scale": 0.025, "outline": false})
					for fz in [-0.2, 0.2]:
						part(body, "capsule", mc, {"pos": Vector3(sx * 0.15, 0.1, fz), "scale": Vector3(0.06, 0.08, 0.06)})
				part(body, "sphere:6", "#1d1630", {"pos": Vector3(0, 0.36, 0.52), "scale": 0.035, "outline": false})
				var rider := group(body, "Rider", Vector3(0, 0.32, -0.02), Vector3.ZERO, 0.78)
				var torso := part(rider, "sphere:16", spec.skin, {"pos": Vector3(0, 0.32, 0), "scale": Vector3(bw, bw * 1.05, bw * 0.92)})
				part(torso, "sphere:12", spec.accent, {"pos": Vector3(0, -0.1, 0.1), "scale": Vector3(1.02, 0.6, 0.95), "outline": false})
				head = group(rider, "Head", Vector3(0, 0.32 + bw + hr * 0.78, 0.02))
				part(head, "sphere:18", spec.skin, {"scale": Vector3(hr * 1.05, hr, hr)})
				arm_r = group(rider, "ArmR", Vector3(bw * 0.95, 0.38, 0.05))
				part(arm_r, "capsule", spec.skin, {"pos": Vector3(0, -0.06, 0), "scale": Vector3(0.06, 0.06, 0.06)})
				height = 1.35
			else:
				for sx in [-1.0, 1.0]:
					part(body, "sphere:10", spec.accent, {"pos": Vector3(sx * bw * 0.5, 0.05, 0.04), "scale": Vector3(bw * 0.38, bw * 0.26, bw * 0.48)})
				var torso := part(body, "sphere:16", spec.skin, {"pos": Vector3(0, 0.07 + bw * 1.05, 0), "scale": Vector3(bw, bw * 1.1, bw * 0.92)})
				part(torso, "sphere:12", belly, {"pos": Vector3(0, -0.08, 0.62), "scale": Vector3(0.62, 0.6, 0.42), "outline": false})
				part(torso, "cyl:14", spec.accent, {"pos": Vector3(0, -0.32, 0), "scale": Vector3(1.01, 0.28, 1.01), "outline": false})
				var arm_y := 0.07 + bw * 1.35
				arm_l = group(body, "ArmL", Vector3(-bw * 1.02, arm_y, 0.02))
				arm_r = group(body, "ArmR", Vector3(bw * 1.02, arm_y, 0.02))
				var arm_s := 0.12 if golem else 0.07
				part(arm_l, "sphere:10", spec.skin, {"pos": Vector3(0, -0.08, 0), "scale": Vector3(arm_s, arm_s * 1.5, arm_s)})
				part(arm_r, "sphere:10", spec.skin, {"pos": Vector3(0, -0.08, 0), "scale": Vector3(arm_s, arm_s * 1.5, arm_s)})
				head = group(body, "Head", Vector3(0, 0.07 + bw * 2.05 + hr * 0.72, 0.02))
				part(head, "sphere:20", spec.skin, {"scale": Vector3(hr * 1.06, hr, hr * 0.98)})
				height = head.g.position.y + hr + 0.1
				tail(body, spec, 0.2, -bw * 0.8)
				wing_nodes = wings(body, spec, arm_y + 0.05, -bw * 0.6)
				crystals(body, spec.get("crystals", ""), arm_y + 0.02, -bw * 0.75)
				if spec.get("spikes", false): # 등줄기 가시 (위에서 아래로 작아짐)
					for i in 4:
						var ang := 0.55 - i * 0.42
						var c := Vector3(0, 0.07 + bw * 1.05, 0)
						var pz := -cos(ang) * bw * 0.92
						var py := c.y + sin(ang) * bw * 1.1
						part(body, "cone:4", spec.accent, {"pos": Vector3(0, py, pz - 0.02), "rot": Vector3(-PI / 2 + ang * 0.6, 0, 0), "scale": Vector3(0.07, 0.18 - i * 0.025, 0.09)})
				if spec.get("shell", false):
					part(body, "sphere:14", spec.accent, {"pos": Vector3(0, arm_y - 0.05, -bw * 0.55), "scale": Vector3(bw * 0.95, bw * 1.05, bw * 0.6)})
		"blob":
			var r := 0.42
			part(body, "sphere:22", spec.skin, {"pos": Vector3(0, r * 0.78, 0), "scale": Vector3(r, r * 0.82, r * 0.95)})
			part(body, "sphere:12", spec.accent, {"pos": Vector3(-r * 0.35, r * 1.25, r * 0.4), "scale": Vector3(r * 0.16, r * 0.09, r * 0.08), "outline": false})
			if spec.has("hood"):
				for i in 3:
					part(body, "cone:8", spec.skin, {"pos": Vector3((i - 1) * r * 0.45, r * 0.12, -r * 0.1), "rot": Vector3(PI, 0, 0), "scale": Vector3(r * 0.22, r * 0.35, r * 0.22)})
			head = group(body, "Head", Vector3(0, r * 0.82, 0))
			face(head, spec, r * 0.62, 0.02, r * 0.42)
			var hs := spec.duplicate()
			hs.erase("hood")
			hs.erase("bandage")
			headwear(head, hs, r * 0.82)
			head_r = r * 0.82
			height = r * 1.75 + 0.15
			finished = true
		"quad":
			var L := 0.36
			var torso := part(body, "sphere:16", spec.skin, {"pos": Vector3(0, 0.3, -0.05), "scale": Vector3(L * 0.72, L * 0.62, L)})
			part(torso, "sphere:12", belly, {"pos": Vector3(0, -0.35, 0.1), "scale": Vector3(0.8, 0.5, 0.9), "outline": false})
			for sx in [-1.0, 1.0]:
				for fz in [-0.22, 0.14]:
					part(body, "capsule", spec.skin, {"pos": Vector3(sx * L * 0.55, 0.1, fz), "scale": Vector3(0.07, 0.07, 0.07)})
			head = group(body, "Head", Vector3(0, 0.52, 0.32))
			var hr := 0.26
			part(head, "sphere:18", spec.skin, {"scale": Vector3(hr * 1.05, hr * 0.92, hr)})
			part(head, "sphere:12", spec.skin, {"pos": Vector3(0, -hr * 0.35, hr * 0.7), "scale": Vector3(hr * 0.62, hr * 0.38, hr * 0.55)})
			tail(body, spec, 0.3, -L * 0.85, 1.2)
			wing_nodes = wings(body, spec, 0.52, -0.05, 1.3)
			crystals(body, spec.get("crystals", ""), 0.5, 0.02, 1.2)
			if spec.get("spikes", false): # 등줄기 가시
				for i in 4:
					var z := -0.04 - i * 0.1
					var y := 0.3 + 0.22 * sqrt(maxf(0.0, 1.0 - pow((z + 0.05) / 0.36, 2))) # 몸통 윤곽을 따라
					part(body, "cone:4", spec.accent, {"pos": Vector3(0, y + 0.04, z), "rot": Vector3(-0.3 - i * 0.2, 0, 0), "scale": Vector3(0.06, 0.16 - i * 0.025, 0.08)})
			if spec.get("weapon", "") == "chakram": # 팔이 없으니 등에 메고 다닌다
				weapon(group(body, "Chakram", Vector3(0.08, 0.7, -0.2), Vector3(-0.25, 0.35, 0.3)), "chakram")
			if spec.get("shell", false):
				var sh := part(body, "sphere:16", spec.accent, {"pos": Vector3(0, 0.42, -0.06), "scale": Vector3(L * 0.88, L * 0.62, L * 1.08)})
				for i in 4:
					part(sh, "cyl:6", "#a8885a", {"pos": Vector3(0.35 if i % 2 else -0.35, 0.75, 0.3 if i < 2 else -0.3), "rot": Vector3(0.4 * (1 if i < 2 else -1), 0, 0), "scale": Vector3(0.25, 0.05, 0.25), "outline": false})
			height = 0.95
		"serpent":
			var n: int = spec.get("heads", 1)
			for i in 3:
				part(body, "torus", spec.skin, {"pos": Vector3(0, 0.08 + i * 0.11, 0), "rot": Vector3(PI / 2, 0, i), "scale": Vector3(0.3 - i * 0.06, 0.3 - i * 0.06, 0.9)})
			part(body, "sphere:14", spec.skin, {"pos": Vector3(0, 0.12, 0), "scale": Vector3(0.28, 0.12, 0.28)})
			var heads: Array = []
			for k in n:
				var ang := 0.0 if n == 1 else (k - (n - 1) / 2.0) * 0.75
				var neck := group(body, "Neck%d" % k, Vector3(sin(ang) * 0.16, 0.35, 0.02), Vector3(0, 0, -ang * 0.9))
				part(neck, "capsule", spec.skin, {"pos": Vector3(0, 0.12, 0), "scale": Vector3(0.08, 0.16, 0.08)})
				var mid := absf(k - (n - 1) / 2.0) < 0.01
				var h := group(neck, "Head%d" % k, Vector3(0, 0.36 + (0.06 if mid else 0.0), 0.05), Vector3(0, 0, ang * 0.6), 0.8 if n > 1 else 1.0)
				part(h, "sphere:16", spec.skin, {"scale": Vector3(0.2, 0.17, 0.2)})
				part(h, "sphere:10", spec.accent, {"pos": Vector3(0, -0.08, 0.1), "scale": Vector3(0.09, 0.035, 0.08), "outline": false})
				face(h, spec, 0.19, 0.02, 0)
				heads.append(h)
			head = heads[n / 2]
			head_r = 0.19
			height = 0.95
			finished = true
		"bird":
			var r := 0.27
			var torso := part(body, "sphere:18", spec.skin, {"pos": Vector3(0, 0.38, 0), "scale": Vector3(r, r * 1.05, r)})
			part(torso, "sphere:12", spec.accent, {"pos": Vector3(0, -0.15, 0.6), "scale": Vector3(0.62, 0.6, 0.4), "outline": false})
			for sx in [-1.0, 1.0]:
				part(body, "cone:4", "#f0a040", {"pos": Vector3(sx * 0.08, 0.06, 0.04), "rot": Vector3(PI, 0, 0), "scale": Vector3(0.04, 0.14, 0.04)})
			head = group(body, "Head", Vector3(0, 0.62, 0.04))
			part(head, "sphere:16", spec.skin, {"scale": Vector3(0.2, 0.19, 0.19)})
			part(head, "cone:6", "#f6b740", {"pos": Vector3(0, -0.04, 0.2), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(0.05, 0.1, 0.04)})
			ears(head, spec, 0.2)
			face(head, spec, 0.2)
			wing_nodes = wings(body, spec, 0.42, -0.02, 1.4)
			head_r = 0.2
			if spec.get("wings", "") == "bat":
				body.g.position.y = 0.25
			height = 1.05
			finished = true
		"spider":
			var torso := part(body, "sphere:16", spec.skin, {"pos": Vector3(0, 0.3, -0.12), "scale": Vector3(0.27, 0.22, 0.3)})
			part(torso, "sphere:8", spec.accent, {"pos": Vector3(0, 0.7, -0.2), "scale": Vector3(0.3, 0.2, 0.3), "outline": false})
			var legs := 3 if spec.get("tail", "") == "stinger" else 4
			for sx in [-1.0, 1.0]:
				for i in legs:
					var leg := P.new(body.g, body.xf * Transform3D(_euler(Vector3(0, sx * (0.6 - i * 0.35), sx * -0.9)), Vector3(sx * 0.18, 0.28, 0.05 - i * 0.1)))
					part(leg, "capsule", spec.skin, {"pos": Vector3(0, -0.16, 0), "scale": Vector3(0.035, 0.14, 0.035)})
			if spec.get("tail", "") == "stinger":
				for sx in [-1.0, 1.0]:
					part(body, "sphere:10", spec.accent, {"pos": Vector3(sx * 0.2, 0.28, 0.32), "scale": Vector3(0.09, 0.06, 0.12)})
				tail(body, spec, 0.36, -0.32, 1.1)
			head = group(body, "Head", Vector3(0, 0.36, 0.17))
			part(head, "sphere:16", spec.skin, {"scale": Vector3(0.21, 0.19, 0.18)})
			face(head, spec, 0.2, 0.03, 0)
			head_r = 0.2
			height = 0.85
			finished = true
		"legend": # 시즌 2 전설·이레: 손으로 빚은 전용 조형 (legend_models.gd)
			height = LegendModels.sculpt(self, body, str(spec.get("sculpt", "irry")))
			head_r = 0.25
			finished = true
		"lava": # 시즌 3 용암 지대: 전용 조형 (lava_models.gd), pal 0 = 불씨 / 1 = 흑요석
			height = LavaModels.sculpt(self, body, str(spec.get("sculpt", "ember_newt")), int(spec.get("pal", 1)))
			head_r = 0.25
			finished = true
		"bot":
			var torso := part(body, "capsule", spec.skin, {"pos": Vector3(0, 0.55, 0), "scale": Vector3(0.3, 0.16, 0.27)})
			part(torso, "box", "#2a2340", {"pos": Vector3(0, 0.35, 0.78), "scale": Vector3(1.2, 1.1, 0.3), "outline": false})
			for sx in [-1.0, 1.0]:
				part(body, "sphere:10", "#7ff6ff", {"pos": Vector3(sx * 0.11, 0.62, 0.26), "scale": Vector3(0.05, 0.07, 0.02), "outline": false, "emissive": true})
				part(body, "sphere:10", spec.accent, {"pos": Vector3(sx * 0.34, 0.52, 0), "scale": 0.08})
			part(body, "sphere:8", "#ff9bb5", {"pos": Vector3(0, 0.5, 0.27), "scale": Vector3(0.05, 0.025, 0.02), "outline": false})
			part(body, "cyl:6", "#c8c2e0", {"pos": Vector3(0, 0.98, 0), "scale": Vector3(0.015, 0.16, 0.015), "outline": false})
			part(body, "sphere:10", spec.accent, {"pos": Vector3(0, 1.08, 0), "scale": 0.06, "emissive": true})
			part(body, "cyl:14", "#c8c2e0", {"pos": Vector3(0, 0.16, 0), "scale": Vector3(0.16, 0.06, 0.16)})
			part(body, "octa", "#ffd35c", {"pos": Vector3(0, 0.66, -0.3), "scale": Vector3(0.08, 0.12, 0.04), "emissive": true})
			acc_head = P.new(body.g, body.xf * Transform3D(Basis(), Vector3(0, 0.58, 0)))
			head_r = 0.4
			height = 1.2
			finished = true

	if not finished:
		var hr2 := 0.27 if spec.body == "golem" else (0.26 if spec.body == "quad" else 0.31)
		face(head, spec, hr2)
		ears(head, spec, 0.27 if spec.body == "golem" else 0.31)
		headwear(head, spec, hr2)
		head_r = hr2
		if spec.get("bandage", false) and spec.body != "quad":
			for i in 3:
				part(body, "torus", spec.get("bandage_color", "#fffaf0"), {"pos": Vector3(0, 0.2 + i * 0.13, 0), "rot": Vector3(PI / 2 + (i - 1) * 0.2, 0, 0), "scale": Vector3(0.25, 0.25, 0.8), "outline": false})
		if spec.has("weapon"):
			if spec.weapon == "shield" and arm_l != null:
				weapon(arm_l, "shield")
			elif arm_r != null and spec.weapon == "chakram": # 고리 날을 옆으로 들어 앞에서 둥글게 보이게
				weapon(P.new(arm_r.g, Transform3D(Basis.from_euler(Vector3(0.1, -0.7, -0.25)).scaled(Vector3.ONE * 1.15), Vector3(0.12, -0.02, 0.1))), "chakram")
			elif arm_r != null:
				# 무기는 따로 묶어 둔다 → 스킬 연출에서 숨겼다 다시 보이게(던지기) 할 수 있음
				var hand := group(P.new(arm_r.g), "Weapon", Vector3(0.02, -0.14, 0.06), Vector3(0.5, 0, 0))
				weapon(hand, spec.weapon)
				root.set_meta("weapon", hand.g)

	if spec.has("acc"):
		extras(acc_head if acc_head != null else head, spec, head_r)
	var mat := make_material(outline_width)
	_commit(mat)
	root.set_meta("material", mat)
	root.set_meta("body", body.g)
	root.set_meta("head", head.g)
	root.set_meta("arm_l", arm_l.g if arm_l else null)
	root.set_meta("arm_r", arm_r.g if arm_r else null)
	root.set_meta("wings", wing_nodes)
	root.set_meta("height", height)
	return root

static func build_unit(def_id: String, skin := "") -> Node3D:
	var n := build(Cosmetics.model_of(def_id, skin))
	var s: float = Cosmetics.base_model(def_id).get("scale", 1.0)
	n.scale = Vector3.ONE * s
	n.set_meta("height", float(n.get_meta("height")) * s)
	return n

## 플레이어 아바타 (가이드 봇 → 와일디)
## skin = 펫 스킨 id ("" 이면 기본 와일디에 플레이어 색)
static func build_avatar(color := "#ff5fa2", skin := "") -> Node3D:
	var spec := Cosmetics.model_of(Cosmetics.PET, skin).duplicate()
	if skin == "":
		spec.accent = color
	return build(spec)

# ───────────────────────── 범용 툰 메시 빌더 (소품·섬 등) ─────────────────────────
## 사용: var b := Chibi.new(); var p := b.begin(); b.part(p, ...); var node := b.finish()
func begin(name := "Props") -> P:
	root = Node3D.new()
	root.name = name
	return P.new(root)

func finish(outline_width := 0.03, shadows := true) -> Node3D:
	var mat := make_material(outline_width)
	_commit(mat)
	if not shadows:
		for c in root.find_children("Mesh", "MeshInstance3D", true, false):
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.set_meta("material", mat)
	return root
