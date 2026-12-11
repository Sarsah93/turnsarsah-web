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
	var ground: String = _season_ground(sector, info.ground)
	var rim := Color.html(ground).darkened(0.18).to_html(false)
	# 섬 본체
	b.part(p, "cyl:48", ground, {"pos": Vector3(0, -0.3, 0), "scale": Vector3(radius, 0.6, radius)})
	b.part(p, "cyl:48", rim, {"pos": Vector3(0, -0.75, 0), "scale": Vector3(radius * 0.97, 0.35, radius * 0.97), "outline": false})
	var lava := sector == "lava"
	b.part(p, "cone:24", "#7a5650" if lava else "#b89a7a", {"pos": Vector3(0, -2.6, 0), "rot": Vector3(PI, 0, 0), "scale": Vector3(radius * 0.92, 3.4, radius * 0.92)})
	b.part(p, "cone:10", "#5e403c" if lava else "#9f8366", {"pos": Vector3(radius * 0.35, -3.2, radius * 0.2), "rot": Vector3(PI, 0, 0), "scale": Vector3(2.2, 3.0, 2.2), "outline": false})
	if lava: # 섬 아랫면으로 흘러내리는 용암 줄기(빛나는 가는 원뿔)
		for i in 6:
			var a := i * TAU / 6.0 + 0.4
			b.part(p, "cone:8", "#ff8a3a", {"pos": Vector3(cos(a) * radius * 0.86, -1.25, sin(a) * radius * 0.86), "rot": Vector3(PI, 0, 0), "scale": Vector3(0.22, 1.1 + (i % 3) * 0.35, 0.22), "emissive": true, "outline": false})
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
	var ev := Seasonal.event()
	var sea := Seasonal.season()
	# 기념일: 들판·숲이 아닌 땅도 소품 일부를 기념일 소품으로
	if ev != "" and not sector in ["meadow", "forest"] and fmod(k * 7.0, 1.0) < 0.3:
		_event_prop(b, p, sector, at, s, rng, ev)
		return
	match sector:
		"meadow", "forest":
			if k < 0.45:
				_tree(b, p, sector, at, s, rng)
			elif k < 0.7: # 버섯 자리: 겨울엔 눈사람, 기념일엔 그날의 소품
				if ev != "":
					_event_prop(b, p, sector, at, s, rng, ev, true)
				elif sea == "winter":
					_snowman(b, p, at, s)
				else:
					b.part(p, "cyl:8", "#fff4e0", {"pos": at + Vector3(0, 0.12 * s, 0), "scale": Vector3(0.06 * s, 0.24 * s, 0.06 * s)})
					b.part(p, "sphere:10", "#ff6b7a" if rng.next() < 0.6 else "#ffb85a", {"pos": at + Vector3(0, 0.27 * s, 0), "scale": Vector3(0.2 * s, 0.11 * s, 0.2 * s)})
			elif k < 0.85:
				b.part(p, "sphere:8", "#b9b4c9", {"pos": at + Vector3(0, 0.12 * s, 0), "rot": Vector3(0, k * 9, 0), "scale": Vector3(0.45 * s, 0.28 * s, 0.35 * s)})
				if sea == "winter": # 눈 모자
					b.part(p, "sphere:8", "#ffffff", {"pos": at + Vector3(0, 0.33 * s, 0), "rot": Vector3(0, k * 9, 0), "scale": Vector3(0.36 * s, 0.09 * s, 0.28 * s), "outline": false})
			elif ev != "":
				_event_prop(b, p, sector, at, s * 0.8, rng, ev, false)
			elif sea == "winter": # 꽃 대신 눈 더미
				b.part(p, "sphere:8", "#ffffff", {"pos": at + Vector3(0, 0.05, 0), "scale": Vector3(0.38 * s, 0.14 * s, 0.32 * s)})
				b.part(p, "sphere:8", "#f2f6ff", {"pos": at + Vector3(0.2 * s, 0.04, 0.1), "scale": Vector3(0.2 * s, 0.1 * s, 0.18 * s), "outline": false})
			elif sea == "autumn": # 꽃 대신 낙엽 더미
				for i in 4:
					var lc: String = ["#ff9a3d", "#e8603a", "#ffc94d", "#d9773a"][i]
					b.part(p, "sphere:6", lc, {"pos": at + Vector3((i % 2) * 0.18 - 0.09, 0.04 + i * 0.015, (i / 2) * 0.14 - 0.07), "rot": Vector3(0.3, i * 1.3, 0), "scale": Vector3(0.13 * s, 0.03, 0.09 * s), "outline": false})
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
				b.part(p, "cyl:16", "#bfe3f0" if sea == "winter" else "#5aa8b0", {"pos": at + Vector3(0, 0.01, 0), "scale": Vector3(0.7 * s, 0.03, 0.55 * s), "outline": false})
				b.part(p, "cyl:10", "#7ccf7a", {"pos": at + Vector3(0.1, 0.05, 0), "scale": Vector3(0.22 * s, 0.03, 0.22 * s)})
				b.part(p, "sphere:8", "#ff9bc8", {"pos": at + Vector3(0.1, 0.12, 0), "scale": 0.07 * s})
			elif k < 0.75:
				for i in 4:
					b.part(p, "cyl:5", "#7a9a4a", {"pos": at + Vector3(i * 0.08 - 0.12, 0.3 * s, (i % 2) * 0.06), "rot": Vector3(0, 0, (i - 1.5) * 0.12), "scale": Vector3(0.025, 0.6 * s, 0.025), "outline": false})
				b.part(p, "capsule", "#8a5a3a", {"pos": at + Vector3(0.04, 0.55 * s, 0), "scale": Vector3(0.04, 0.05, 0.04)})
			else:
				b.part(p, "cyl:8", "#6a5a4a", {"pos": at + Vector3(0, 0.5 * s, 0), "scale": Vector3(0.14 * s, 1.0 * s, 0.14 * s)})
				b.part(p, "sphere:10", "#4f8a6a", {"pos": at + Vector3(0, 1.1 * s, 0), "scale": Vector3(0.7 * s, 0.32 * s, 0.7 * s)})
				if sea == "winter":
					b.part(p, "sphere:10", "#ffffff", {"pos": at + Vector3(0, 1.3 * s, 0), "scale": Vector3(0.55 * s, 0.14 * s, 0.55 * s), "outline": false})

		"lava":
			_lava_prop(b, p, at, s, k, rng)

