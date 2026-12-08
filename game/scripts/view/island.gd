# 떠 있는 섬 + 섹터별 소품 + 구름 + 떠다니는 카드
class_name Island
extends RefCounted

const BOARD_HALF_W := 6.0 # 보드 매트(x ±5.0) + 소품 크기(반지름 최대 ~0.8) 만큼 띄움
const BOARD_BACK := -5.5    # 매트 뒤쪽 끝 -4.5
const BOARD_FRONT := 6.9    # 매트 앞쪽 끝 5.9

static func _clear(x: float, z: float) -> bool:
	# 보드·벤치 매트와 그 둘레는 비운다(바위·선인장이 매트 모서리를 파고들던 문제)
	if z < BOARD_BACK and absf(x) < 3.2:
		return false # 정중앙 뒤쪽: 타이틀 로고 바로 뒤(나무가 로고에 겹쳐 보이던 자리), 게임에선 상단 라운드 바 뒤
	return absf(x) > BOARD_HALF_W or z < BOARD_BACK or z > BOARD_FRONT

static func build(sector: String, radius := 9.0, with_board_area := true, seed := 7) -> Node3D:
	var info: Dictionary = Defs.SECTOR_INFO[sector]
	var b := Chibi.new()
	var p := b.begin("Island")
	var ground: String = info.ground
	var rim := Color.html(ground).darkened(0.18).to_html(false)
	# 섬 본체
	b.part(p, "cyl:48", ground, {"pos": Vector3(0, -0.3, 0), "scale": Vector3(radius, 0.6, radius)})
	b.part(p, "cyl:48", rim, {"pos": Vector3(0, -0.75, 0), "scale": Vector3(radius * 0.97, 0.35, radius * 0.97), "outline": false})
	b.part(p, "cone:24", "#b89a7a", {"pos": Vector3(0, -2.6, 0), "rot": Vector3(PI, 0, 0), "scale": Vector3(radius * 0.92, 3.4, radius * 0.92)})
	b.part(p, "cone:10", "#9f8366", {"pos": Vector3(radius * 0.35, -3.2, radius * 0.2), "rot": Vector3(PI, 0, 0), "scale": Vector3(2.2, 3.0, 2.2), "outline": false})
	if with_board_area:
		# 보드 매트: 전장 + 대기석 단상을 함께 감싸는 둥근 사각 판(테두리 한 단 아래로)
		var plate: String = Defs.board_palette(sector).plate
		_round_rect(b, p, Rect2(-4.85, -4.35, 9.7, 10.1), 0.75, 0.03, 0.06, plate)
		_round_rect(b, p, Rect2(-5.0, -4.5, 10.0, 10.4), 0.85, -0.02, 0.06, Color.html(plate).darkened(0.16).to_html(false))
	var rng := Rng.new(seed)
	var placed := 0
	var tries := 0
	while placed < 34 and tries < 400:
		tries += 1
		var a := rng.next() * TAU
		var d := radius * (0.55 + rng.next() * 0.4)
		var x := cos(a) * d
		var z := sin(a) * d
		if with_board_area and not _clear(x, z):
			continue
		if not with_board_area and radius > 5.0 and z < -4.0 and absf(x) < 3.2:
			continue # 타이틀: 로고 바로 뒤 지평선에 나무가 솟아 로고와 겹치던 자리

		_prop(b, p, sector, Vector3(x, 0, z), rng)
		placed += 1
	var node := b.finish(0.03)
	return node

## 둥근 모서리 사각 판 (x-z 평면). r = 모서리 반지름, y = 윗면 높이 중심, h = 두께
static func _round_rect(b: Chibi, p: Chibi.P, rc: Rect2, r: float, y: float, h: float, col: String) -> void:
	var c := rc.get_center()
	b.part(p, "box", col, {"pos": Vector3(c.x, y, c.y), "scale": Vector3(rc.size.x - r * 2, h, rc.size.y), "outline": false})
	b.part(p, "box", col, {"pos": Vector3(c.x, y, c.y), "scale": Vector3(rc.size.x, h, rc.size.y - r * 2), "outline": false})
	for k: Vector2 in [Vector2(rc.position.x + r, rc.position.y + r), Vector2(rc.end.x - r, rc.position.y + r), Vector2(rc.position.x + r, rc.end.y - r), Vector2(rc.end.x - r, rc.end.y - r)]:
		b.part(p, "cyl:20", col, {"pos": Vector3(k.x, y, k.y), "scale": Vector3(r, h, r), "outline": false})

