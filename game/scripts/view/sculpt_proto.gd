# 조각형 시안 캐릭터 4종 (Sculpt 표면 + Chibi 얼굴·소품)
class_name SculptProto
extends RefCounted

static func E(c: Vector3, r: Vector3, col: Color, k := 0.0) -> Dictionary:
	return {"t": "ell", "c": c, "r": r, "col": col, "k": k}

static func C(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, k := 0.0) -> Dictionary:
	return {"t": "cone", "a": a, "b": b, "ra": ra, "rb": rb, "col": col, "k": k}

static func mirror(list: Array, f: Callable) -> void:
	for sx in [-1.0, 1.0]:
		list.append(f.call(sx))

static func build(id: String) -> Node3D:
	var spec: Dictionary = Defs.unit(id).model.duplicate()
	var skin := Color.html(spec.skin)
	var acc := Color.html(spec.accent)
	var cream := Color("#fff6e0")
	var prims: Array = []
	var head_c := Vector3(0, 0.66, 0.02)
	var face_r := 0.28
	var face_y := -0.03
	var face_z := 0.05
	var height := 1.0
	var b := Chibi.new()
	var rp := b.begin("Chibi")
	var body := b.group(rp, "Body")
	match id:
		"goblin", "orc_kid":
			var orc := id == "orc_kid"
			var bw := 0.22 if orc else 0.19
			prims.append(E(Vector3(0, 0.3, 0), Vector3(bw, 0.21, bw * 0.9), skin))
			prims.append(E(head_c, Vector3(0.3, 0.25, 0.26) if orc else Vector3(0.29, 0.25, 0.26), skin, 0.06))
			mirror(prims, func(sx): return E(Vector3(sx * 0.13, 0.58, 0.13), Vector3(0.1, 0.075, 0.09), skin, 0.05)) # 볼살
			if orc:
				prims.append(E(Vector3(0, 0.55, 0.12), Vector3(0.18, 0.09, 0.14), skin, 0.08)) # 아래턱
				mirror(prims, func(sx): return E(Vector3(sx * 0.27, 0.76, -0.02), Vector3(0.08, 0.08, 0.05), skin, 0.05))
			else:
				mirror(prims, func(sx): return C(Vector3(sx * 0.24, 0.71, -0.01), Vector3(sx * 0.52, 0.82, -0.07), 0.075, 0.012, skin, 0.05))
				prims.append(E(Vector3(0, 0.62, 0.27), Vector3(0.045, 0.035, 0.035), skin, 0.03)) # 코
			mirror(prims, func(sx): return C(Vector3(sx * (bw - 0.03), 0.38, 0.02), Vector3(sx * (bw + 0.07), 0.22, 0.06), 0.065 if orc else 0.058, 0.06 if orc else 0.052, skin, 0.06))
			mirror(prims, func(sx): return E(Vector3(sx * 0.1, 0.06, 0.04), Vector3(0.085, 0.065, 0.11), acc, 0.04))
			prims.append({"t": "below", "y": 0.2, "col": acc})
			prims.append({"t": "paint", "c": Vector3(0, 0.3, 0.2), "r": 0.1, "col": cream.lerp(skin, 0.25), "soft": 0.006})
			height = 0.98
		"slime":
			prims.append(E(Vector3(0, 0.3, 0), Vector3(0.42, 0.31, 0.38), skin))
			mirror(prims, func(sx): return E(Vector3(sx * 0.27, 0.07, 0.17), Vector3(0.16, 0.08, 0.15), skin, 0.12))
			prims.append(C(Vector3(0, 0.55, -0.02), Vector3(0.07, 0.76, -0.06), 0.09, 0.025, skin, 0.1))
			prims.append({"t": "paint", "c": Vector3(-0.17, 0.5, 0.25), "r": 0.06, "col": Color("#e8f7ff"), "soft": 0.03})
			head_c = Vector3(0, 0.3, 0)
			face_r = 0.4
			face_y = 0.0
			face_z = 0.03
			height = 0.8
		"skink":
			prims.append(E(Vector3(0, 0.3, 0), Vector3(0.18, 0.21, 0.17), skin))
			prims.append(E(head_c, Vector3(0.27, 0.23, 0.25), skin, 0.06))
			prims.append(E(Vector3(0, 0.6, 0.18), Vector3(0.17, 0.1, 0.15), skin, 0.09)) # 주둥이
			prims.append(C(Vector3(0, 0.2, -0.12), Vector3(0.08, 0.08, -0.5), 0.11, 0.02, skin, 0.08)) # 꼬리
			for i in 3: # 등 지느러미
				prims.append(C(Vector3(0, 0.86 - i * 0.12, -0.12 - i * 0.07), Vector3(0, 0.95 - i * 0.14, -0.2 - i * 0.07), 0.04, 0.01, acc, 0.03))
			mirror(prims, func(sx): return C(Vector3(sx * 0.15, 0.38, 0.02), Vector3(sx * 0.24, 0.22, 0.06), 0.056, 0.05, skin, 0.06))
			mirror(prims, func(sx): return E(Vector3(sx * 0.09, 0.06, 0.05), Vector3(0.085, 0.06, 0.12), skin, 0.06))
			prims.append({"t": "paint", "c": Vector3(0, 0.3, 0.2), "r": 0.1, "col": Color("#ffe6bf").lerp(skin, 0.2), "soft": 0.006})
			prims.append({"t": "below", "y": 0.22, "col": acc})
			face_z = 0.06
			height = 1.0
	Sculpt.add_to(b._surf(body.g), prims)
	var head := b.group(body, "Head", head_c)
	b.face(head, spec, face_r, face_y, face_z)
	if spec.get("tusks", false):
		for sx in [-1.0, 1.0]:
			b.part(head, "cone:6", "#fffbe8", {"pos": Vector3(sx * 0.07, -0.13, 0.25), "rot": Vector3(0.2, 0, sx * 0.15), "scale": Vector3(0.022, 0.06, 0.022)})
	if spec.has("weapon"):
		var hand := b.group(body, "ArmR", Vector3(0.26, 0.25, 0.07))
		b.weapon(hand, spec.weapon)
	var n := b.finish(0.016)
	n.set_meta("height", height)
	return n
