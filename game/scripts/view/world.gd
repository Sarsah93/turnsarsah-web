# 3D 월드: 하늘·조명·카메라·섬·헥스 보드·유닛 동기화·전투 재생·드래그 앤 드롭·드래프트 회전목마
# 모드: "title" | "map" | "story" | "game" | "result" | "story_result"
class_name World
extends Node3D

signal slot_hover_changed

const BENCH_SCALE := 0.86
const UNIT_Y := 0.12
const BENCH_Y := 0.34      # 대기석 단상 위

var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var fx: Fx
var overlay: Overlay
var hud: Control                # 상점 영역 판정/아이템 장착 조회용

var mode := ""
var sector := ""
var island: Node3D
var cloud_node: Node3D
var board_root: Node3D
var units_root: Node3D
var scene_root: Node3D          # 모드별 장식(타이틀·지도·결과)
var hl: Node3D                  # 드래그 대상 칸 하이라이트 (반투명 칸 + 맥동하는 테두리)
var _hl_ring: MeshInstance3D
var avatar: Node3D
var opp_avatar: Node3D

var views := {}                 # uid → UnitView (내 보드/벤치)
var fviews := {}                # fighter id → UnitView
var trait_focus := ""          # 시너지 패널에서 가리키는 시너지 id (해당 유닛에 색 기둥)
var preview: Array = []         # 상대 미리보기 UnitView
var draft_views: Array = []     # 드래프트 UnitView (index 정렬)
var ev_idx := 0
var _combat_ref: Combat = null
var _preview_key := ""

var tz := 2.15
var t := 0.0
var drag_uid := ""
var drag_pos := Vector3.ZERO
var pressing := false
var press_pos := Vector2.ZERO
var press_uid := ""
var hover_slot: Dictionary = {}
var over_shop := false

# ───────────────────────── 구성 ─────────────────────────
func _ready() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_curve = 0.25
	sm.ground_curve = 0.2
	sm.sun_angle_max = 0.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.22
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = OS.get_environment("NOFOG") == ""
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	add_child(we)
	Settings.apply_picture(env)
	Settings.picture_changed.connect(func(): Settings.apply_picture(env))

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 32, 0)
	sun.light_energy = 0.42 # 해+주변광+보조광 합이 1을 넘지 않게(넘으면 색이 형광처럼 날아감)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	sun.shadow_enabled = not Settings.low_end()
	Settings.changed.connect(func(): sun.shadow_enabled = not Settings.low_end())
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, -140, 0)
	fill.light_energy = 0.12
	fill.light_color = Color("#c8d8ff")
	add_child(fill)

	cam = Camera3D.new()
	cam.fov = 36
	cam.near = 0.1
	cam.far = 140
	add_child(cam)

	board_root = Node3D.new()
	board_root.name = "Board"
	add_child(board_root)
	_build_board()
	units_root = Node3D.new()
	units_root.name = "Units"
	add_child(units_root)
	scene_root = Node3D.new()
	add_child(scene_root)
	fx = Fx.new()
	add_child(fx)

	_build_my_avatar()

	Game.changed.connect(_on_changed)
	Game.combat_started.connect(_on_combat_started)
	Game.combat_finished.connect(_on_combat_finished)

## 내 펫(와일디): 옷장에서 고른 펫 스킨이 바뀌면 다시 만든다
var _avatar_skin := "-"
func _build_my_avatar() -> void:
	var sk := Cosmetics.equipped_of(Cosmetics.PET)
	if sk == _avatar_skin and avatar:
		return
	_avatar_skin = sk
	var at := Transform3D()
	var vis := true
	if avatar:
		at = avatar.transform
		vis = avatar.visible
		avatar.queue_free()
	avatar = Chibi.build_avatar("#ff5fa2", sk)
	avatar.transform = at
	avatar.visible = vis
	add_child(avatar)

# 타이틀: 누르면 반응 + 시간대·계절 분위기
var _avatar_jump := -1.0
var _avatar_taps: Array = []
var _ambience: Node3D
var _sun_energy0 := 0.42
var _sun_color0 := Color.WHITE

func set_sector(s: String) -> void:
	if s == sector:
		return
	sector = s
	if island:
		island.queue_free()
	if cloud_node:
		cloud_node.queue_free()
	var info: Dictionary = Defs.SECTOR_INFO[s]
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	var sky_c := Color.html(info.sky)
	sm.sky_top_color = sky_c.darkened(0.08)
	sm.sky_horizon_color = Color("#fff6fb")
	sm.ground_horizon_color = Color("#fff6fb")
	sm.ground_bottom_color = sky_c
	env.ambient_light_color = Color("#fff8fd").lerp(Color.html(info.ground), 0.25)
	env.fog_light_color = sky_c.lerp(Color.WHITE, 0.4)
	island = Island.build(s, 9.0, mode == "game", 7 + Defs.lands().find(s))
	if board_root:
		_build_tiles(s)
	add_child(island)
	cloud_node = Island.clouds(9, 14.0, -2.5, 3)
	add_child(cloud_node)

func set_mode(m: String) -> void:
	if m == mode:
		return
	mode = m
	sector = ""
	Seasonal.forced = Game.story_season() if m in ["game", "result", "story_result", "crown"] else ""
	_clear_ambience()
	for c in scene_root.get_children():
		c.queue_free()
	_clear_views()
	board_root.visible = m == "game"
	_build_my_avatar()
	avatar.visible = m == "game" or m == "title"
	if opp_avatar:
		opp_avatar.queue_free()
		opp_avatar = null
	match m:
		"title":
			set_sector("meadow")
			_build_title_showcase()
			_apply_ambience()
		"map", "story", "wardrobe", "online":
			set_sector("meadow")
			if island:
				island.visible = false
			_build_map()
			_apply_weather_only()
		"game":
			set_sector(Game.sector())
			avatar.position = Vector3(-5.6, 0.15, 3.2)
			_apply_weather_only()
			_on_changed()
		"result", "story_result", "crown":
			set_sector(Game.sector())
			_build_result()

# ───────────────────────── 보드 ─────────────────────────
static func slot_world(slot: Dictionary) -> Vector3:
	if slot.kind == "bench":
		var b := Hex.bench_to_world(slot.i)
		return Vector3(b.x, BENCH_Y, b.y)
	var hx: Vector2i = slot.hex
	var w := Hex.cell_to_world(Hex.player_cell(hx.x, hx.y))
	return Vector3(w.x, UNIT_Y, w.y)

var tiles_node: Node3D
var _tiles_sector := ""

