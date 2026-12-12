# 개발용: 화면 아이콘 세트 시트 (큰 크기 / 실제 크기 / 글자와 같이)
extends Control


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
	grid.columns = 12
	grid.position = Vector2(24, 20)
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for n in _names():
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(GameIcon.rect(n, 64))
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(GameIcon.rect(n, 24))
		h.add_child(GameIcon.row(n, "12", 18, Style.INK))
		v.add_child(h)
		v.add_child(Style.label(n, 13, Style.INK_SOFT))
		grid.add_child(v)

## GameIcon.body 의 match 갈래 이름을 원본에서 읽는다 (목록을 따로 들고 다니지 않게)
func _names() -> Array:
	var src: String = load("res://scripts/ui/game_icon.gd").source_code
	var rx := RegEx.create_from_string('(?m)^\\t\\t"(\\w+)":')
	var out := []
	for m in rx.search_all(src):
		out.append(m.get_string(1))
	return out
