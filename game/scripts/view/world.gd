# 3D 월드: 하늘·조명·카메라·섬·헥스 보드·유닛 동기화·전투 재생·드래그 앤 드롭·드래프트 회전목마
# 모드: "title" | "map" | "game" | "result"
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
var hl: MeshInstance3D          # 드래그 대상 칸 하이라이트
var avatar: Node3D
var opp_avatar: Node3D

var views := {}                 # uid → UnitView (내 보드/벤치)
var fviews := {}                # fighter id → UnitView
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

	avatar = Chibi.build_avatar("#ff5fa2")
	add_child(avatar)

	Game.changed.connect(_on_changed)
	Game.combat_started.connect(_on_combat_started)
	Game.combat_finished.connect(_on_combat_finished)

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
	island = Island.build(s, 9.0, mode == "game", 7 + Defs.SECTORS.find(s))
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
	for c in scene_root.get_children():
		c.queue_free()
	_clear_views()
	board_root.visible = m == "game"
	avatar.visible = m == "game" or m == "title"
	if opp_avatar:
		opp_avatar.queue_free()
		opp_avatar = null
	match m:
		"title":
			set_sector("meadow")
			_build_title_showcase()
		"map":
			set_sector("meadow")
			if island:
				island.visible = false
			_build_map()
		"game":
			set_sector(Defs.sector_for_stage(Game.stage))
			avatar.position = Vector3(-5.6, 0.15, 3.2)
			_on_changed()
		"result":
			set_sector(Defs.sector_for_stage(Game.stage))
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
	# 하이라이트 칸
	hl = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = Hex.SIZE * 0.9
	cm.bottom_radius = Hex.SIZE * 0.9
	cm.height = 0.04
	cm.radial_segments = 6
	hl.mesh = cm
	hl.rotation.y = PI / 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#ffe28a")
	hl.material_override = m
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

func _new_view(uid: String, def_id: String, star: int) -> UnitView:
	var v := UnitView.new()
	units_root.add_child(v)
	v.setup(uid, def_id, star)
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
	set_sector(Defs.sector_for_stage(Game.stage))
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
			v = _new_view(uid, w.unit.def, w.unit.star)
			v.position = pos
			views[uid] = v
		v.target = pos
		v.extra_scale = BENCH_SCALE if slot.kind == "bench" else 1.0
		v.set_meta("items", w.unit.items)
		v.set_meta("slot", slot)
		v.set_ring(ring_col if uid in scoring else null)
	_sync_preview()
	_sync_draft()

func _sync_preview() -> void:
	# 준비 단계: 야생/보스 라운드면 상대 진영 미리보기
	var key := ""
	if Game.combat == null and Game.phase == "planning" and Game.info.kind != "pvp":
		key = "%d-%d" % [Game.stage, Game.round]
	if key == _preview_key:
		return
	_preview_key = key
	for v in preview: v.queue_free()
	preview.clear()
	if key == "":
		return
	var placed: Array
	var is_boss: bool = Game.info.kind == "boss"
	if is_boss:
		placed = Game.boss_board(Defs.boss_for_stage(Game.stage))
	else:
		placed = Game.creep_board(Game.info.round)
	for i in placed.size():
		var b: Dictionary = placed[i]
		var v := _new_view(b.unit.uid, b.unit.def, b.unit.star)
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
			var pos := Vector3(cos(a) * 3.4, UNIT_Y, sin(a) * 2.0 - 0.55)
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
		var v := _new_view("f%d" % f.id, f.def, f.star)
		var p := f.world_pos()
		v.position = Vector3(p.x, UNIT_Y, p.y)
		v.extra_scale = 1.55 if f.is_boss else 1.0
		v.facing = PI if f.team == 0 else 0.0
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
				_emote(f, "♪" if f.team == 0 else "💢")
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

func _emote(f: Combat.Fighter, s: String) -> void:
	if overlay: overlay.floater(s, _fpos(f, 1.9), Color.WHITE, 26, 1.0)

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
			if b: fx.shock(_fpos(b, 0.12), 1.1)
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
			var col := Color("#ffd35c") if ev.crit else (Color("#c48aff") if ev.magic else (Color("#ff8a8a") if f.team == 0 else Color.WHITE))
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
			if va: va.cast()
			# 스킬 종류별 소리 + 몸집에 따른 높낮이, 아군은 기합 옹알이
			Audio.sfx("sk_" + str(ev.get("kind", "strike")), clampf(sqrt(Audio.voice_pitch(a.def)), 0.85, 1.2), 0.0, 90)
			if a.team == 0 or c.by_id(ev.src).is_boss:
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
			if f.team == 0: _emote(f, "💧")
			# 마지막 한 방: 그 팀이 전멸했으면 잠깐 느리게 + 그쪽으로 살짝 확대
			if not c.fighters.any(func(x): return x.team == f.team and x.alive):
				_zoom(_fpos(f, 0.4), 1.1)
				_kick(0.1)
				_slowmo()
			fx.poof(_fpos(f, 0.4), "#ffb8d8" if f.team == 0 else "#c8b8ff")
		"revive":
			var f := c.by_id(ev.dst)
			if f == null:
				return
			var v: UnitView = fviews.get(f.id)
			if v: v.revive()
			Audio.sfx("revive")
			fx.ring(_fpos(f, 0.2), 1.1, "#7ff6ff")
			if overlay: overlay.floater(tr("FX_REVIVE"), _fpos(f, 1.6), Color("#7ff6ff"), 24)
		"gold":
			var f := c.by_id(ev.src)
			if f and overlay: overlay.floater("+1🪙", _fpos(f, 1.5), Color("#ffd35c"), 24)

# ───────────────────────── 프레임 ─────────────────────────
func _process(dt: float) -> void:
	t += dt
	_update_camera(dt)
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
		avatar.position = Vector3(0, 0.25 + sin(t * 2.0) * 0.1, 1.6)
		avatar.rotation.y = sin(t * 0.8) * 0.3
		for v in preview:
			v.facing = sin(t * 0.6 + v.phase_off) * 0.25
	elif mode == "result":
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
		"map":
			# 섬들을 화면 위쪽으로: 아래 모드 카드가 섬을 가리지 않게
			cam.position = Vector3(0, 19.0 * dist, 13.0 * dist + 1.9)
			cam.look_at(Vector3(0, 0, 1.4))
		"result":
			cam.position = Vector3(0, 7.0 * dist, 12.8 * dist)
			cam.look_at(Vector3(0, 0.8, 0))

# ───────────────────────── 장식 씬 ─────────────────────────
func _build_title_showcase() -> void:
	var ids := ["slime", "goblin", "skink", "bat", "turtle", "sphinx", "mummy", "spider", "lizardman"]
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
		var v := _new_view("r%d" % i, u.def, u.star)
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
			cands.append_array(fviews.values().filter(func(x): return x.get_meta("fighter").team == 0))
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
				hl.position = Vector3(w.x, 0.15 if s.kind == "board" else 0.14, w.z)
				hl.scale = Vector3.ONE if s.kind == "board" else Vector3(0.7, 1, 0.7)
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