## 칸·벤치 메시. 지역이 바뀌면 그 지역 색으로 다시 만든다.
func _build_tiles(sec: String) -> void:
	if tiles_node and _tiles_sector == sec:
		return
	if tiles_node:
		tiles_node.queue_free()
	_tiles_sector = sec
	var pal := Defs.board_palette(sec)
	var b := Chibi.new()
	var p := b.begin("Tiles")
	for R in Hex.ROWS:
		for C in Hex.COLS:
			var w := Hex.cell_to_world(Vector2i(C, R))
			var enemy := R < 4
			var alt := (C + R) % 2 == 0
			var top: String = pal.foe[0 if alt else 1] if enemy else pal.mine[0 if alt else 1]
			var side: String = pal.foe_side if enemy else pal.mine_side
			b.part(p, "cyl:6", side, {"pos": Vector3(w.x, 0.06, w.y), "rot": Vector3(0, PI / 6, 0), "scale": Vector3(Hex.SIZE * 0.97, 0.12, Hex.SIZE * 0.97), "outline": false})
			b.part(p, "cyl:6", top, {"pos": Vector3(w.x, 0.125, w.y), "rot": Vector3(0, PI / 6, 0), "scale": Vector3(Hex.SIZE * 0.89, 0.03, Hex.SIZE * 0.89), "outline": false})
	var bz := Hex.bench_to_world(0).y
	# 대기석 단상: 매트 위에 한 단 올린 받침 + 윗판 + 둥근 자리
	var bench_col := Color.html(pal.bench)
	b.part(p, "box", pal.bench, {"pos": Vector3(0, 0.15, bz), "scale": Vector3(9.2, 0.26, 1.16)})
	b.part(p, "box", bench_col.lightened(0.12).to_html(false), {"pos": Vector3(0, 0.29, bz), "scale": Vector3(8.96, 0.03, 0.96), "outline": false})
	for i in Defs.BENCH_SIZE:
		var bw := Hex.bench_to_world(i)
		b.part(p, "cyl:18", pal.bench_slot, {"pos": Vector3(bw.x, 0.315, bw.y), "scale": Vector3(0.41, 0.03, 0.41), "outline": false})
	tiles_node = b.finish(0.02)
	board_root.add_child(tiles_node)

