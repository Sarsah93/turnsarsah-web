# 개발용: 꾸미기 스킨 시트 — 칸마다 [기본 | 스킨] 썸네일과 스킨 이름·얻는 방법
extends Control

const CELL := 150

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	var tc := TexCache.new()
	add_child(tc)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#fff3fa")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.position = Vector2(16, 12)
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for s in Cosmetics.ordered():
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 0)
		h.add_child(Hud.thumb(s.unit, CELL))
		h.add_child(Hud.thumb(s.unit, CELL, s.id))
		v.add_child(h)
		var l := Style.label(tr("SKIN_" + s.id), 18, Style.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var l2 := Style.label(Cosmetics.source_text(s.id), 13, Style.PINK)
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l2)
		grid.add_child(v)