## 잿불 대장간 섬(S3): 용암 웅덩이 · 흑요석 첨탑 · 대장간 굴뚝 · 숯나무 · 칩 더미
static func _lava_prop(b: Chibi, p: Chibi.P, at: Vector3, s: float, k: float, rng: Rng) -> void:
	if k < 0.24: # 용암 웅덩이: 어두운 테두리 + 빛나는 수면 + 기포
		b.part(p, "cyl:16", "#5a3a36", {"pos": at + Vector3(0, 0.02, 0), "scale": Vector3(0.78 * s, 0.05, 0.62 * s), "outline": false})
		b.part(p, "cyl:16", "#ff7a2e", {"pos": at + Vector3(0, 0.05, 0), "scale": Vector3(0.64 * s, 0.03, 0.5 * s), "emissive": true, "outline": false})
		b.part(p, "cyl:12", "#ffd36a", {"pos": at + Vector3(0.08 * s, 0.07, -0.04 * s), "scale": Vector3(0.3 * s, 0.02, 0.22 * s), "emissive": true, "outline": false})
		for i in 2:
			b.part(p, "sphere:8", "#ffb347", {"pos": at + Vector3((i - 0.5) * 0.3 * s, 0.1, (i - 0.5) * 0.12 * s), "scale": 0.06 * s, "emissive": true, "outline": false})
	elif k < 0.46: # 흑요석 첨탑 + 빛나는 금
		var r := k * 9.0
		b.part(p, "cone:5", "#4a3a4a", {"pos": at + Vector3(0, 0.45 * s, 0), "rot": Vector3(0.08, r, 0.06), "scale": Vector3(0.34 * s, 0.9 * s, 0.34 * s)})
		b.part(p, "cone:5", "#5c4a5c", {"pos": at + Vector3(0.26 * s, 0.24 * s, 0.08 * s), "rot": Vector3(-0.1, r + 1.0, -0.25), "scale": Vector3(0.2 * s, 0.48 * s, 0.2 * s)})
		b.part(p, "box", "#ff8a3a", {"pos": at + Vector3(0, 0.36 * s, 0.11 * s), "rot": Vector3(0, r, 0.3), "scale": Vector3(0.035, 0.32 * s, 0.02), "emissive": true, "outline": false})
	elif k < 0.62: # 대장간 굴뚝 + 연기
		b.part(p, "box", "#9a7468", {"pos": at + Vector3(0, 0.22 * s, 0), "rot": Vector3(0, k * 6.0, 0), "scale": Vector3(0.5 * s, 0.44 * s, 0.42 * s)})
		b.part(p, "box", "#ff9a4a", {"pos": at + Vector3(0, 0.16 * s, 0), "rot": Vector3(0, k * 6.0, 0), "scale": Vector3(0.2 * s, 0.16 * s, 0.44 * s), "emissive": true, "outline": false})
		b.part(p, "cyl:10", "#7a5a52", {"pos": at + Vector3(0.1 * s, 0.7 * s, 0), "scale": Vector3(0.1 * s, 0.6 * s, 0.1 * s)})
		for i in 3:
			b.part(p, "sphere:8", ["#b8aab0", "#cfc4c8", "#e4dcdf"][i], {"pos": at + Vector3(0.1 * s + i * 0.08, (1.1 + i * 0.22) * s, -i * 0.05), "scale": (0.14 + i * 0.05) * s, "outline": false})
	elif k < 0.8: # 숯나무: 검은 줄기 + 빛나는 잔불 끝
		b.part(p, "cyl:6", "#3e302e", {"pos": at + Vector3(0, 0.45 * s, 0), "rot": Vector3(0, 0, 0.08), "scale": Vector3(0.08 * s, 0.9 * s, 0.08 * s)})
		b.part(p, "cyl:5", "#3e302e", {"pos": at + Vector3(0.16 * s, 0.72 * s, 0), "rot": Vector3(0, 0, -0.8), "scale": Vector3(0.045 * s, 0.4 * s, 0.045 * s)})
		b.part(p, "cyl:5", "#3e302e", {"pos": at + Vector3(-0.13 * s, 0.62 * s, 0.03), "rot": Vector3(0.2, 0, 0.9), "scale": Vector3(0.04 * s, 0.32 * s, 0.04 * s)})
		b.part(p, "sphere:6", "#ff8a3a", {"pos": at + Vector3(0, 0.92 * s, 0), "scale": 0.07 * s, "emissive": true, "outline": false})
		b.part(p, "sphere:6", "#ffb347", {"pos": at + Vector3(0.3 * s, 0.86 * s, 0), "scale": 0.05 * s, "emissive": true, "outline": false})
	elif k < 0.9: # 조폐 칩 더미 (금빛 동전 기둥)
		for i in 3:
			var o := Vector3((i - 1) * 0.2 * s, 0, (i % 2) * 0.12 * s)
			var n := 2 + (i + int(k * 10.0)) % 3
			for j in n:
				b.part(p, "cyl:14", "#ffc94d" if j % 2 == 0 else "#f0b23a", {"pos": at + o + Vector3(0, 0.03 + j * 0.055, 0), "scale": Vector3(0.12 * s, 0.05, 0.12 * s), "outline": j == n - 1})
	else: # 현무암 바위 + 잿빛 이끼
		b.part(p, "sphere:7", "#6a5258", {"pos": at + Vector3(0, 0.16 * s, 0), "rot": Vector3(0, k * 9.0, 0), "scale": Vector3(0.46 * s, 0.3 * s, 0.38 * s)})
		b.part(p, "sphere:6", "#8a7a7e", {"pos": at + Vector3(0, 0.36 * s, 0), "rot": Vector3(0, k * 9.0, 0), "scale": Vector3(0.3 * s, 0.08 * s, 0.24 * s), "outline": false})