func _build_board() -> void:
	_build_tiles(sector if sector != "" else "meadow")
	# 하이라이트 칸: 반투명 채움 + 굵은 육각 테두리(맥동). 들어 올린 유닛에 가려도 테두리가 칸 밖으로 보이게 조금 크게
	hl = Node3D.new()
	var fill := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = Hex.SIZE * 0.9
	cm.bottom_radius = Hex.SIZE * 0.9
	cm.height = 0.03
	cm.radial_segments = 6
	cm.rings = 1
	fill.mesh = cm
	fill.rotation.y = PI / 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.93, 0.55, 0.75)
	fill.material_override = m
	hl.add_child(fill)
	_hl_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = Hex.SIZE * 0.86
	tm.outer_radius = Hex.SIZE * 1.02
	tm.rings = 6
	tm.ring_segments = 4
	_hl_ring.mesh = tm
	_hl_ring.rotation.y = PI / 6
	_hl_ring.position.y = 0.03
	_hl_ring.scale = Vector3(1, 0.5, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color("#ff9f1c")
	_hl_ring.material_override = rm
	hl.add_child(_hl_ring)
	hl.visible = false
	board_root.add_child(hl)

# ───────────────────────── 유닛 동기화 ─────────────────────────
func all_views() -> Array:
	var out: Array = views.values()
	out.append_array(fviews.values())
	out.append_array(preview)
	for v in draft_views:
		if v.visible:
			out.append(v)
	return out

func _new_view(uid: String, def_id: String, star: int, skin := "") -> UnitView:
	var v := UnitView.new()
	units_root.add_child(v)
	v.setup(uid, def_id, star, skin)
	return v

func _clear_views() -> void:
	for v in views.values(): v.queue_free()
	for v in fviews.values(): v.queue_free()
	for v in preview: v.queue_free()
	for v in draft_views: v.queue_free()
	views.clear()
	fviews.clear()
	preview.clear()
	draft_views.clear()
	_combat_ref = null
	_preview_key = ""
	drag_uid = ""
	if fx: fx.clear()

func _on_changed() -> void:
	if mode != "game" or Game.players.is_empty():
		return
	set_sector(Game.sector())
	var me := Game.me()
	var drafting := Game.phase == "draft"
	board_root.visible = not drafting
	# 원하는 유닛 목록
	var want := {}
	if not drafting:
		for i in me.bench.size():
			var u = me.bench[i]
			if u != null:
				want[u.uid] = {"unit": u, "slot": {"kind": "bench", "i": i}}
		if Game.combat == null:
			for b in me.board:
				want[b.unit.uid] = {"unit": b.unit, "slot": {"kind": "board", "hex": b.hex}}
	for uid in views.keys():
		var v: UnitView = views[uid]
		if not want.has(uid) or v.star != int(want[uid].unit.star):
			v.queue_free()
			views.erase(uid)
	var hand: Dictionary = Game.my_hand() if Game.combat == null else {}
	var scoring: Array = hand.get("scoring", [])
	var ring_col = Color.html(Defs.HAND_BONUS[hand.type].color) if scoring.size() >= 2 else null
	for uid in want:
		var w: Dictionary = want[uid]
		var v: UnitView = views.get(uid)
		var slot: Dictionary = w.slot
		var pos := slot_world(slot)
		if v == null:
			v = _new_view(uid, w.unit.def, w.unit.star, w.unit.get("skin", ""))
			v.position = pos
			views[uid] = v
		v.target = pos
		v.extra_scale = BENCH_SCALE if slot.kind == "bench" else 1.0
		v.set_meta("items", w.unit.items)
		v.set_meta("pend", int(w.unit.get("pend", 0)))
		v.set_meta("slot", slot)
		v.set_ring(ring_col if uid in scoring else null)
	if Game.joker_pick != "" and Game.combat == null: # 조커가 바꿀 수 있는 유닛을 보랏빛으로
		for tid in Game.joker_targets(Game.me(), Game.joker_pick):
			if views.has(tid):
				views[tid].set_ring(Color("#a35cff"))
	_sync_preview()
	if trait_focus != "":
		_apply_trait_focus()
	_sync_draft()

func _sync_preview() -> void:
	# 준비 단계: 야생/보스 라운드면 상대 진영 미리보기
	var key := ""
	var placed: Array = []
	if Game.combat == null and Game.phase == "planning":
		placed = Game.preview_board()
		if not placed.is_empty():
			key = "%s|%d-%d|%s" % [Game.mode, Game.stage, Game.round, Game.story.get("id", "")]
	if key == _preview_key:
		return
	_preview_key = key
	for v in preview: v.queue_free()
	preview.clear()
	if key == "":
		return
	var is_boss: bool = Game.info.kind == "boss"
	for i in placed.size():
		var b: Dictionary = placed[i]
		var v := _new_view(b.unit.uid, b.unit.def, b.unit.star, b.unit.get("skin", ""))
		var w := Hex.cell_to_world(Hex.enemy_cell(b.hex.x, b.hex.y))
		v.position = Vector3(w.x, UNIT_Y, w.y)
		v.target = v.position
		v.extra_scale = 1.55 if is_boss and i == 0 else 1.0
		v.facing = 0.0
		preview.append(v)

func _sync_draft() -> void:
	if Game.phase != "draft":
		for v in draft_views: v.queue_free()
		draft_views.clear()
		return
	if draft_views.size() != Game.draft.size():
		for v in draft_views: v.queue_free()
		draft_views.clear()
		var n: int = Game.draft.size()
		for i in n:
			var d: Dictionary = Game.draft[i]
			var a := i / float(n) * TAU
			# 앞줄이 아래 상점에 가리지 않도록 고리를 납작하게, 살짝 뒤로
			# 앞쪽 절반은 더 앞으로 당겨 뒷줄과 겹치지 않게 (폰처럼 낮은 화면에서 특히)
			var sz := sin(a)
			var pos := Vector3(cos(a) * 3.4, UNIT_Y, sz * (2.0 if sz < 0.0 else 3.3) - 0.55)
			var v := _new_view("draft%d" % i, d.def, 1)
			v.position = pos
			v.target = pos
			v.facing = -pos.x * 0.08
			draft_views.append(v)
			v.set_meta("items", [d.item]) # 아이템은 숫자표 옆 배지로 (보드 위 유닛과 같은 모양)
			v.set_meta("item_px", 26.0)
			v.set_meta("cost_tag", true) # 셔플 게이트는 항상 1성 → 별 대신 코스트
	for i in draft_views.size():
		var taken = Game.draft[i].taken_by
		draft_views[i].visible = taken == null
		draft_views[i].set_ring(Style.GOLD if i == Game.draft_sel else null)

# ───────────────────────── 전투 ─────────────────────────
func _on_combat_started() -> void:
	_on_changed()
	for v in preview: v.queue_free()
	preview.clear()
	_preview_key = ""
	for v in fviews.values(): v.queue_free()
	fviews.clear()
	var c := Game.combat
	_combat_ref = c
	_over_seen = false
	ev_idx = 0
	for f in c.fighters:
		var v := _new_view("f%d" % f.id, f.def, f.star, f.skin)
		var p := f.world_pos()
		v.position = Vector3(p.x, UNIT_Y, p.y)
		v.extra_scale = 1.55 if f.is_boss else 1.0
		v.facing = PI if f.team == Game.my_team else 0.0
		v.rotation.y = v.facing
		v.set_meta("fighter", f)
		if f.scoring and c.hands[f.team].scoring.size() >= 2:
			v.set_ring(Color.html(Defs.HAND_BONUS[c.hands[f.team].type].color))
		fviews[f.id] = v
	if Game.opponent is int:
		opp_avatar = Chibi.build_avatar(Game.players[Game.opponent].color)
		opp_avatar.position = Vector3(5.3, 0.15, -4.1)
		add_child(opp_avatar)

func _on_combat_finished() -> void:
	for v in fviews.values(): v.queue_free()
	fviews.clear()
	_combat_ref = null
	if opp_avatar:
		opp_avatar.queue_free()
		opp_avatar = null
	if overlay: overlay.clear_floaters()
	fx.clear()
	_on_changed()

func _fpos(f: Combat.Fighter, y := 0.7) -> Vector3:
	var p := f.world_pos()
	return Vector3(p.x, y, p.y)

func _update_combat() -> void:
	var c := Game.combat
	if c == null or c != _combat_ref:
		return
	if c.over and not _over_seen:
		_over_seen = true
		for f in c.fighters:
			if f.alive and f.team == c.winner:
				_emote(f, "note" if f.team == Game.my_team else "anger")
	for f in c.fighters:
		var v: UnitView = fviews.get(f.id)
		if v == null:
			continue
		var p := f.world_pos()
		v.position = Vector3(p.x, UNIT_Y, p.y)
		v.walk = 1.0 if f.move_t < 1.0 and f.from_cell.x >= 0 else 0.0
		var tg := c.by_id(f.target) if f.target >= 0 else null
		if tg != null and tg.alive:
			var q := tg.world_pos()
			v.facing = atan2(q.x - p.x, q.y - p.y)
	# 이벤트 → 연출
	var evs := c.events
	while ev_idx < evs.size():
		var ev: Dictionary = evs[ev_idx]
		ev_idx += 1
		_play_event(c, ev)

# 타격감: 화면 흔들림 / 확대 / 슬로모션 (설정 '연출 줄이기'면 끔)
var shake := 0.0
var _zoom_at := Vector3.ZERO
var _zoom_t := 0.0
var _zoom_len := 0.0
var _over_seen := false

func _kick(amount: float) -> void:
	if Settings.fx_full():
		shake = maxf(shake, amount)

func _zoom(at: Vector3, secs: float) -> void:
	if not Settings.fx_full():
		return
	_zoom_at = at
	_zoom_t = secs
	_zoom_len = secs

func _slowmo(secs := 0.75, scale := 0.3) -> void:
	if not Settings.fx_full():
		return
	Engine.time_scale = scale
	await get_tree().create_timer(secs, true, false, true).timeout
	Engine.time_scale = 1.0

## 감정 표현은 얼굴 그림 대신 효과 아이콘(GameIcon): note 신남 · anger 분함 · tears 눈물 · exclaim 놀람
func _emote(f: Combat.Fighter, icon: String, side := 0.0) -> void:
	if overlay: overlay.floater("", _fpos(f, 1.9), Color.WHITE, 22, 1.0, icon, side)

## 스킬 종류별 모양: 때리기·베기 = 휘두르기 호, 방패 = 반구, 회복 = 초록 반짝이, 기절 = 도는 별, 도약 = 착지 충격 …
func _skill_fx(c: Combat, a: Combat.Fighter, b: Combat.Fighter, kind: String, radius: int, col: String) -> void:
	var dir := Vector3(0, 0, 1)
	if b:
		var d := _fpos(b) - _fpos(a)
		dir = d.normalized() if d.length() > 0.01 else dir
	match kind:
		"strike":
			if b: fx.slash(_fpos(b, 0.6), -dir, col, 0.55, 1.4)
		"cleave":
			fx.slash(_fpos(a, 0.5), dir, col, 0.9 + radius * 0.5, 2.4)
		"bolt":
			if b: fx.sparkles(_fpos(b, 0.6), col, 7, 0.35, 0.5, 0.6)
		"leap":
			if b:
				fx.shock(_fpos(b, 0.12), 1.1)
				if b.team == Game.my_team: _emote(b, "exclaim", -24.0) # 등 뒤로 뛰어든 적에 깜짝(느낌표)
		"shield":
			fx.dome(_fpos(a, 0.4), 0.9 + radius * 0.6, "#bfe8ff")
		"heal":
			fx.sparkles(_fpos(b if b else a, 0.3), "#6fe08a", 10, 0.5, 0.9, 1.3)
		"stun":
			if b:
				fx.stars(_fpos(b, 1.35), 1.0)
				fx.slash(_fpos(b, 0.6), -dir, col, 0.5, 1.0)
		"dot":
			if b: fx.bubbles(_fpos(b, 0.3), "#9be36a")
		"gold":
			fx.sparkles(_fpos(a, 0.9), "#ffd35c", 8, 0.4, 0.8, 0.9)
		"rally":
			fx.sparkles(_fpos(a, 0.2), "#ffb21e", 12, 0.9, 0.9, 1.5)

var _mimic_of := {} # 조커 fighter id → 따라 한 아군 id (바로 뒤 cast 이벤트에서 이름 표시)

func _play_event(c: Combat, ev: Dictionary) -> void:
	match ev.type:
		"mimic":
			_mimic_of[ev.src] = ev.of
		"attack":
			var a := c.by_id(ev.src)
			var b := c.by_id(ev.dst)
			if a == null or b == null:
				return
			var va: UnitView = fviews.get(a.id)
			if va: va.attack(ev.ranged)
			if ev.ranged:
				Audio.sfx("shoot", Audio.voice_pitch(a.def) * 0.8, -2.0)
				fx.projectile(_fpos(a, 0.65), _fpos(b, 0.6), Defs.SUIT_COLOR[Defs.unit(a.def).suit])
		"dmg":
			var f := c.by_id(ev.dst)
			if f == null or ev.amount < 1 or (ev.dot and ev.amount < 8):
				return
			var v: UnitView = fviews.get(f.id)
			if v and not ev.dot: v.hit()
			if not ev.dot:
				if ev.crit:
					Audio.sfx("crit", randf_range(0.95, 1.08))
					_kick(0.07)
					if Settings.fx_full(): Game.hitstop = 0.05
				elif ev.magic: Audio.sfx("hit_magic", randf_range(0.9, 1.1), 0.0, 60)
				else: Audio.sfx("hit" if randi() % 2 == 0 else "hit2", randf_range(0.85, 1.15), 0.0, 60)
			var col := Color("#ffd35c") if ev.crit else (Color("#c48aff") if ev.magic else (Color("#ff8a8a") if f.team == Game.my_team else Color.WHITE))
			if overlay: overlay.floater(str(ev.amount) + ("!" if ev.crit else ""), _fpos(f, 1.1), col, 30 if ev.crit else 24)
		"heal":
			var f := c.by_id(ev.dst)
			if f and overlay and ev.amount > 0: overlay.floater("+%d" % ev.amount, _fpos(f, 1.2), Color("#6fe08a"), 24)
		"miss":
			Audio.sfx("miss")
			var f := c.by_id(ev.dst)
			if f and overlay: overlay.floater(tr("FX_MISS"), _fpos(f, 1.2), Color("#9fe8ff"), 22)
		"cast":
			var a := c.by_id(ev.src)
			if a == null:
				return
			var va: UnitView = fviews.get(a.id)
			var bb: Combat.Fighter = c.by_id(ev.dst) if ev.dst >= 0 else null
			# 유닛 개성 연출(몸동작·이펙트·소리 + 스킨 장식). 조커는 따라 한 유닛의 연출로
			var mimic := ""
			if a.def == Defs.WILD_ID and _mimic_of.has(a.id):
				var ms: Combat.Fighter = c.by_id(_mimic_of[a.id])
				if ms: mimic = ms.def
			var styled := SkillFx.play(fx, va, _fpos(a, 0.0), _fpos(bb, 0.0) if bb else null, a.def, va.skin if va else "", mimic)
			if not styled:
				if va: va.cast()
				# 스킬 종류별 소리 + 몸집에 따른 높낮이
				Audio.sfx("sk_" + str(ev.get("kind", "strike")), clampf(sqrt(Audio.voice_pitch(a.def)), 0.85, 1.2), 0.0, 90)
			# 아군은 기합 옹알이
			if a.team == Game.my_team or c.by_id(ev.src).is_boss:
				Audio.babble(a.def, "excited")
			var col: String = Defs.SUIT_COLOR[Defs.unit(a.def).suit]
			fx.ring(_fpos(a, 0.2), 0.9, col)
			var skill_name := tr("UNIT_" + a.def + "_SKILL")
			if a.def == Defs.WILD_ID and _mimic_of.has(a.id):
				var src: Combat.Fighter = c.by_id(_mimic_of[a.id])
				if src: skill_name += " · " + tr("UNIT_" + src.def + "_SKILL") # 조커: 무엇을 따라 했는지
			if overlay: overlay.floater(skill_name, _fpos(a, 1.7), Color.html(col).lightened(0.35), 22, 1.1)
			var b: Combat.Fighter = c.by_id(ev.dst) if ev.dst >= 0 else null
			if b and ev.radius > 0:
				fx.ring(_fpos(b, 0.2), 0.6 + ev.radius * 0.95, col)
			if not styled:
				if b and ev.kind in ["bolt", "dot", "stun"]:
					fx.projectile(_fpos(a, 0.8), _fpos(b, 0.6), col, 0.22, 0.16)
				_skill_fx(c, a, b, str(ev.get("kind", "")), int(ev.get("radius", 0)), col)
			if a.is_boss:
				_zoom(_fpos(a, 0.5), 0.9)
				_kick(0.12)
		"death":
			var f := c.by_id(ev.dst)
			if f == null:
				return
			var v: UnitView = fviews.get(f.id)
			if v: v.die()
			Audio.sfx("death", randf_range(0.9, 1.1))
			Audio.babble(f.def, "hurt")
			if f.team == Game.my_team: _emote(f, "tears", 26.0) # 눈물: 얼굴 옆에
			# 마지막 한 방: 그 팀이 전멸했으면 잠깐 느리게 + 그쪽으로 살짝 확대
			if not c.fighters.any(func(x): return x.team == f.team and x.alive):
				_zoom(_fpos(f, 0.4), 1.1)
				_kick(0.1)
				_slowmo()
			# 스킨 입은 유닛이 처치하면 그 스킨 테마로 펑
			var killer: Combat.Fighter = c.by_id(int(ev.get("src", -1))) if int(ev.get("src", -1)) >= 0 else null
			var kv: UnitView = fviews.get(killer.id) if killer else null
			if not (kv and kv.skin != "" and SkillFx.kill_fx(fx, _fpos(f, 0.0), kv.skin)):
				fx.poof(_fpos(f, 0.4), "#ffb8d8" if f.team == Game.my_team else "#c8b8ff")
		"revive":
			var f := c.by_id(ev.dst)
			if f == null:
				return
			var v: UnitView = fviews.get(f.id)
			if v: v.revive()
			if ev.get("why", "") == "rebirth": # 하나: 알껍데기를 다시 쓰고 처음부터
				Audio.sfx("sk_rebirth")
				fx.ring(_fpos(f, 0.2), 1.1, "#ff9bc0")
				fx.burst(_fpos(f, 0.5), ["#ffd3df", "#ff9bc0", "#fffaf0"], 14, 2.0, 1.6, 2.5, 0.07, 1.0, "petal")
				if overlay: overlay.floater(tr("FX_REBIRTH"), _fpos(f, 1.6), Color("#ff9bc0"), 24)
				return
			Audio.sfx("revive")
			fx.ring(_fpos(f, 0.2), 1.1, "#7ff6ff")
			if overlay: overlay.floater(tr("FX_REVIVE"), _fpos(f, 1.6), Color("#7ff6ff"), 24)
		"fold": # 이레가 접어 지킨 아군: 종이 접히는 반짝
			var f := c.by_id(ev.dst)
			if f:
				fx.dome(_fpos(f, 0.4), 0.8, "#e6dcf6")
				if overlay: overlay.floater("✦", _fpos(f, 1.5), Color("#b79bff"), 26)
		"ward": # 모아가 나눠 준 도토리 방패
			var f := c.by_id(ev.dst)
			if f: fx.ring(_fpos(f, 0.25), 0.6, "#2f9e6e")
		"reunion": # 이레 + 전설 넷이 한 팀: 서로를 알아보는 듯 (본인들은 이유를 모른다)
			Audio.sfx("sk_reunion")
			var mid := Vector3.ZERO
			var n := 0
			for id in ev.ids:
				var f := c.by_id(id)
				if f == null:
					continue
				fx.ring(_fpos(f, 0.2), 0.9, "#ffd65c")
				fx.sparkles(_fpos(f, 0.9), "#ffd65c", 5, 0.3, 0.8, 0.9)
				mid += _fpos(f, 0.0)
				n += 1
			# 말은 한 번만, 다섯의 한가운데 위에
			if overlay and n > 0: overlay.floater("✦ " + tr("FX_REUNION"), mid / n + Vector3(0, 2.3, 0), Color("#ffd65c"), 26, 2.0)
		"gold":
			var f := c.by_id(ev.src)
			if f and overlay: overlay.floater("+1", _fpos(f, 1.5), Color("#ffd35c"), 24, 0.9, "coin")
			if f and ev.get("mint", false): # 화로장 살라: 쓰러뜨린 자리에서 칩을 찍어 냄
				Audio.sfx("sk_gold")
				fx.burst(_fpos(f, 1.0), ["#ffd35c", "#ffe9a0"], 8, 1.2, 2.4, 6.0, 0.09, 1.0, "coin")
				if overlay: overlay.floater(tr("FX_MINT"), _fpos(f, 2.0), Color("#ffd35c"), 22)
		"temper": # 용암 '단조': 체력 절반 아래에서 벌겋게 달아올라 단단해진다
			var f := c.by_id(ev.dst)
			if f:
				Audio.sfx("sk_hammer", 0.9, -3.0, 60)
				fx.ring(_fpos(f, 0.2), 0.8, "#ff6a3a")
				fx.burst(_fpos(f, 0.6), ["#ffb347", "#ff6a3a", "#fff3c4"], 10, 1.6, 1.6, 5.0, 0.04, 0.7, "ball")
				if overlay: overlay.floater(tr("FX_TEMPER"), _fpos(f, 1.6), Color("#ff8a3d"), 22)
		"warm": # 풀무 두꺼비가 데워 준 아군
			var f := c.by_id(ev.dst)
			if f: fx.sparkles(_fpos(f, 0.4), "#ffb347", 5, 0.3, 0.7, 0.8)
		"anvil": # 살라 보스 규칙 '달아오른 모루': 발밑이 달아올라 화상
			var f := c.by_id(ev.dst)
			if f:
				Audio.sfx("sk_anvil", 1.1, -4.0, 60)
				fx.ring(_fpos(f, 0.05), 0.9, "#ff6a3a")
				fx.burst(_fpos(f, 0.3), ["#ff6a3a", "#ffb347", "#ffd36a"], 9, 1.2, 1.8, 4.0, 0.05, 0.6, "ball")
				if overlay: overlay.floater(tr("FX_HOT_ANVIL"), _fpos(f, 1.6), Color("#ff6a3a"), 20)

# ───────────────────────── 프레임 ─────────────────────────
func _process(dt: float) -> void:
	t += dt
	_update_camera(dt)
	if hl and hl.visible:
		var pulse := 1.0 + sin(t * 9.0) * 0.06
		_hl_ring.scale = Vector3(pulse, 0.5, pulse)
	if mode == "game":
		if Game.combat != null:
			_update_combat()
		var k := 1.0 - exp(-dt * 14.0)
		for uid in views:
			var v: UnitView = views[uid]
			var goal := v.target
			v.lifted = uid == drag_uid
			if v.lifted:
				goal = drag_pos + Vector3(0, 0.45, 0)
			v.position = v.position.lerp(goal, k)
			# 준비 단계: 카메라(플레이어) 쪽을 보며 살랑
			v.facing = sin(t * 0.7 + v.phase_off) * 0.18 + (sin(t * 9.0) * 0.2 if v.lifted else 0.0)
		for i in draft_views.size():
			var v: UnitView = draft_views[i]
			v.position.y = UNIT_Y + sin(t * 1.5) * 0.04
		avatar.position.y = 0.15 + sin(t * 2.0) * 0.08
		avatar.rotation.y = 0.5 + sin(t * 0.8) * 0.25
		if opp_avatar:
			opp_avatar.position.y = 0.15 + sin(t * 2.0 + 1.0) * 0.08
			opp_avatar.rotation.y = -2.6 + sin(t * 0.8) * 0.25
	elif mode == "title":
		var jy := 0.0
		if _avatar_jump >= 0.0:
			_avatar_jump += get_process_delta_time()
			jy = sin(clampf(_avatar_jump / 0.55, 0.0, 1.0) * PI) * 1.1
			if _avatar_jump > 0.55:
				_avatar_jump = -1.0
		avatar.position = Vector3(0, 0.25 + sin(t * 2.0) * 0.1 + jy, 1.6)
		avatar.rotation.y = sin(t * 0.8) * 0.3 + (TAU * clampf(_avatar_jump / 0.55, 0.0, 1.0) if _avatar_jump >= 0.0 else 0.0)
		for v in preview:
			v.facing = sin(t * 0.6 + v.phase_off) * 0.25
	elif mode in ["result", "story_result", "crown"]:
		for v in preview:
			v.facing = sin(t * 0.6 + v.phase_off) * 0.2

func _update_camera(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(1.0, vs.y)
	var dist := 1.6 if aspect < 1.0 else (1.2 if aspect < 1.5 else 1.0)
	match mode:
		"game":
			var goal := 1.25 if Game.phase == "combat" else (1.0 if Game.phase == "draft" else 2.15)
			tz += (goal - tz) * minf(1.0, dt * 3.0)
			var look := Vector3(0, 0, tz)
			cam.position = Vector3(0, 14.2 * dist, 12.6 * dist + tz - 0.95)
			if _zoom_t > 0.0:
				# 보스 스킬·마지막 한 방: 그쪽으로 35% 다가갔다 돌아옴
				_zoom_t -= dt
				var w := sin(PI * clampf(1.0 - _zoom_t / _zoom_len, 0.0, 1.0)) * 0.35
				look = look.lerp(_zoom_at, w)
				cam.position = cam.position.lerp(_zoom_at + Vector3(0, 7.5, 6.5), w)
			cam.look_at(look)
			if shake > 0.001:
				cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake
				shake *= exp(-dt * 14.0)
		"title":
			var a := sin(t * 0.12) * 0.25
			cam.position = Vector3(sin(a) * 11.0 * dist, 5.2 * dist, cos(a) * 11.0 * dist)
			cam.look_at(Vector3(0, 0.9, 0))
		"map", "story", "wardrobe", "online":
			# 섬들을 화면 위쪽으로: 아래 모드 카드가 섬을 가리지 않게
			cam.position = Vector3(0, 19.0 * dist, 13.0 * dist + 1.9)
			cam.look_at(Vector3(0, 0, 1.4))
		"result", "story_result", "crown":
			cam.position = Vector3(0, 7.0 * dist, 12.8 * dist)
			cam.look_at(Vector3(0, 0.8, 0))

# ───────────────────────── 타이틀 반응 ─────────────────────────
## 슈틀링을 누르면 점프 + 옹알이, 와일디를 누르면 공중제비. 와일디를 빠르게 다섯 번 누르면 모두가 파도처럼 점프.
func _title_tap(sp: Vector2) -> void:
	var at := cam.unproject_position(avatar.global_position + Vector3(0, 0.7, 0))
	if not cam.is_position_behind(avatar.global_position) and sp.distance_to(at) < 60.0:
		_avatar_jump = 0.0
		Audio.babble("wild_bot", "excited")
		Audio.sfx("card_flick", 1.2)
		Settings.vibrate(15)
		_title_pop(avatar.global_position + Vector3(0, 2.0, 0), "♪")
		var now := Time.get_ticks_msec()
		_avatar_taps = _avatar_taps.filter(func(x): return now - x < 2000)
		_avatar_taps.append(now)
		if _avatar_taps.size() >= 5:
			_avatar_taps = []
			for i in preview.size():
				_wave_jump(preview[i], i * 0.07)
		return
	var v := _pick_view(sp, preview)
	if v == null:
		return
	v.jump()
	Audio.babble(v.def_id, ["happy", "excited", "talk"][randi() % 3])
	Settings.vibrate(10)
	_title_pop(v.global_position + Vector3(0, v.top_y() + 0.9, 0), ["♪", "!", "♥", "?"][randi() % 4])

func _wave_jump(v: UnitView, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(v) and mode == "title":
		v.jump()
		Audio.babble(v.def_id, "excited", 2)

func _title_pop(pos: Vector3, text: String) -> void:
	var lab := Label3D.new()
	lab.text = text
	lab.font = Style.font()
	lab.font_size = 72
	lab.pixel_size = 0.01
	lab.outline_size = 18
	lab.modulate = Style.PINK
	lab.outline_modulate = Color.WHITE
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	lab.position = pos
	scene_root.add_child(lab)
	var tw := lab.create_tween().set_parallel(true)
	tw.tween_property(lab, "position:y", pos.y + 0.8, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(lab, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_property(lab, "outline_modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(lab.queue_free)

# ───────────────────────── 타이틀 분위기: 시간대 · 계절 ─────────────────────────
## 시간대(아침/낮/저녁/밤) → 하늘·햇빛 색, 계절(봄/여름/가을/겨울) → 꽃잎·반딧불·낙엽·눈.
## 촬영·확인용으로 --hour=21 --month=12 처럼 덮어쓸 수 있다.
static func time_of_day(hour: int) -> String:
	if hour >= 5 and hour < 9: return "morning"
	if hour >= 9 and hour < 17: return "day"
	if hour >= 17 and hour < 20: return "evening"
	return "night"

static func season_of(month: int) -> String:
	if month >= 3 and month <= 5: return "spring"
	if month >= 6 and month <= 8: return "summer"
	if month >= 9 and month <= 11: return "autumn"
	return "winter"

static func _cli(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return ""

func _apply_ambience() -> void:
	var now := Time.get_datetime_dict_from_system()
	var hour: int = int(_cli("hour")) if _cli("hour") != "" else int(now.hour)
	var tod := time_of_day(hour)
	var sea := Seasonal.season()
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	_sun_energy0 = sun.light_energy
	_sun_color0 = sun.light_color
	match tod:
		"morning":
			sm.sky_top_color = Color("#ffcdb8")
			sm.sky_horizon_color = Color("#fff1dd")
			sun.light_color = Color("#ffe2c2")
			env.ambient_light_color = Color("#fff0e6")
		"evening":
			sm.sky_top_color = Color("#b98ad8")
			sm.sky_horizon_color = Color("#ffc59a")
			sm.ground_horizon_color = Color("#ffc59a")
			sun.light_color = Color("#ffb27a")
			sun.light_energy = 0.38
			env.ambient_light_color = Color("#ffd9c4")
			env.fog_light_color = Color("#ffd0b0")
		"night":
			sm.sky_top_color = Color("#1e2350")
			sm.sky_horizon_color = Color("#4a4f86")
			sm.ground_horizon_color = Color("#4a4f86")
			sm.ground_bottom_color = Color("#2a2f60")
			sun.light_color = Color("#a8b8ff")
			sun.light_energy = 0.26
			env.ambient_light_color = Color("#8f9ad0")
			env.fog_light_color = Color("#4a5288")
	if sea == "winter" and tod != "night" and tod != "evening":
		sm.sky_top_color = Color("#b9cde6")
		sm.sky_horizon_color = Color("#eef3fb")
		env.ambient_light_color = Color("#eef4ff")
		sun.light_color = Color("#f2f6ff")
	_ambience = Node3D.new()
	_ambience.name = "Ambience"
	add_child(_ambience)
	if tod == "night":
		_ambience.add_child(_stars())
	_add_weather(24 if Settings.low_end() else 60)
	if sea == "summer" and (tod == "night" or tod == "evening"):
		_ambience.add_child(_fireflies(18 if Settings.low_end() else 36))

## 계절·기념일에 맞춰 흩날리는 것(눈·꽃잎·낙엽·하트 색 조각). 타이틀과 인게임·지도에서 함께 쓴다.
func _add_weather(n: int) -> void:
	var ev := Seasonal.event()
	match ev:
		"valentine":
			_ambience.add_child(_drift([Color("#ff8fb8"), Color("#ff5f6d"), Color("#ffd6e6")], n, -0.5, Vector2(0.24, 0.2), true))
			return
		"whiteday":
			_ambience.add_child(_drift([Color("#8fd8ff"), Color("#ffb3cf"), Color("#b8f08a")], n, -0.5, Vector2(0.22, 0.22), true))
			return
	match Seasonal.season():
		"spring": _ambience.add_child(_drift([Color("#ffc4dc"), Color("#ffe0ec")], n, -0.5, Vector2(0.26, 0.18), true))
		"autumn": _ambience.add_child(_drift([Color("#ff9a3d"), Color("#e8603a"), Color("#ffc94d")], n, -0.7, Vector2(0.3, 0.22), true))
		"winter": _ambience.add_child(_drift([Color.WHITE, Color("#f4f9ff")], n + n * 5 / 6, -0.45, Vector2(0.24, 0.24), false))

## 인게임·지도: 하늘·빛은 그대로 두고 흩날리는 것만 (전투가 잘 보이게 양을 줄임)
func _apply_weather_only() -> void:
	if Settings.get_v("fx_reduced") == true:
		return
	_sun_energy0 = sun.light_energy
	_sun_color0 = sun.light_color
	_ambience = Node3D.new()
	_ambience.name = "Ambience"
	add_child(_ambience)
	_add_weather(14 if Settings.low_end() else 30)

func _clear_ambience() -> void:
	if _ambience:
		_ambience.queue_free()
		_ambience = null
		sun.light_energy = _sun_energy0
		sun.light_color = _sun_color0

## 위에서 흩날리며 떨어지는 작은 조각(꽃잎·낙엽·눈)
func _drift(cols: Array, n: int, grav: float, sz: Vector2, flutter: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(10, 0.5, 5)
	p.position = Vector3(0, 7, -2)
	p.direction = Vector3(1, -0.2, 0.3)
	p.spread = 35.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0.15, grav, 0)
	if flutter:
		p.angular_velocity_min = -180.0
		p.angular_velocity_max = 180.0
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.tangential_accel_min = -0.3
		p.tangential_accel_max = 0.3
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, cols[0])
	g.set_color(1, cols[cols.size() - 1])
	if cols.size() > 2:
		g.add_point(0.5, cols[1])
	p.color_initial_ramp = g
	var q := QuadMesh.new()
	q.size = sz
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _soft_dot()
	q.material = m
	p.mesh = q
	return p

## 가장자리가 부드러운 동그라미 (꽃잎·눈·별 모양)
static var _dot_tex: Texture2D
static func _soft_dot() -> Texture2D:
	if _dot_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.6, Color(1, 1, 1, 0.95))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_dot_tex = t
	return _dot_tex

## 여름밤 반딧불: 섬 위에서 천천히 떠오르며 깜박임
func _fireflies(n: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(7, 0.6, 5)
	p.position = Vector3(0, 0.8, -1)
	p.direction = Vector3(0, 1, 0)
	p.spread = 60.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	p.gravity = Vector3.ZERO
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.5, 0))
	g.set_color(1, Color(1, 1, 0.5, 0))
	g.add_point(0.3, Color("#f4ff7a"))
	g.add_point(0.7, Color("#e8ff9a"))
	p.color_ramp = g
	var q := SphereMesh.new()
	q.radius = 0.05
	q.height = 0.1
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	return p

## 밤하늘 별: 멀리 둥글게 흩어 놓은 작은 점
func _stars() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color("#fff8d0")
	m.albedo_texture = _soft_dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	q.material = m
	mm.mesh = q
	var n := 90
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in n:
		var az := PI + rng.randf_range(-1.2, 1.2) # 카메라가 보는 쪽(섬 너머) 하늘
		var el := rng.randf_range(-0.13, 0.03) # 카메라가 내려다봐서, 섬 너머 보이는 하늘은 지평선 근처뿐
		var r := 50.0
		var pos := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * r
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.5, 1.4)), pos))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	return mi

