# 매끈한 '조각' 몸통: 여러 도형을 부드럽게 녹여 붙인 하나의 표면(SDF smooth union)을 메시로 만든다.
# (기존 Chibi 는 구·원뿔을 겹쳐 붙여 '도형 모음'처럼 보인다 → 이음매 없는 덩어리로)
# - 도형: ell(타원체), cone(두 끝 반지름이 다른 둥근 막대)
# - 칠: paint(구 범위), below(높이 아래) — 모양은 그대로, 색만
# - 표면 추출: surface nets (격자 칸마다 정점 하나, 부호가 바뀌는 모서리마다 사각형)
# 개발 단계 시안용. 실제 적용 시에는 미리 구워(.res) 두고 불러오면 된다.
class_name Sculpt
extends RefCounted

static func _smin(a: float, b: float, k: float) -> Vector2:
	# 반환: (거리, b 쪽 가중치)
	if k <= 0.0:
		return Vector2(minf(a, b), 1.0 if b < a else 0.0)
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return Vector2(lerpf(a, b, h) - k * h * (1.0 - h), h)

static func _prim(p: Vector3, s: Dictionary) -> float:
	match s.t:
		"ell":
			var q: Vector3 = (p - s.c)
			var r: Vector3 = s.r
			var k0 := (q / r).length()
			var k1 := (q / (r * r)).length()
			return k0 * (k0 - 1.0) / maxf(k1, 1e-5)
		"cone":
			var a: Vector3 = s.a
			var ba: Vector3 = s.b - a
			var t := clampf((p - a).dot(ba) / ba.dot(ba), 0.0, 1.0)
			return (p - a - ba * t).length() - lerpf(s.ra, s.rb, t)
	return 1e9

## 거리와 색
static func eval(p: Vector3, prims: Array) -> Array:
	var d := 1e9
	var col := Color.WHITE
	for s in prims:
		if s.t == "paint" or s.t == "below":
			continue
		var e := _prim(p, s)
		var m := _smin(d, e, s.get("k", 0.0))
		d = m.x
		col = col.lerp(s.col, m.y)
	for s in prims:
		if s.t == "paint":
			var w := 1.0 - smoothstep(s.r - s.get("soft", 0.02), s.r + s.get("soft", 0.02), (p - s.c).length())
			col = col.lerp(s.col, w)
		elif s.t == "below":
			col = col.lerp(s.col, 1.0 - smoothstep(s.y - 0.01, s.y + 0.01, p.y))
	return [d, col]

static func _bounds(prims: Array) -> AABB:
	var box := AABB()
	var first := true
	for s in prims:
		var b: AABB
		match s.t:
			"ell": b = AABB(s.c - s.r, s.r * 2.0)
			"cone":
				var rr: float = maxf(s.ra, s.rb)
				b = AABB(s.a, Vector3.ZERO).expand(s.b).grow(rr)
			_: continue
		box = b if first else box.merge(b)
		first = false
	return box.grow(0.06)

## 표면을 Chibi 의 묶음(surface)에 정점으로 바로 넣는다 (같은 툰 재질·외곽선)
static func add_to(surf: Dictionary, prims: Array, cell := 0.022) -> void:
	var box := _bounds(prims)
	var n := Vector3i((box.size / cell).ceil()) + Vector3i.ONE
	var nx := n.x
	var ny := n.y
	var nz := n.z
	var f := PackedFloat32Array()
	f.resize(nx * ny * nz)
	for k in nz:
		for j in ny:
			for i in nx:
				f[i + nx * (j + ny * k)] = eval(box.position + Vector3(i, j, k) * cell, prims)[0]
	var cell_v := {}
	var base: int = surf.v.size()
	var corners := [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
	var edges := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	var count := 0
	for k in nz - 1:
		for j in ny - 1:
			for i in nx - 1:
				var vals := []
				var neg := 0
				for c in corners:
					var v := f[(i + c.x) + nx * ((j + c.y) + ny * (k + c.z))]
					vals.append(v)
					if v < 0.0: neg += 1
				if neg == 0 or neg == 8:
					continue
				var acc := Vector3.ZERO
				var m := 0
				for e in edges:
					var a: float = vals[e[0]]
					var b: float = vals[e[1]]
					if (a < 0.0) != (b < 0.0):
						var t := a / (a - b)
						acc += Vector3(corners[e[0]]).lerp(Vector3(corners[e[1]]), t)
						m += 1
				var lp := box.position + (Vector3(i, j, k) + acc / m) * cell
				var ev := eval(lp, prims)
				# 법선 = 거리장 기울기
				var hh := cell * 0.5
				var nrm := Vector3(
					eval(lp + Vector3(hh, 0, 0), prims)[0] - eval(lp - Vector3(hh, 0, 0), prims)[0],
					eval(lp + Vector3(0, hh, 0), prims)[0] - eval(lp - Vector3(0, hh, 0), prims)[0],
					eval(lp + Vector3(0, 0, hh), prims)[0] - eval(lp - Vector3(0, 0, hh), prims)[0]).normalized()
				surf.v.append(lp)
				surf.n.append(nrm)
				var col: Color = ev[1]
				col.a = 1.0
				surf.c.append(col)
				surf.u2.append(Vector2.ZERO)
				cell_v[Vector3i(i, j, k)] = base + count
				count += 1
	# 부호가 바뀌는 격자 모서리마다 둘레 4칸의 정점으로 사각형
	var axes := [[Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)], [Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0)], [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 1, 0)]]
	for k in nz:
		for j in ny:
			for i in nx:
				var p0 := Vector3i(i, j, k)
				var a0 := f[i + nx * (j + ny * k)]
				for ax in axes:
					var d: Vector3i = ax[0]
					var u: Vector3i = ax[1]
					var w: Vector3i = ax[2]
					var p1 := p0 + d
					if p1.x >= nx or p1.y >= ny or p1.z >= nz:
						continue
					var a1 := f[p1.x + nx * (p1.y + ny * p1.z)]
					if (a0 < 0.0) == (a1 < 0.0):
						continue
					var q := [p0 - u - w, p0 - w, p0, p0 - u]
					var ids := []
					for c in q:
						if not cell_v.has(c):
							ids = []
							break
						ids.append(cell_v[c])
					if ids.is_empty():
						continue
					if a0 >= 0.0:
						surf.i.append_array([ids[0], ids[1], ids[2], ids[0], ids[2], ids[3]])
					else:
						surf.i.append_array([ids[0], ids[2], ids[1], ids[0], ids[3], ids[2]])
