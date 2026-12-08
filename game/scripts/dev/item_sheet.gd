# 개발용: 아이템 아이콘 시트 (예전 이모지 ↔ 새 아이콘 1~3단계, 큰/작은 크기)
extends Control

const OLD := {"dagger": "🔪", "staff": "🪄", "vest": "🦺", "cloak": "🧣", "belt": "🎗", "feather": "🪶", "tear": "💧", "coin": "🪙"}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			TranslationServer.set_locale(a.substr(7))
	Style.korean_keep_all()
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#fdf3f8")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 28)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 4)
	v.add_child(grid)
	for h in ["", "OLD", "1", "2  (1+1)", "3  (2+2)", "S", ""]:
		grid.add_child(Style.label(h, 18, Style.INK_SOFT))
	for it in Defs.ITEMS:
		var b: String = it.id
		var n := VBoxContainer.new()
		n.add_theme_constant_override("separation", -2)
		n.add_child(Style.label(tr("ITEM_" + b), 20, Style.INK))
		n.add_child(Style.label(Defs.item_desc(b), 15, Style.INK_SOFT))
		n.custom_minimum_size.x = 210
		grid.add_child(n)
		var o := Style.label(OLD[b], 44, Style.INK)
		grid.add_child(o)
		for t in [1, 2, 3]:
			grid.add_child(ItemIcon.make(Defs.item_id(b, t), 74))
		var small := HBoxContainer.new()
		for t in [1, 2, 3]:
			small.add_child(ItemIcon.make(Defs.item_id(b, t), 24))
		small.alignment = BoxContainer.ALIGNMENT_CENTER
		grid.add_child(small)
		var up := Defs.item_id(b, 3)
		grid.add_child(Style.label("→ " + Defs.item_name(up) + "  " + Defs.item_desc(up), 15, Style.INK_SOFT))