# ───────────────────────── 장식 씬 ─────────────────────────
func _build_title_showcase() -> void:
	var ids := ["slime", "goblin", "skink", "bat", "turtle", "sphinx", "mummy", "spider", "lizardman"]
	var ev := Seasonal.event()
	if ev != "":
		# 기념일: 가운데 큰 장식(트리·잭오랜턴·초콜릿 집·사탕 집)을 두고 그 둘레에 동그랗게 모인다
		var c := Vector3(0, 0, -1.7)
		var cp := Island.centerpiece(ev)
		cp.position = c
		if ev == "christmas":
			cp.scale = Vector3.ONE * 0.82 # 별이 로고에 닿지 않게
		scene_root.add_child(cp)
		# 그 기념일 한정 스킨을 입은 유닛들을 앞쪽 잘 보이는 자리에 세운다
		var skins := {}
		for sk in Cosmetics.SKINS:
			if sk.src.get("season", "") == ev:
				skins[sk.unit] = sk.id
		var rest := ids.filter(func(id): return not skins.has(id))
		var feat: Array = skins.keys()
		# 작은 유닛은 앞쪽(3번 자리), 덩치 큰 유닛은 옆·뒤(1·7번) → 트리와 로봇을 가리지 않게
		feat.sort_custom(func(a, b): return float(Defs.unit(a).model.get("scale", 1.0)) < float(Defs.unit(b).model.get("scale", 1.0)))
		var slots := [3, 1, 7]
		var out: Array = []
		out.resize(9)
		for j in mini(feat.size(), slots.size()):
			out[slots[j]] = feat[j]
		var ri := 0
		for j in 9:
			if out[j] == null and ri < rest.size():
				out[j] = rest[ri]
				ri += 1
		ids = out.filter(func(x): return x != null)
		var r := 2.5
		for i in ids.size():
			var k := i if i < ids.size() / 2 else i + 1 # 맨 앞 가운데 자리는 비워 둠(로봇 자리)
			var a := lerpf(-2.55, 2.55, k / float(ids.size()))
			var v := _new_view("t%d" % i, ids[i], 1, skins.get(ids[i], ""))
			v.position = c + Vector3(sin(a) * r, UNIT_Y, cos(a) * r)
			v.show_card = false
			preview.append(v)
		avatar.position = c + Vector3(0, 0.25, r + 0.5)
		return
	for i in ids.size():
		var a := lerpf(-1.15, 1.15, i / float(ids.size() - 1))
		var v := _new_view("t%d" % i, ids[i], 1)
		v.position = Vector3(sin(a) * 3.6, UNIT_Y, cos(a) * 3.6 - 3.2)
		v.show_card = false
		preview.append(v)
	avatar.position = Vector3(0, 0.25, 1.6)

