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
	grid.columns = 7
	grid.position = Vector2(20, 16)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	var only := "" # --only=id,id,... : 고른 그림만 (리터치 비교용), --px=크기
	var big := 180.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--px="):
			big = float(arg.trim_prefix("--px="))
	for a in Defs.AUGMENTS:
		if only != "" and not a.id in only.split(","):
			continue
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		v.add_child(AugIcon.make(a.id, big))
		var h := HBoxContainer.new()
		h.add_child(AugIcon.make(a.id, 72))
		h.add_child(AugIcon.make(a.id, 40))
		h.add_child(Style.label(tr("AUG_" + a.id), 16, Style.INK))
		v.add_child(h)
		grid.add_child(v)
