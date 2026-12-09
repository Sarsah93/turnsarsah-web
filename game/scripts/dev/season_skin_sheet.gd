# 개발용: 시즌 한정 스킨 시안 시트 — 시즌마다 후보 3마리 × [기본 + 시안 5개]
# 실행: --season=christmas|halloween|valentine|whiteday
extends Control

const CELL := 210

const CANDIDATES := {
	"christmas": [
		["goblin_archer", [
			["산타 요정", {"hood": "", "acc": ["elf_hat"], "accent": "#e0404a", "eyes": "happy", "marks": ["blush"]}],
			["사탕지팡이 요정", {"hood": "#e0404a", "accent": "#ffffff", "weapon": "candy_cane", "acc": ["holly"]}],
			["선물 포장 요정", {"hood": "#3fa05a", "accent": "#ffd35c", "acc": ["ribbon"], "ribbon_color": "#e0404a"}],
			["눈꽃 요정", {"skin": "#bfeed0", "hood": "#d8eeff", "accent": "#8fb8e0", "acc": ["sparkles"], "acc_color": "#ffffff", "eyes": "sparkle"}],
			["루돌프 요정", {"hood": "", "skin": "#a8dd88", "acc": ["antlers", "rednose"], "eyes": "big"}],
		]],
		["sand_golem", [
			["눈사람", {"skin": "#f4f8ff", "accent": "#d8e6f5", "eyes": "dot", "acc": ["tophat", "carrot_nose", "scarf"]}],
			["산타 눈사람", {"skin": "#f4f8ff", "accent": "#d8e6f5", "eyes": "dot", "acc": ["santa", "carrot_nose", "scarf"], "scarf_color": "#3fa05a"}],
			["진저브레드", {"skin": "#c07a3e", "accent": "#8a5228", "eyes": "dot", "mouth": "grin", "acc": ["icing", "bowtie"]}],
			["트리 골렘", {"skin": "#3f8a52", "accent": "#2f6a3a", "acc": ["lights", "star_top"]}],
			["얼음 골렘", {"skin": "#aee0f5", "accent": "#e8f8ff", "acc": ["gems", "scarf"], "acc_color": "#ffffff", "scarf_color": "#5a7fd1"}],
		]],
		["cave_bear", [
			["산타 곰", {"accent": "#e0404a", "acc": ["santa", "beard"]}],
			["북극곰", {"skin": "#f4f6ff", "accent": "#c8d8f0", "eyes": "big", "acc": ["scarf"]}],
			["루돌프 곰", {"skin": "#b07a4a", "eyes": "big", "acc": ["antlers", "rednose"]}],
			["잠꾸러기 곰", {"skin": "#c89a70", "eyes": "sleepy", "marks": ["blush"], "acc": ["santa"], "santa_color": "#5a7fd1"}],
			["털모자 곰", {"acc": ["beanie", "scarf"], "acc_color": "#3fa05a"}],
		]],
	],
	"halloween": [
		["mummy", [
			["호박 미라", {"bandage_color": "#fff0d8", "accent": "#ff8a2a", "acc": ["pumpkin_hat"]}],
			["마녀 미라", {"acc": ["witch_hat"]}],
			["프랑켄 미라", {"skin": "#a8d890", "bandage_color": "#e8e0c8", "eyes": "half", "acc": ["bolts", "stitches"]}],
			["유령 미라", {"skin": "#f4f0ff", "bandage_color": "#e6dcff", "acc": ["wisps"]}],
			["캔디콘 미라", {"bandage_color": "#ffd35c", "accent": "#ff8a2a", "eyes": "happy", "acc": ["candy_corn"]}],
		]],
		["bat", [
			["뱀파이어 박쥐", {"skin": "#3a2a4a", "accent": "#d0304a", "eyes": "glow", "mouth": "fang", "acc": ["collar"]}],
			["호박 박쥐", {"skin": "#ff8a2a", "accent": "#3a2a4a", "eyes": "glow", "acc": ["stem"]}],
			["마녀 박쥐", {"acc": ["witch_hat"], "witch_color": "#2a2438", "band_color": "#a8f070"}],
			["해골 박쥐", {"skin": "#f0ead8", "accent": "#2a2438", "eyes": "glow", "acc": ["bowtie"], "bowtie_color": "#ff8a2a"}],
			["사탕 박쥐", {"skin": "#8a5ad8", "accent": "#ffd35c", "eyes": "sparkle", "acc": ["candy_corn"]}],
		]],
		["wraith", [
			["잭오 유령", {"skin": "#ffcf8a", "hood": "#ff8a2a", "accent": "#ffd35c", "acc": ["stem"]}],
			["마녀 유령", {"hood": "#6a3aa8", "acc": ["witch_hat"], "witch_color": "#3a2a4a", "band_color": "#ff8a2a"}],
			["도깨비불 유령", {"skin": "#e0d4ff", "hood": "#b48cff", "acc": ["wisps"]}],
			["꼬마 악마 유령", {"skin": "#ff8a9a", "hood": "#d0304a", "horns": "small", "mouth": "fang", "acc": ["sparkles"], "acc_color": "#ff5f6d"}],
			["사탕 유령", {"skin": "#ffffff", "hood": "#f4f4ff", "eyes": "big", "mouth": "o", "marks": ["blush"], "acc": ["candy_corn"]}],
		]],
	],
	"valentine": [
		["slime", [
			["초코 슬라임", {"skin": "#8a5232", "accent": "#c08060", "acc": ["sprinkles"]}],
			["하트 슬라임", {"skin": "#ff6f8e", "accent": "#ffd1dc", "eyes": "happy", "acc": ["hearts_orbit"]}],
			["딸기초코 슬라임", {"skin": "#ffb3cf", "accent": "#fff0f6", "acc": ["choco_drip", "cherry"]}],
			["리본 슬라임", {"skin": "#ffd6e6", "accent": "#ffffff", "marks": ["blush"], "acc": ["ribbon"]}],
			["장미 슬라임", {"skin": "#ff8fa8", "accent": "#ffe0ea", "eyes": "sparkle", "acc": ["rose"]}],
		]],
		["vulture", [
			["큐피드", {"skin": "#fff0f6", "accent": "#ffb3d1", "acc": ["halo", "heart_clip"]}],
			["러브버드", {"skin": "#ff8fb8", "accent": "#ffe0ee", "eyes": "happy", "acc": ["hearts_orbit"]}],
			["신사 독수리", {"acc": ["tophat", "bowtie"], "band_color": "#ff5f8a", "bowtie_color": "#ff5f8a"}],
			["초콜릿 독수리", {"skin": "#7a4a2e", "accent": "#ffd6b0", "acc": ["ribbon"]}],
			["흰 장미 독수리", {"skin": "#c84a5a", "accent": "#ffd6e6", "acc": ["rose"], "rose_color": "#ffffff"}],
		]],
		["slann", [
			["장미 왕자", {"accent": "#ff5f8a", "acc": ["rose"]}],
			["하트 왕", {"crown_color": "#ff8fb8", "weapon": "heart_wand", "acc": ["hearts_orbit"]}],
			["초콜릿 슬란", {"skin": "#a8744a", "accent": "#ffd6e6", "weapon": "heart_wand"}],
			["신사 슬란", {"accent": "#2a2438", "acc": ["bowtie"], "bowtie_color": "#ff5f8a", "eyes": "happy"}],
			["큐피드 슬란", {"skin": "#ffd0a0", "accent": "#ff9ec4", "hat": "", "weapon": "bow", "acc": ["halo"]}],
		]],
	],
	"whiteday": [
		["wild_bot", [
			["롤리팝 봇", {"accent": "#ff7ab8", "acc": ["lolly"]}],
			["마카롱 봇", {"skin": "#fff0f6", "accent": "#b8e8d0", "acc": ["macaron"]}],
			["솜사탕 봇", {"accent": "#c4a8ff", "acc": ["cotton_candy"]}],
			["화이트 리본 봇", {"skin": "#ffffff", "accent": "#8fd0ff", "acc": ["ribbon"], "ribbon_color": "#8fd0ff"}],
			["스프링클 봇", {"skin": "#fff6e0", "accent": "#ffb627", "acc": ["sprinkles"]}],
		]],
		["sand_snake", [
			["우유 사탕 뱀", {"skin": "#ffffff", "accent": "#ff9ec4", "acc": ["sprinkles"]}],
			["민트 캔디 뱀", {"skin": "#b8f0d8", "accent": "#ffffff", "acc": ["ribbon"], "ribbon_color": "#5ac8a0"}],
			["젤리 뱀", {"skin": "#ff9ec4", "accent": "#ffe066", "eyes": "sparkle", "acc": ["sparkles"], "acc_color": "#ffffff"}],
			["마시멜로 뱀", {"skin": "#fff8f0", "accent": "#ffd6e6", "eyes": "happy", "marks": ["blush"], "acc": ["cherry"]}],
			["롤리팝 뱀", {"skin": "#c4a8ff", "accent": "#ffb3d9", "acc": ["lolly"], "lolly_color": "#5ac8e0"}],
		]],
		["skink", [
			["롤리팝 스킹크", {"skin": "#ffb3d1", "accent": "#ffffff", "weapon": "lollipop"}],
			["마카롱 스킹크", {"skin": "#b8e8d0", "accent": "#ffffff", "weapon": "lollipop", "acc": ["macaron"], "macaron_color": "#ffb3d1"}],
			["솜사탕 스킹크", {"skin": "#c8d8ff", "accent": "#ffb3d9", "acc": ["cotton_candy"]}],
			["화이트초코 스킹크", {"skin": "#fff3e0", "accent": "#ffb3cf", "weapon": "lollipop", "acc": ["sprinkles"]}],
			["사탕 리본 스킹크", {"skin": "#ffe066", "accent": "#ff7ab8", "eyes": "happy", "acc": ["ribbon"], "ribbon_color": "#5ac8e0"}],
		]],
	],
}

