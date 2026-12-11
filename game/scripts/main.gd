# 루트: 3D 월드 + UI 레이어(오버레이·HUD·화면) 조립, 화면 전환, 언어 전환, 목업 촬영 프리셋
extends Node

var world: World
var ui_root: Control
var overlay: Overlay
var hud: Hud
var screens: Screens
var tutorial: Tutorial
var options: Options
var codex: Codex
var talk: StoryTalk
var tex: TexCache

func _ready() -> void:
	_init_locale()
	# 시즌 2(전설 4마리 + 이레): 공개 전에는 개발 빌드에서만 켜짐. 배포판 미리보기는 ?s2=1, 개발에서 끄기는 --s2=0
	var s2 := _arg("s2") if _arg("s2") != "" else _web_query("s2")
	if s2 != "":
		Defs.set_season2(s2 != "0")
	elif Defs.SEASON2_OPEN or BuildInfo.BUILD == "dev":
		Defs.set_season2(true)
	# 시즌 3(용암 지대): 공개 전에는 개발 빌드에서만 켜짐. 배포판 미리보기는 ?s3=1, 개발에서 끄기는 --s3=0
	var s3 := _arg("s3") if _arg("s3") != "" else _web_query("s3")
	if s3 != "":
		Defs.set_season3(s3 != "0")
	elif Defs.SEASON3_OPEN or BuildInfo.BUILD == "dev":
		Defs.set_season3(true)
	if _arg("simhash") != "" or _web_query("simhash") != "": # 결정성 검사 (dev)
		print("SIMHASH ", load("res://scripts/dev/simhash.gd").run())
		if DisplayServer.get_name() == "headless":
			get_tree().quit()
			return
	if _arg("cb") == "1": # 촬영용: 색약 모드 (저장 안 함)
		Settings.values["colorblind"] = true
		Defs.apply_palette(true)
	if _arg("uitheme") != "":
		Style.THEME = _arg("uitheme").to_int()
	if _arg("card") != "":
		UnitView.card_style = _arg("card")
	tex = TexCache.new()
	tex.name = "TexCache"
	add_child(tex)
	world = World.new()
	world.name = "World"
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = Style.make_theme()
	layer.add_child(ui_root)
	# 툴팁 팝업은 창(root) 아래에 따로 뜨므로 ui_root 테마가 안 닿을 수 있다 → 툴팁 모양만 창에도 걸어 둔다
	var tip := Theme.new()
	tip.default_font = Style.font()
	tip.set_stylebox("panel", "TooltipPanel", Style.box(Color("#fffdf8"), Style.INK, 10, 2, 2))
	tip.set_color("font_color", "TooltipLabel", Style.INK)
	tip.set_font_size("font_size", "TooltipLabel", 16)
	get_tree().root.theme = tip
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay = Overlay.new()
	overlay.world = world
	world.overlay = overlay
	ui_root.add_child(overlay)
	hud = Hud.new()
	hud.world = world
	world.hud = hud
	ui_root.add_child(hud)
	tutorial = Tutorial.new()
	tutorial.hud = hud
	tutorial.world = world
	ui_root.add_child(tutorial)
	screens = Screens.new()
	screens.locale_requested.connect(set_locale)
	ui_root.add_child(screens)
	options = Options.new()
	options.locale_requested.connect(set_locale)
	talk = StoryTalk.new()
	ui_root.add_child(talk)
	codex = Codex.new()
	ui_root.add_child(codex)
	ui_root.add_child(options) # 설정·일시정지 창은 도감·대화보다 위
	screens.codex_requested.connect(func(): codex.open())
	screens.settings_requested.connect(options.open_settings)
	hud.pause_requested.connect(options.open_pause)
	Game.screen_changed.connect(_on_screen)
	get_viewport().size_changed.connect(_on_resized)
	_apply_ui_scale()
	_apply_safe_area()
	if _arg("autoplay") != "" or _web_query("autoplay") != "": # 웹: ?autoplay=1&auto_variant=endless&auto_god=1&auto_ts=4
		var ap: Node = load("res://scripts/dev/autoplay.gd").new()
		add_child(ap)
	if _arg("netbot") != "" or _web_query("netbot") != "": # 개발용: 온라인 자동 시험 (웹: ?netbot=1&server=ws://...)
		add_child(load("res://scripts/dev/net_bot.gd").new())
	var shot := _arg("shot") if _arg("shot") != "" else _web_query("shot") # 웹: ?shot=89 (개발용 재현)
	if shot != "":
		await get_tree().process_frame
		await Shots.apply(shot, self)
	else:
		_on_screen(Game.screen)
	if OS.get_environment("TUT_SHOTS") != "":
		add_child(load("res://scripts/dev/tut_run.gd").new())
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())

func _web_query(key: String) -> String:
	if not OS.has_feature("web"):
		return ""
	var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key, true)
	return str(q) if q != null else ""

func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	var e := OS.get_environment(key.to_upper())
	return e

func _init_locale() -> void:
	Style.korean_keep_all()
	var want := _arg("lang")
	if want == "" and OS.get_environment("SNAP_OUT") == "":
		want = str(Settings.get_v("lang")) # 설정에서 고른 언어(없으면 기기 언어)
	if want == "":
		var os_loc := OS.get_locale()
		if os_loc.begins_with("zh"):
			want = "zh_TW" if ("TW" in os_loc or "HK" in os_loc or "Hant" in os_loc) else "zh_CN"
		elif os_loc.substr(0, 2) in ["ko", "ja"]:
			want = os_loc.substr(0, 2)
		else:
			want = "en"
	TranslationServer.set_locale(want)

