# 개발용: 은총 카드 그림 시트 (예전 이모지 ↔ 새 그림, 큰/카드/작은 크기)
extends Control

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#fdf3f8")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.position = Vector2(30, 24)
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for a in Defs.AUGMENTS:
		if not AugIcon.has(a.id):
			continue
		grid.add_child(Style.label(a.icon, 60, Style.INK))
		grid.add_child(AugIcon.make(a.id, 260))
		grid.add_child(AugIcon.make(a.id, 96))
		grid.add_child(AugIcon.make(a.id, 40))