# ───────────────────────── 계절 · 기념일 ─────────────────────────
## 겨울엔 들판·숲·늪이 눈에 덮이고, 가을엔 들판이 살짝 누렇게
static func _season_ground(sector: String, ground: String) -> String:
	match Seasonal.season():
		"winter":
			if sector in ["meadow", "forest", "swamp"]:
				return "#eef4fb"
			if sector == "desert":
				return Color.html(ground).lerp(Color("#fff8ee"), 0.35).to_html(false)
		"autumn":
			if sector in ["meadow", "forest"]:
				return Color.html(ground).lerp(Color("#e6c27a"), 0.4).to_html(false)
	return ground

## 나무: 봄 꽃나무 · 가을 단풍 · 겨울 눈 덮인 나무 · 크리스마스엔 전나무
static func _tree(b: Chibi, p: Chibi.P, sector: String, at: Vector3, s: float, rng: Rng) -> void:
	var sea := Seasonal.season()
	if Seasonal.event() == "christmas":
		_fir(b, p, at, s, rng, true)
		return
	var leaf := "#84c873" if sector == "meadow" else "#4f9a5a"
	match sea:
		"spring": leaf = ["#ffc4dc", "#ffd6e6", "#ffb3cf"][rng.randi_below(3)]
		"autumn": leaf = ["#f0a040", "#e8703a", "#f4c04a", "#d9603a"][rng.randi_below(4)]
		"winter": leaf = "#7fae86" if sector == "meadow" else "#5f9270"
	b.part(p, "cyl:8", "#a8784a", {"pos": at + Vector3(0, 0.45 * s, 0), "scale": Vector3(0.13 * s, 0.9 * s, 0.13 * s)})
	b.part(p, "sphere:10", leaf, {"pos": at + Vector3(0, 1.15 * s, 0), "scale": Vector3(0.62 * s, 0.55 * s, 0.62 * s)})
	b.part(p, "sphere:10", Color.html(leaf).lightened(0.15).to_html(false), {"pos": at + Vector3(0.25 * s, 1.45 * s, 0.1 * s), "scale": 0.36 * s})
	if sea == "winter": # 위에 쌓인 눈
		b.part(p, "sphere:10", "#ffffff", {"pos": at + Vector3(0, 1.48 * s, 0), "scale": Vector3(0.5 * s, 0.2 * s, 0.5 * s), "outline": false})
		b.part(p, "sphere:8", "#ffffff", {"pos": at + Vector3(0.25 * s, 1.72 * s, 0.1 * s), "scale": Vector3(0.28 * s, 0.1 * s, 0.28 * s), "outline": false})