func _build_map() -> void:
	# 다섯 땅: 구름 바다 위 작은 섬들이 길로 이어진다
	var pts := [Vector3(-6.4, 0, 3.2), Vector3(-3.0, 0, -1.2), Vector3(0.6, 0, 2.6), Vector3(3.6, 0, -2.0), Vector3(6.6, 0, 2.0)]
	for i in Defs.SECTORS.size():
		var s: String = Defs.SECTORS[i]
		var isl := Island.build(s, 2.2, false, 20 + i)
		isl.position = pts[i]
		isl.scale = Vector3.ONE * 0.9
		scene_root.add_child(isl)
		var lab := Label3D.new()
		lab.text = tr("SECTOR_" + s)
		lab.font = Style.font()
		lab.font_size = 52
		lab.pixel_size = 0.012
		lab.outline_size = 16
		lab.modulate = Style.INK
		lab.outline_modulate = Color.WHITE
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.position = pts[i] + Vector3(0, 2.6, 1.6)
		scene_root.add_child(lab)
		var boss: Dictionary = Defs.BOSSES[i]
		var bv := Chibi.build_unit(boss.unit)
		bv.position = pts[i] + Vector3(0, 0.05, 0.2)
		bv.scale *= 1.3
		scene_root.add_child(bv)
	# 점선 길
	var b := Chibi.new()
	var p := b.begin("Path")
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[i + 1]
		for k in range(1, 9):
			var q := a.lerp(c, k / 9.0)
			b.part(p, "sphere:8", "#fff1dc", {"pos": q + Vector3(0, 0.05, 0), "scale": Vector3(0.14, 0.06, 0.14), "outline": false})
	scene_root.add_child(b.finish(0.0, false))
	var cl := Island.clouds(14, 9.5, -1.2, 11)
	scene_root.add_child(cl)

