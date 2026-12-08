# 루트: 3D 월드 + UI 레이어(오버레이·HUD·화면) 조립, 화면 전환, 언어 전환, 목업 촬영 프리셋
extends Node

var world: World
var ui_root: Control
var overlay: Overlay
var hud: Hud
var screens: Screens
var tex: TexCache

func _ready() -> void:
	_init_locale()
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
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay = Overlay.new()
	overlay.world = world
	world.overlay = overlay
	ui_root.add_child(overlay)
	hud = Hud.new()
	hud.world = world
	world.hud = hud
	ui_root.add_child(hud)
	screens = Screens.new()
	screens.locale_requested.connect(set_locale)
	ui_root.add_child(screens)
	Game.screen_changed.connect(_on_screen)
	var shot := _arg("shot")
	if shot != "":
		await get_tree().process_frame
		await Shots.apply(shot, self)
	else:
		_on_screen(Game.screen)
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())

func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	var e := OS.get_environment(key.to_upper())
	return e

func _init_locale() -> void:
	var want := _arg("lang")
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
	ui_root.theme = Style.make_theme()
	_on_screen(Game.screen)
	Game.changed.emit()

func _on_screen(s: String) -> void:
	world.set_mode(s)
	hud.visible = s == "game"
	overlay.visible = s == "game"
	screens.show_screen(s)
	if s == "game":
		hud.refresh()