## 눈 쌓인 전나무 (장식 = 크리스마스 방울)
static func _fir(b: Chibi, p: Chibi.P, at: Vector3, s: float, rng: Rng, deco: bool) -> void:
	b.part(p, "cyl:8", "#8a5a3a", {"pos": at + Vector3(0, 0.25 * s, 0), "scale": Vector3(0.12 * s, 0.5 * s, 0.12 * s)})
	for i in 3:
		var y := (0.75 + i * 0.45) * s
		var w := (0.62 - i * 0.15) * s
		b.part(p, "cone:10", "#3f8f5a", {"pos": at + Vector3(0, y, 0), "scale": Vector3(w, 0.7 * s, w)})
		b.part(p, "cone:10", "#ffffff", {"pos": at + Vector3(0, y + 0.2 * s, 0), "scale": Vector3(w * 0.55, 0.32 * s, w * 0.55), "outline": false})
	if deco:
		for i in 4:
			var a := i * 1.7 + rng.next()
			var h := 0.6 + rng.next() * 0.8
			var r := (0.55 - h * 0.28) * s
			b.part(p, "sphere:8", ["#ff5f6d", "#ffd35c", "#5ac8e0", "#c4a8ff"][i], {"pos": at + Vector3(cos(a) * r, h * s, sin(a) * r), "scale": 0.06 * s, "emissive": true, "outline": false})
		b.part(p, "octa", "#ffd35c", {"pos": at + Vector3(0, 1.95 * s, 0), "scale": Vector3(0.1 * s, 0.13 * s, 0.05 * s), "emissive": true})