func _build_result() -> void:
	var me := Game.me()
	var b := Chibi.new()
	var p := b.begin("Podium")
	b.part(p, "cyl:24", "#ffd35c", {"pos": Vector3(0, 0.15, 0), "scale": Vector3(3.2, 0.3, 3.2)})
	b.part(p, "cyl:24", "#fff6d8", {"pos": Vector3(0, 0.33, 0), "scale": Vector3(2.9, 0.06, 2.9), "outline": false})
	scene_root.add_child(b.finish(0.03))
	var n: int = me.board.size()
	var back := n / 2
	for i in n:
		var u: Dictionary = me.board[i].unit
		var in_back := i < back
		var row_n := back if in_back else n - back
		var k := i if in_back else i - back
		var x := (k - (row_n - 1) / 2.0) * 1.15 + (0.0 if in_back else 0.3)
		var v := _new_view("r%d" % i, u.def, u.star, u.get("skin", ""))
		v.position = Vector3(x, 0.36, -0.9 if in_back else 0.5)
		v.show_card = false
		preview.append(v)
	avatar.visible = true
	avatar.position = Vector3(-2.6, 0.36, 1.6)

# ───────────────────────── 입력 (드래그 앤 드롭) ─────────────────────────
func _ground(sp: Vector2, y := UNIT_Y) -> Variant:
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	if absf(d.y) < 1e-4:
		return null
	var k := (y - o.y) / d.y
	if k < 0:
		return null
	return o + d * k

