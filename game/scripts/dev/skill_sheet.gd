# 개발용: 스킬 연출 시안 비교 영상 — 한 유닛의 시안 A/B/C 를 나란히 크게, 차례로 시전(소리 포함) → 다음 유닛.
# 실행: --sector=meadow|desert|forest|cave|swamp|legend|lava  /  --sector=skins (기본 vs 스킨 입은 모습)
#       --units=goblin,troll (원하는 유닛만)
#       --picked (확정된 시안만, 한 화면에 세 유닛씩 / --sector=all 이면 전 지역)
# 녹화: --write-movie out.avi --fixed-fps 30 (끝나면 저절로 종료)
extends Node3D

const GAP := 2.9
const STEP := 1.35     # 한 칸 시전 간격(초)

var fx: Fx
var cam: Camera3D
var title: Label
var pages: Array = []  # [{title, slots: [[def, skin, variant, label]]}]
var page := -1
var slots: Array = []  # 현재 칸 {view, a, b, def, skin, v, label, mark}
var t := 0.0
var queue: Array = []  # 시전 대기 (칸 번호)
var t_next := 0.0
var quit_at := -1.0

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	var sector := "meadow"
	var only: Array = []
	var lang := "ko"
	var picked := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sector="):
			sector = a.substr(9)
		elif a.begins_with("--units="):
			only = a.substr(8).split(",")
		elif a == "--picked":
			picked = true
		elif a.begins_with("--lang="):
			lang = a.substr(7)
	TranslationServer.set_locale(lang)
	Cosmetics._ensure()
	Cosmetics.save_enabled = false
	_env()
	fx = Fx.new()
	add_child(fx)
	if sector == "skins":
		for sk in Cosmetics.ordered():
			var un := Defs.unit_name(sk.unit) if sk.unit != Defs.WILD_ID else tr("NAME_WILDY")
			var season := SkillFx.season_of(sk.id)
			pages.append({"title": "%s — %s%s" % [un, tr("SKIN_" + sk.id), ("  (%s)" % tr("SEASON_" + season)) if season != "" else ""],
				"slots": [[sk.unit, "", int(SkillFx.PICK.get(sk.unit, 0)), "기본 모습"], [sk.unit, sk.id, 0, "스킨 전용: %s\n(+ 처치 연출)" % str(SkillFx.SKIN_STYLES.get(sk.id, {}).get("n", ""))]]})
	else:
		if sector == "legend": # 시즌 2: 전설 4마리 + 이레
			Defs.set_season2(true)
		if sector == "lava": # 시즌 3: 용암 지대
			Defs.set_season3(true)
		var defs: Array = Defs.units.filter(func(d): return d.sector == sector or sector == "all").map(func(d): return d.id)
		if sector == "legend":
			defs.append(Defs.IRRY_ID)
		if sector == "swamp" or sector == "all":
			defs.append(Defs.WILD_ID)
		if not only.is_empty():
			defs = Array(only)
		if picked:
			var ss: Array = []
			for id in defs:
				var v: int = int(SkillFx.PICK.get(id, 0))
				var un := Defs.unit_name(id) if id != Defs.WILD_ID else tr("NAME_WILDY")
				ss.append([id, "", v, "%s\n%s  %s" % [un, "ABC"[v], SkillFx.variants(id)[v].n]])
				if ss.size() == 3 or id == defs[-1]:
					pages.append({"title": "확정 시안", "slots": ss})
					ss = []
			defs = []
		for id in defs:
			var st: Array = SkillFx.variants(id)
			var un := Defs.unit_name(id) if id != Defs.WILD_ID else tr("NAME_WILDY")
			var ss: Array = []
			for v in st.size():
				ss.append([id, "", v, "%s  %s" % ["ABC"[v], st[v].n]])
			pages.append({"title": "%s — %s" % [un, tr("UNIT_" + id + "_SKILL")], "slots": ss})
	var cl := CanvasLayer.new()
	add_child(cl)
	title = Label.new()
	title.add_theme_font_override("font", Style.font())
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Style.INK)
	title.add_theme_color_override("font_outline_color", Color.WHITE)
	title.add_theme_constant_override("outline_size", 12)
	title.position = Vector2(40, 26)
	cl.add_child(title)
	_next_page()

func _next_page() -> void:
	for s in slots:
		(s.view as Node).queue_free()
		(s.label as Node).queue_free()
		(s.markn as Node).queue_free()
	slots.clear()
	fx.clear()
	page += 1
	if page >= pages.size():
		quit_at = t + 0.3
		return
	var pg: Dictionary = pages[page]
	title.text = pg.title
	var n: int = (pg.slots as Array).size()
	for i in n:
		var e: Array = pg.slots[i]
		var pos := Vector3((i - (n - 1) / 2.0) * GAP, 0, -0.6)
		var v := UnitView.new()
		v.show_card = false
		v.setup("p%d_%d" % [page, i], e[0], 1, e[1])
		v.position = pos
		v.facing = 0.0
		add_child(v)
		var tgt := pos + Vector3(0, 0, 1.7)
		var mark := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.26
		tm.outer_radius = 0.34
		mark.mesh = tm
		mark.scale = Vector3(1, 0.2, 1)
		mark.position = tgt + Vector3(0, 0.02, 0)
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.albedo_color = Color("#ffb8b8")
		mark.material_override = mm
		add_child(mark)
		var l := Label3D.new()
		l.text = e[3]
		l.font = Style.font()
		l.font_size = 34
		l.outline_size = 12
		l.modulate = Style.INK
		l.outline_modulate = Color.WHITE
		l.pixel_size = 0.0062
		l.width = 360
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = tgt + Vector3(0, 0.0, 0.75)
		l.no_depth_test = true
		add_child(l)
		slots.append({"view": v, "a": pos, "b": tgt, "def": e[0], "skin": e[1], "v": e[2], "label": l, "mark": mm, "markn": mark})
		queue.append(i)
	t_next = t + 0.6

func _env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#cfeeff")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffffff")
	env.ambient_light_energy = 0.6
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.45, 0)
	sun.light_energy = 1.05
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 30)
	floor_.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#bfe3a0")
	floor_.material_override = fm
	add_child(floor_)
	cam = Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0, 4.1, 8.3)
	cam.current = true
	add_child(cam)
	cam.look_at(Vector3(0, 0.75, 0.45))

func _process(dt: float) -> void:
	t += dt
	if quit_at >= 0.0:
		if t > quit_at:
			get_tree().quit()
		return
	if t < t_next:
		return
	if queue.is_empty():
		_next_page()
		return
	var i: int = queue.pop_front()
	var ce: Dictionary = slots[i]
	for o in slots:
		(o.mark as StandardMaterial3D).albedo_color = Color("#ffb8b8")
	(ce.mark as StandardMaterial3D).albedo_color = Color("#ff9f1c")
	SkillFx.force_variant = int(ce.v)
	SkillFx.play(fx, ce.view, ce.a, ce.b, ce.def, ce.skin)
	SkillFx.force_variant = -1
	var extra := 0.0
	if ce.skin != "": # 처치 연출 미리보기
		var bpos: Vector3 = ce.b
		var sk: String = ce.skin
		get_tree().create_timer(1.0, false).timeout.connect(func(): SkillFx.kill_fx(fx, bpos, sk))
		extra = 0.9
	t_next = t + STEP + extra + (0.5 if queue.is_empty() else 0.0)
	if OS.get_environment("SHEET_BURST") != "" and not queue.is_empty(): # 촬영용: 한 쪽의 시안을 한꺼번에 시전
		t_next = t
