# 개발용: 진영 아이콘 시안 전부를 한 장에 (FACTION_SET=crest 또는 face)
# 줄마다: 시안 번호·이름 + 땅 8개 아이콘(크게) + 실제 크기 시너지 칩 3개
extends Control

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.make_theme()
	var set_name := OS.get_environment("FACTION_SET")
	if set_name == "": set_name = "crest"
	var bg := ColorRect.new()
	bg.color = Color("#fffdf8")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(24, 14)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	v.add_child(Style.label("진영 아이콘 시안 — " + ("문장형 10" if set_name == "crest" else "캐릭터 얼굴형 10"), 24, Style.INK))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var sp := Control.new()
	sp.custom_minimum_size.x = 250
	head.add_child(sp)
	for land in FactionIcon.LANDS:
		var l := Style.label(_land_name(land), 13, Style.INK_SOFT)
		l.custom_minimum_size.x = 76
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.add_child(l)
	v.add_child(head)
	for i in range(1, 11):
		var d := "%s_%02d" % [set_name, i]
		var path := "res://scripts/ui/faction_drafts/%s.gd" % d
		if not ResourceLoader.exists(path):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.custom_minimum_size.x = 250
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		var title := _title(path)
		info.add_child(Style.label("%d. %s" % [i, title], 17, Style.INK))
		row.add_child(info)
		for land in FactionIcon.LANDS:
			var r := FactionIcon.rect(land, 72, d)
			r.custom_minimum_size = Vector2(76, 76)
			row.add_child(r)
		# 실제 크기: 시너지 칩(켜짐) 3개
		var chips := HBoxContainer.new()
		chips.add_theme_constant_override("separation", 4)
		chips.alignment = BoxContainer.ALIGNMENT_CENTER
		chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for land in ["meadow", "cave", "lava"]:
			var p := PanelContainer.new()
			var sb := Style.box(Color(FactionIcon.color(land)), Color(0, 0, 0, 0), 10, 0, 0)
			sb.set_content_margin_all(3)
			p.add_theme_stylebox_override("panel", sb)
			p.add_child(FactionIcon.rect(land, 24, d))
			chips.add_child(p)
		row.add_child(chips)
		v.add_child(row)

func _title(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return path.get_file()
	var line := f.get_line()
	var k := line.find("—")
	var t := line.substr(k + 1).strip_edges() if k >= 0 else line
	var p := t.find(" (")
	return t.substr(0, p) if p > 0 else t

func _land_name(land: String) -> String:
	return {"meadow": "그린펠트", "desert": "선다이얼", "forest": "드럼우드", "cave": "에코 할로우", "swamp": "머클 늪", "lava": "용암 지대", "joker": "조커", "legend": "전설"}[land]