func _pick_view(sp: Vector2, list: Array) -> UnitView:
	var best: UnitView = null
	var bd := 1e9
	for v in list:
		var uv: UnitView = v
		if not uv.visible:
			continue
		var top := cam.unproject_position(uv.global_position + Vector3(0, uv.top_y() * 0.5, 0))
		var foot := cam.unproject_position(uv.global_position)
		var r := maxf(34.0, foot.distance_to(top) * 1.1)
		var d := sp.distance_to(top)
		if d < r and d < bd:
			bd = d
			best = uv
	return best

func nearest_slot(p: Vector3) -> Dictionary:
	var best := {}
	var bd := 0.75
	var me := Game.me()
	for r in Defs.BOARD_ROWS:
		for c in Defs.BOARD_COLS:
			var s := {"kind": "board", "hex": Vector2i(c, r)}
			var d := Vector2(p.x, p.z).distance_to(Vector2(slot_world(s).x, slot_world(s).z))
			if d < bd:
				bd = d
				best = s
	for i in Defs.BENCH_SIZE:
		var s := {"kind": "bench", "i": i}
		var w := slot_world(s)
		var d := Vector2(p.x, p.z).distance_to(Vector2(w.x, w.z))
		if d < bd:
			bd = d
			best = s
	if Game.phase == "combat" and not best.is_empty() and best.kind == "board":
		return {}
	return best