static func _prop(b: Chibi, p: Chibi.P, sector: String, at: Vector3, rng: Rng) -> void:
	var k := rng.next()
	var s := 0.7 + rng.next() * 0.6
	match sector:
		"meadow", "forest":
			if k < 0.45:
				var leaf := "#84c873" if sector == "meadow" else "#4f9a5a"
				b.part(p, "cyl:8", "#a8784a", {"pos": at + Vector3(0, 0.45 * s, 0), "scale": Vector3(0.13 * s, 0.9 * s, 0.13 * s)})
				b.part(p, "sphere:10", leaf, {"pos": at + Vector3(0, 1.15 * s, 0), "scale": Vector3(0.62 * s, 0.55 * s, 0.62 * s)})
				b.part(p, "sphere:10", Color.html(leaf).lightened(0.15).to_html(false), {"pos": at + Vector3(0.25 * s, 1.45 * s, 0.1 * s), "scale": 0.36 * s})
			elif k < 0.7:
				b.part(p, "cyl:8", "#fff4e0", {"pos": at + Vector3(0, 0.12 * s, 0), "scale": Vector3(0.06 * s, 0.24 * s, 0.06 * s)})
				b.part(p, "sphere:10", "#ff6b7a" if rng.next() < 0.6 else "#ffb85a", {"pos": at + Vector3(0, 0.27 * s, 0), "scale": Vector3(0.2 * s, 0.11 * s, 0.2 * s)})
			elif k < 0.85:
				b.part(p, "sphere:8", "#b9b4c9", {"pos": at + Vector3(0, 0.12 * s, 0), "rot": Vector3(0, k * 9, 0), "scale": Vector3(0.45 * s, 0.28 * s, 0.35 * s)})
			else:
				for i in 3:
					var c: String = ["#ff9bb5", "#ffd35c", "#c4a8ff"][i]
					var o := Vector3(i * 0.15 - 0.15, 0, (i % 2) * 0.12)
					b.part(p, "cyl:5", "#6fbf5a", {"pos": at + o + Vector3(0, 0.15, 0), "scale": Vector3(0.015, 0.3, 0.015), "outline": false})
					b.part(p, "sphere:8", c, {"pos": at + o + Vector3(0, 0.32, 0), "scale": 0.07})
		"desert":
			if k < 0.4:
				b.part(p, "capsule", "#6fbf6a", {"pos": at + Vector3(0, 0.55 * s, 0), "scale": Vector3(0.16 * s, 0.2 * s, 0.16 * s)})
				b.part(p, "capsule", "#6fbf6a", {"pos": at + Vector3(0.22 * s, 0.6 * s, 0), "rot": Vector3(0, 0, -0.6), "scale": Vector3(0.09 * s, 0.1 * s, 0.09 * s)})
				b.part(p, "sphere:8", "#ff9bb5", {"pos": at + Vector3(0, 1.08 * s, 0), "scale": 0.08 * s})
			elif k < 0.75:
				b.part(p, "cone:5", "#e8b86a", {"pos": at + Vector3(0, 0.3 * s, 0), "rot": Vector3(0, k * 7, 0), "scale": Vector3(0.6 * s, 0.6 * s, 0.6 * s)})
			else:
				b.part(p, "box", "#f0d29a", {"pos": at + Vector3(0, 0.25 * s, 0), "rot": Vector3(0, k * 5, 0.1), "scale": Vector3(0.5 * s, 0.5 * s, 0.5 * s)})
		"cave":
			if k < 0.6:
				var c := "#c4a8ff" if rng.next() < 0.5 else "#9fe8ff"
				b.part(p, "octa", c, {"pos": at + Vector3(0, 0.45 * s, 0), "rot": Vector3(0.2, k * 6, 0.15), "scale": Vector3(0.22 * s, 0.6 * s, 0.22 * s), "emissive": true})
				b.part(p, "octa", c, {"pos": at + Vector3(0.25 * s, 0.25 * s, 0.1), "rot": Vector3(0.5, k * 3, -0.4), "scale": Vector3(0.12 * s, 0.32 * s, 0.12 * s), "emissive": true})
			else:
				b.part(p, "sphere:8", "#8a80b0", {"pos": at + Vector3(0, 0.2 * s, 0), "scale": Vector3(0.5 * s, 0.35 * s, 0.4 * s)})
		"swamp":
			if k < 0.4:
				b.part(p, "cyl:16", "#5aa8b0", {"pos": at + Vector3(0, 0.01, 0), "scale": Vector3(0.7 * s, 0.03, 0.55 * s), "outline": false})
				b.part(p, "cyl:10", "#7ccf7a", {"pos": at + Vector3(0.1, 0.05, 0), "scale": Vector3(0.22 * s, 0.03, 0.22 * s)})
				b.part(p, "sphere:8", "#ff9bc8", {"pos": at + Vector3(0.1, 0.12, 0), "scale": 0.07 * s})
			elif k < 0.75:
				for i in 4:
					b.part(p, "cyl:5", "#7a9a4a", {"pos": at + Vector3(i * 0.08 - 0.12, 0.3 * s, (i % 2) * 0.06), "rot": Vector3(0, 0, (i - 1.5) * 0.12), "scale": Vector3(0.025, 0.6 * s, 0.025), "outline": false})
				b.part(p, "capsule", "#8a5a3a", {"pos": at + Vector3(0.04, 0.55 * s, 0), "scale": Vector3(0.04, 0.05, 0.04)})
			else:
				b.part(p, "cyl:8", "#6a5a4a", {"pos": at + Vector3(0, 0.5 * s, 0), "scale": Vector3(0.14 * s, 1.0 * s, 0.14 * s)})
				b.part(p, "sphere:10", "#4f8a6a", {"pos": at + Vector3(0, 1.1 * s, 0), "scale": Vector3(0.7 * s, 0.32 * s, 0.7 * s)})

## 구름 덩어리
static func clouds(n := 8, r := 13.0, y := -1.5, seed := 3) -> Node3D:
	var b := Chibi.new()
	var p := b.begin("Clouds")
	var rng := Rng.new(seed)
	for i in n:
		var a := i / float(n) * TAU + rng.next() * 0.4
		var c := Vector3(cos(a) * r, y + rng.next() * 2.0, sin(a) * r)
		for k in 4:
			b.part(p, "sphere:10", "#ffffff", {"pos": c + Vector3((k - 1.5) * 0.7, rng.next() * 0.3, rng.next() * 0.4), "scale": 0.6 + rng.next() * 0.4, "outline": false})
	return b.finish(0.0, false)
