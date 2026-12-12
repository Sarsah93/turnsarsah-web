# 개발용: 화면 아이콘 세트 시트 (큰 크기 / 실제 크기 / 글자와 같이)
extends Control

const NAMES := ["coin", "lock", "unlock", "crown", "heart", "heart_empty", "fire", "drop", "swords", "paw", "gift", "card",
	"candle", "infinity", "shield", "sword", "dagger", "bow", "orb", "sparkle", "compass", "globe", "bolt", "house",
	"puzzle", "tent", "bookmark", "shirt", "dot_green", "dot_yellow", "dot_red", "dot_grey"]

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#fffdf8")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.position = Vector2(24, 20)
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for n in NAMES:
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(GameIcon.rect(n, 96))
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(GameIcon.rect(n, 24))
		h.add_child(GameIcon.row(n, "12", 18, Style.INK))
		v.add_child(h)
		v.add_child(Style.label(n, 13, Style.INK_SOFT))
		grid.add_child(v)