func set_locale(loc: String) -> void:
	TranslationServer.set_locale(loc)
	Settings.set_v("lang", loc)
	ui_root.theme = Style.make_theme()
	if get_tree().root.theme:
		get_tree().root.theme.default_font = Style.font()
	_on_screen(Game.screen)
	Game.changed.emit()

# ───── 화면 꽉 채우기 ─────
# 캔버스는 stretch=canvas_items + aspect=expand: 1600x900을 최소로 두고 긴 쪽으로 늘어남(검은 띠 없음).
# 노치/펀치홀/홈바가 있는 기기는 safe area 만큼 UI(HUD·화면)만 안쪽으로 들이고, 3D 배경은 끝까지 그린다.
var _resize_pending := false

func _on_resized() -> void:
	if _resize_pending:
		return
	_resize_pending = true
	await get_tree().process_frame
	_resize_pending = false
	_apply_ui_scale()
	_apply_safe_area()
	if Game.screen != "game":
		screens.show_screen(Game.screen) # 타이틀/지도/결과는 크기에 맞춰 다시 배치
	else:
		hud.refresh()

# ───── 폰 UI 크기 ─────
# 1600x900 기준 레이아웃을 6인치 폰에 그대로 줄이면 글자가 1~2mm까지 작아진다.
# 화면 짧은 변의 실제 길이(인치)로 UI 배율을 정한다: 폰 ≈1.5배(캔버스 높이 600), 큰 태블릿·PC 1배.
var ui_scale := 1.0

func _apply_ui_scale() -> void:
	var f := _wanted_ui_scale()
	if absf(f - ui_scale) < 0.01 and absf(get_tree().root.content_scale_factor - f) < 0.01:
		return
	ui_scale = f
	get_tree().root.content_scale_factor = f

func _wanted_ui_scale() -> float:
	var forced := _arg("uiscale")
	if forced != "":
		return clampf(forced.to_float(), 0.75, 2.0)
	var short_in := _short_side_inches()
	if short_in <= 0.0:
		return 1.0
	# 짧은 변 2.8인치(폰) → 1.75배, 5.5인치(큰 태블릿) 이상 → 1배 (폰 가로 화면에서 글자·터치 영역을 키움)
	var f := clampf(remap(short_in, 2.8, 5.5, 1.75, 1.0), 1.0, 1.75)
	# 화면비가 좁은 폰(16:9 등)은 캔버스 폭이 1100 아래로 줄면 상점 카드 5장이 안 들어가므로 그만큼만 키운다
	var win := Vector2(DisplayServer.window_get_size())
	if win.x > 0 and win.y > 0:
		var canvas_h := 900.0 if win.x / win.y >= 1600.0 / 900.0 else 1600.0 * win.y / win.x
		f = minf(f, maxf(1.0, canvas_h * win.x / win.y / 1100.0))
	return f

## 화면 짧은 변의 대략적인 실제 길이(인치). 모르면 0(배율 1).
func _short_side_inches() -> float:
	if OS.has_feature("web"):
		var js := "(function(){var c=window.matchMedia&&matchMedia('(pointer: coarse)').matches;" \
			+ "return c?Math.min(innerWidth,innerHeight):0;})()"
		var css = JavaScriptBridge.eval(js, true)
		if css == null or float(css) <= 0.0:
			return 0.0 # 마우스 기기(PC)
		return float(css) / 150.0 # 폰·태블릿 CSS px ≈ 150/인치
	if OS.has_feature("mobile"):
		var dpi := DisplayServer.screen_get_dpi()
		var sz := DisplayServer.screen_get_size()
		if dpi <= 0:
			return 0.0
		return minf(sz.x, sz.y) / float(dpi)
	return 0.0

## 안전 영역 여백(캔버스 단위): 왼·위·오른·아래. 테스트용으로 --safe=l,t,r,b (캔버스 px) 지정 가능.
func safe_insets() -> Array[float]:
	var forced := _arg("safe")
	if forced != "":
		var parts := forced.split(",")
		if parts.size() == 4:
			return [parts[0].to_float(), parts[1].to_float(), parts[2].to_float(), parts[3].to_float()]
	var none: Array[float] = [0.0, 0.0, 0.0, 0.0]
	if not OS.has_feature("mobile"):
		return none
	var win := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var canvas := ui_root.get_viewport_rect().size
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return none
	var k := canvas / win
	return [maxf(0, safe.position.x * k.x), maxf(0, safe.position.y * k.y),
		maxf(0, (win.x - safe.end.x) * k.x), maxf(0, (win.y - safe.end.y) * k.y)]

func _apply_safe_area() -> void:
	var ins := safe_insets()
	for c: Control in [hud, screens, codex, talk]:
		c.offset_left = ins[0]
		c.offset_top = ins[1]
		c.offset_right = -ins[2]
		c.offset_bottom = -ins[3]

func _on_screen(s: String) -> void:
	world.set_mode(s)
	hud.visible = s == "game"
	overlay.visible = s == "game"
	screens.show_screen(s)
	if s != "title" and codex.visible:
		codex.close()
	if s == "game":
		hud.refresh()