## 화면 좌표 sp 의 유닛 클릭/드래그 시작 (HUD 가 처리하지 않은 입력)
func _unhandled_input(e: InputEvent) -> void:
	if mode == "title" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_title_tap(e.position)
		return
	if mode != "game" or Game.players.is_empty():
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		var sp: Vector2 = e.position
		if Game.phase == "draft":
			# 누르면 상세정보 → [데려오기]로 확정. 이미 고른 유닛을 한 번 더 눌러도 확정
			var v := _pick_view(sp, draft_views)
			var idx := draft_views.find(v) if v else -1
			if idx >= 0 and idx == Game.draft_sel:
				Game.pick_draft(idx)
			else:
				Game.select_draft(idx)
			return
		var cands: Array = views.values()
		if Game.combat != null:
			cands.append_array(fviews.values().filter(func(x): return x.get_meta("fighter").team == Game.my_team))
		var v := _pick_view(sp, cands)
		if v == null:
			if Game.selected != "":
				Game.select("")
			return
		var uid: String = v.uid
		if v.has_meta("fighter"):
			# 전투 중 아군 → 원래 유닛 uid 로 선택
			uid = (v.get_meta("fighter") as Combat.Fighter).uid
			_click_unit(uid)
			return
		pressing = true
		press_pos = sp
		press_uid = uid
		get_viewport().set_input_as_handled()

func _input(e: InputEvent) -> void:
	if not pressing:
		return
	if e is InputEventMouseMotion:
		var sp: Vector2 = e.position
		if drag_uid == "" and sp.distance_to(press_pos) > 8.0:
			drag_uid = press_uid
		if drag_uid != "":
			var g = _ground(sp)
			if g != null:
				drag_pos = g
			over_shop = hud != null and hud.has_method("is_over_shop") and hud.is_over_shop(sp)
			var s := {} if over_shop else nearest_slot(drag_pos)
			if s != hover_slot:
				hover_slot = s
				slot_hover_changed.emit()
			hl.visible = not s.is_empty()
			if not s.is_empty():
				var w := slot_world(s)
				# 대기석 자리는 단상(윗면 ≈0.32) 위에 올려야 보인다
				hl.position = Vector3(w.x, 0.15 if s.kind == "board" else 0.33, w.z)
				hl.scale = Vector3.ONE if s.kind == "board" else Vector3(0.62, 1, 0.62)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		pressing = false
		hl.visible = false
		if drag_uid == "":
			_click_unit(press_uid)
		else:
			var uid := drag_uid
			drag_uid = ""
			if over_shop:
				Game.sell(uid)
			elif not hover_slot.is_empty():
				Game.move(uid, hover_slot)
			else:
				Game.select(uid)
			over_shop = false
			hover_slot = {}
			slot_hover_changed.emit()
		get_viewport().set_input_as_handled()

func _click_unit(uid: String) -> void:
	if hud and hud.has_method("pending_item") and hud.pending_item() >= 0:
		Game.equip(hud.pending_item(), uid)
		hud.clear_pending_item()
		return
	Game.select(uid)

func dragging_unit() -> Dictionary:
	if drag_uid == "":
		return {}
	var f := Game.find_unit(Game.me(), drag_uid)
	return f.get("unit", {})


## 시너지 패널 호버: 그 시너지 영향을 받는 내 유닛(보드 위)에 시너지 색 기둥. "" = 끔
func focus_trait(id: String) -> void:
	trait_focus = id
	_apply_trait_focus()

func _apply_hand_focus(board: Array) -> void:
	if Game.combat == null:
		var hand: Dictionary = Game.my_hand()
		var col := Color.html(Defs.HAND_BONUS[hand.type].color)
		var scoring: Array = hand.get("scoring", [])
		var on_board := {}
		for b in board:
			on_board[b.unit.uid] = true
		for uid in views:
			views[uid].set_pillar(col if on_board.has(uid) and uid in scoring else null)
	else:
		var hc := Color.html(Defs.HAND_BONUS[Game.combat.hands[Game.my_team].type].color)
		for fid in fviews:
			var f: Combat.Fighter = Game.combat.by_id(fid)
			fviews[fid].set_pillar(hc if f != null and f.alive and f.team == Game.my_team and f.scoring else null)

func _apply_trait_focus() -> void:
	var col = null
	var me := Game.me() if not Game.players.is_empty() else {}
	var board: Array = me.get("board", [])
	if trait_focus == "@hand": # 족보 패널: 족보에 참여한(점수 낸) 유닛만, 족보 색으로
		_apply_hand_focus(board)
		return
	if trait_focus in Defs.SUITS:
		col = Defs.SUIT_COLOR[trait_focus]
	elif trait_focus != "":
		col = Color.html(Defs.trait_def(trait_focus).color)
	var js := Synergy.joker_suit(board)
	var hit := func(def_id: String) -> bool:
		if col == null:
			return false
		var d := Defs.unit(def_id)
		var suit: String = js if d.suit == "W" else d.suit
		return suit == trait_focus or d.sector == trait_focus
	if Game.combat == null:
		var on_board := {}
		for b in board:
			on_board[b.unit.uid] = b.unit.def
		for uid in views:
			var v: UnitView = views[uid]
			v.set_pillar(col if on_board.has(uid) and hit.call(on_board[uid]) else null)
	else:
		for fid in fviews:
			var f: Combat.Fighter = Game.combat.by_id(fid)
			var v: UnitView = fviews[fid]
			v.set_pillar(col if f != null and f.alive and f.team == Game.my_team and hit.call(f.def) else null)