static func _snowman(b: Chibi, p: Chibi.P, at: Vector3, s: float) -> void:
	b.part(p, "sphere:12", "#ffffff", {"pos": at + Vector3(0, 0.2 * s, 0), "scale": 0.22 * s})
	b.part(p, "sphere:12", "#ffffff", {"pos": at + Vector3(0, 0.52 * s, 0), "scale": 0.15 * s})
	b.part(p, "torus", "#ff5f6d", {"pos": at + Vector3(0, 0.4 * s, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(0.13 * s, 0.13 * s, 0.4 * s), "outline": false})
	b.part(p, "cone:6", "#ff9a3d", {"pos": at + Vector3(0, 0.52 * s, 0.17 * s), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(0.03 * s, 0.1 * s, 0.03 * s), "outline": false})
	for sx in [-1.0, 1.0]:
		b.part(p, "sphere:6", "#2a2340", {"pos": at + Vector3(sx * 0.05 * s, 0.57 * s, 0.13 * s), "scale": 0.022 * s, "outline": false})
	b.part(p, "cyl:10", "#2a2340", {"pos": at + Vector3(0, 0.66 * s, 0), "scale": Vector3(0.15 * s, 0.02 * s, 0.15 * s)})
	b.part(p, "cyl:10", "#2a2340", {"pos": at + Vector3(0, 0.74 * s, 0), "scale": Vector3(0.09 * s, 0.14 * s, 0.09 * s)})

static func _pumpkin(b: Chibi, p: Chibi.P, at: Vector3, s: float, glow := true) -> void:
	for i in 4: # 골 진 호박
		var a := i * PI / 4
		b.part(p, "sphere:12", "#ff8a2a" if i % 2 == 0 else "#f47a1e", {"pos": at + Vector3(0, 0.2 * s, 0), "rot": Vector3(0, a, 0), "scale": Vector3(0.3 * s, 0.22 * s, 0.17 * s)})
	b.part(p, "cyl:6", "#5a8a3a", {"pos": at + Vector3(0, 0.44 * s, 0), "rot": Vector3(0.2, 0, 0.15), "scale": Vector3(0.035 * s, 0.1 * s, 0.035 * s)})
	if glow: # 웃는 얼굴(빛나는 눈·입)
		for sx in [-1.0, 1.0]:
			b.part(p, "cone:3", "#ffe066", {"pos": at + Vector3(sx * 0.09 * s, 0.25 * s, 0.27 * s), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(0.05 * s, 0.03 * s, 0.05 * s), "emissive": true, "outline": false})
		b.part(p, "box", "#ffe066", {"pos": at + Vector3(0, 0.14 * s, 0.27 * s), "rot": Vector3(0, 0, 0), "scale": Vector3(0.18 * s, 0.035 * s, 0.03 * s), "emissive": true, "outline": false})

static func _gift(b: Chibi, p: Chibi.P, at: Vector3, s: float, rng: Rng) -> void:
	var c: String = ["#ff5f6d", "#3fbf7f", "#5ac8e0", "#c4a8ff", "#ffd35c"][rng.randi_below(5)]
	var rib := "#ffd35c" if c != "#ffd35c" else "#ff5f6d"
	var rot := rng.next() * 1.5
	b.part(p, "box", c, {"pos": at + Vector3(0, 0.16 * s, 0), "rot": Vector3(0, rot, 0), "scale": Vector3(0.3 * s, 0.3 * s, 0.3 * s)})
	b.part(p, "box", rib, {"pos": at + Vector3(0, 0.16 * s, 0), "rot": Vector3(0, rot, 0), "scale": Vector3(0.32 * s, 0.31 * s, 0.06 * s), "outline": false})
	b.part(p, "box", rib, {"pos": at + Vector3(0, 0.16 * s, 0), "rot": Vector3(0, rot, 0), "scale": Vector3(0.06 * s, 0.31 * s, 0.32 * s), "outline": false})
	for sx in [-1.0, 1.0]:
		b.part(p, "sphere:8", rib, {"pos": at + Vector3(sx * 0.05 * s, 0.34 * s, 0), "rot": Vector3(0, rot, sx * 0.6), "scale": Vector3(0.06 * s, 0.035 * s, 0.04 * s)})

static func _heart(b: Chibi, p: Chibi.P, at: Vector3, s: float, col: String, y := 0.0) -> void:
	for sx in [-1.0, 1.0]:
		b.part(p, "sphere:10", col, {"pos": at + Vector3(sx * 0.07 * s, (0.3 + y) * s, 0), "scale": Vector3(0.1 * s, 0.1 * s, 0.07 * s)})
	b.part(p, "cone:8", col, {"pos": at + Vector3(0, (0.19 + y) * s, 0), "rot": Vector3(PI, 0, 0), "scale": Vector3(0.155 * s, 0.17 * s, 0.07 * s)})

static func _chocolate(b: Chibi, p: Chibi.P, at: Vector3, s: float, rng: Rng) -> void:
	var rot := rng.next() * 1.2
	b.part(p, "box", "#7a4a2e", {"pos": at + Vector3(0, 0.07 * s, 0), "rot": Vector3(0, rot, 0), "scale": Vector3(0.42 * s, 0.14 * s, 0.3 * s)})
	for i in 3: # 초콜릿 칸 홈
		b.part(p, "box", "#5e3620", {"pos": at + Vector3(0, 0.145 * s, 0), "rot": Vector3(0, rot + (PI / 2 if i == 2 else 0.0), 0), "scale": Vector3(0.43 * s if i < 2 else 0.31 * s, 0.01, 0.015), "outline": false})
	_heart(b, p, at + Vector3(0, 0.02, 0), s * 0.55, "#ff6b9a", 0.0)

static func _lollipop(b: Chibi, p: Chibi.P, at: Vector3, s: float, rng: Rng) -> void:
	var c: String = ["#ff8fb8", "#8fd8ff", "#b8f08a", "#ffd35c", "#c4a8ff"][rng.randi_below(5)]
	b.part(p, "cyl:6", "#fffaf0", {"pos": at + Vector3(0, 0.3 * s, 0), "scale": Vector3(0.02 * s, 0.6 * s, 0.02 * s)})
	b.part(p, "cyl:16", c, {"pos": at + Vector3(0, 0.68 * s, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(0.2 * s, 0.05 * s, 0.2 * s)})
	b.part(p, "torus", "#ffffff", {"pos": at + Vector3(0, 0.68 * s, 0.03 * s), "scale": Vector3(0.12 * s, 0.12 * s, 0.25 * s), "outline": false})
	b.part(p, "torus", "#ffffff", {"pos": at + Vector3(0, 0.68 * s, 0.03 * s), "scale": Vector3(0.05 * s, 0.05 * s, 0.25 * s), "outline": false})

static func _candy(b: Chibi, p: Chibi.P, at: Vector3, s: float, rng: Rng) -> void:
	var c: String = ["#ff8fb8", "#8fd8ff", "#b8f08a", "#ffd35c"][rng.randi_below(4)]
	var rot := rng.next() * PI
	b.part(p, "sphere:10", c, {"pos": at + Vector3(0, 0.1 * s, 0), "rot": Vector3(0, rot, 0), "scale": Vector3(0.14 * s, 0.1 * s, 0.1 * s)})
	for sx in [-1.0, 1.0]:
		var d: Vector3 = Vector3(cos(rot), 0, -sin(rot)) * sx
		b.part(p, "cone:4", Color.html(c).lightened(0.3).to_html(false), {"pos": at + Vector3(0, 0.1 * s, 0) + d * 0.18 * s, "rot": Vector3(0, rot, -sx * PI / 2), "scale": Vector3(0.08 * s, 0.1 * s, 0.08 * s)})

## 기념일 소품 하나. big = 버섯 자리(조금 큰 것), 아니면 꽃 자리(작은 것)
static func _event_prop(b: Chibi, p: Chibi.P, sector: String, at: Vector3, s: float, rng: Rng, ev: String, big := true) -> void:
	match ev:
		"christmas":
			if big and sector != "desert" and sector != "cave" and Seasonal.snowy():
				_snowman(b, p, at, s)
			else:
				_gift(b, p, at, s, rng)
		"halloween":
			_pumpkin(b, p, at, s * (1.0 if big else 0.7), big)
		"valentine":
			if big:
				_chocolate(b, p, at, s, rng)
			else:
				_heart(b, p, at, s, ["#ff5f6d", "#ff8fb8"][rng.randi_below(2)])
		"whiteday":
			if big:
				_lollipop(b, p, at, s, rng)
			else:
				_candy(b, p, at, s, rng)

## 타이틀 가운데 큰 장식: 크리스마스 트리 · 잭오랜턴 · 초콜릿 집 · 사탕 집
static func centerpiece(ev: String) -> Node3D:
	var b := Chibi.new()
	var p := b.begin("Centerpiece")
	var rng := Rng.new(99)
	match ev:
		"christmas":
			b.part(p, "cyl:10", "#8a5a3a", {"pos": Vector3(0, 0.3, 0), "scale": Vector3(0.22, 0.6, 0.22)})
			for i in 4:
				var y := 0.8 + i * 0.55
				var w := 1.15 - i * 0.24
				b.part(p, "cone:14", "#2f8a52", {"pos": Vector3(0, y, 0), "scale": Vector3(w, 0.95, w)})
				b.part(p, "cone:14", "#ffffff", {"pos": Vector3(0, y + 0.28, 0), "scale": Vector3(w * 0.5, 0.42, w * 0.5), "outline": false})
				b.part(p, "torus", "#ffd35c", {"pos": Vector3(0, y - 0.32, 0), "rot": Vector3(PI / 2, 0, 0), "scale": Vector3(w * 0.82, w * 0.82, 0.35), "outline": false, "emissive": true})
			for i in 22: # 방울
				var h := 0.55 + rng.next() * 2.0
				var r := maxf(0.15, 1.05 - (h - 0.4) * 0.42)
				var a := rng.next() * TAU
				b.part(p, "sphere:8", ["#ff5f6d", "#ffd35c", "#5ac8e0", "#c4a8ff", "#ffffff"][i % 5], {"pos": Vector3(cos(a) * r, h, sin(a) * r), "scale": 0.085, "emissive": true, "outline": false})
			b.part(p, "octa", "#ffd35c", {"pos": Vector3(0, 3.05, 0), "scale": Vector3(0.24, 0.32, 0.12), "emissive": true})
			b.part(p, "octa", "#fff3a0", {"pos": Vector3(0, 3.05, 0), "rot": Vector3(0, 0, PI / 4), "scale": Vector3(0.2, 0.26, 0.1), "emissive": true, "outline": false})
			for i in 5: # 선물 상자
				var a := -0.9 + i * 0.45 + PI * 0.5
				_gift(b, p, Vector3(cos(a) * 1.05, 0, sin(a) * 0.9), 1.25 + (i % 2) * 0.35, rng)
		"halloween":
			_pumpkin(b, p, Vector3.ZERO, 3.4)
			b.part(p, "cyl:16", "#5a3a8a", {"pos": Vector3(0, 1.52, 0), "scale": Vector3(0.62, 0.04, 0.62)}) # 마녀 모자
			b.part(p, "cone:12", "#5a3a8a", {"pos": Vector3(0.04, 2.0, 0), "rot": Vector3(0, 0, -0.12), "scale": Vector3(0.36, 0.9, 0.36)})
			b.part(p, "cyl:16", "#ffd35c", {"pos": Vector3(0, 1.62, 0), "scale": Vector3(0.37, 0.06, 0.37), "outline": false})
			for i in 3:
				var a := 1.9 + i * 0.6
				_pumpkin(b, p, Vector3(cos(a) * 1.3, 0, sin(a) * 0.9), 1.2)
		"valentine":
			b.part(p, "box", "#7a4a2e", {"pos": Vector3(0, 0.6, 0), "scale": Vector3(1.6, 1.2, 1.3)})
			for sx in [-1.0, 1.0]: # 지붕 + 분홍 설탕
				b.part(p, "box", "#5e3620", {"pos": Vector3(sx * 0.45, 1.5, 0), "rot": Vector3(0, 0, -sx * 0.62), "scale": Vector3(1.15, 0.14, 1.5)})
				b.part(p, "box", "#ffb3cf", {"pos": Vector3(sx * 0.5, 1.47, 0), "rot": Vector3(0, 0, -sx * 0.62), "scale": Vector3(1.05, 0.06, 1.56), "outline": false})
			b.part(p, "box", "#ffd6e6", {"pos": Vector3(0, 0.4, 0.66), "scale": Vector3(0.4, 0.8, 0.04)}) # 문
			_heart(b, p, Vector3(0, 0.62, 0.67), 1.5, "#ff5f6d")
			for sx in [-1.0, 1.0]:
				b.part(p, "box", "#fff1dc", {"pos": Vector3(sx * 0.52, 0.8, 0.66), "scale": Vector3(0.3, 0.3, 0.04)})
			b.part(p, "cyl:8", "#5e3620", {"pos": Vector3(0.45, 2.0, -0.2), "scale": Vector3(0.12, 0.5, 0.12)}) # 굴뚝
			for i in 4:
				var a := 1.8 + i * 0.5
				_heart(b, p, Vector3(cos(a) * 1.3, 0, sin(a) * 1.0), 1.6, ["#ff5f6d", "#ff8fb8"][i % 2])
		"whiteday":
			b.part(p, "box", "#fff4e8", {"pos": Vector3(0, 0.6, 0), "scale": Vector3(1.5, 1.2, 1.3)})
			for i in 4: # 줄무늬 사탕 벽
				b.part(p, "box", "#ffb3cf", {"pos": Vector3(-0.56 + i * 0.37, 0.6, 0.655), "scale": Vector3(0.12, 1.2, 0.02), "outline": false})
			for sx in [-1.0, 1.0]:
				b.part(p, "box", "#9fe8d0", {"pos": Vector3(sx * 0.45, 1.5, 0), "rot": Vector3(0, 0, -sx * 0.62), "scale": Vector3(1.12, 0.14, 1.5)})
			for i in 3:
				var a := 1.9 + i * 0.6
				_lollipop(b, p, Vector3(cos(a) * 1.25, 0, sin(a) * 0.95), 2.0, rng)
			_lollipop(b, p, Vector3(0.0, 1.2, 0.0), 1.6, rng)
	return b.finish(0.03)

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