const TITLES := {"christmas": "크리스마스", "halloween": "할로윈", "valentine": "발렌타인데이", "whiteday": "화이트데이"}

func _ready() -> void:
	TranslationServer.set_locale("ko")
	var season := "christmas"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--season="):
			season = a.get_slice("=", 1)
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#fff3fa")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(16, 8)
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	v.add_child(Style.label("%s 시즌 스킨 시안" % TITLES[season], 30, Style.INK))
	for row in CANDIDATES[season]:
		var uid: String = row[0]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		v.add_child(h)
		h.add_child(_cell(uid, {}, tr("UNIT_" + uid) + " (기본)", Style.INK))
		var i := 0
		for opt in row[1]:
			i += 1
			h.add_child(_cell(uid, opt[1], "%d. %s" % [i, opt[0]], Style.PINK))

func _cell(uid: String, over: Dictionary, label: String, col: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL * 2, CELL * 2)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.42
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 0.8
	vp.add_child(sun)
	var d: Dictionary = Defs.unit(uid)
	var spec: Dictionary = d.model.duplicate()
	spec.merge(over, true)
	var model := Chibi.build(spec)
	var s: float = d.model.get("scale", 1.0)
	model.scale = Vector3.ONE * s
	model.rotation.y = 0.35
	vp.add_child(model)
	# 장식(모자·날개)까지 포함한 실제 크기로 맞춰 찍는다
	var bb := _bounds(model, model.transform, AABB())
	var c := bb.get_center()
	var ext := maxf(bb.size.y, bb.size.x * 0.9) * 0.5 + 0.06
	var cam := Camera3D.new()
	cam.fov = 30
	var dist := ext / tan(deg_to_rad(15.0))
	cam.position = c + Vector3(0, dist * 0.25, dist)
	vp.add_child(cam)
	cam.look_at(c)
	var tr_ := TextureRect.new()
	tr_.texture = vp.get_texture()
	tr_.custom_minimum_size = Vector2(CELL, CELL)
	tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(tr_)
	var l := Style.label(label, 17, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = CELL
	box.add_child(l)
	return box

func _bounds(n: Node, xf: Transform3D, acc: AABB) -> AABB:
	# 아직 트리 밖이라 global_transform 대신 변환을 직접 누적
	if n is VisualInstance3D:
		var b: AABB = xf * (n as VisualInstance3D).get_aabb()
		acc = b if acc.size == Vector3.ZERO else acc.merge(b)
	for ch in n.get_children():
		if ch is Node3D:
			acc = _bounds(ch, xf * (ch as Node3D).transform, acc)
	return acc
