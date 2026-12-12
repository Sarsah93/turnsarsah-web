# 개발용: 진영 아이콘 시안 한 벌 보기 (FACTION_DRAFT=crest_01)
# 줄 1: 크게(96, FACTION_PX 로 바꿈) + 이름 / 줄 2: 실제 크기 — 세력 시너지 칩(색 바탕 36·30), 상점 딱지(18) / 줄 3: 어두운 바탕
extends Control

const NAMES := {"meadow": "그린펠트", "desert": "선다이얼", "forest": "드럼우드", "cave": "에코 할로우", "swamp": "머클 늪", "lava": "용암 지대", "joker": "조커", "legend": "전설"}

func _ready() -> void:
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.make_theme()
	var big_px := int(OS.get_environment("FACTION_PX")) if OS.get_environment("FACTION_PX") != "" else 96
	var d := OS.get_environment("FACTION_DRAFT")
	if d == "": d = FactionIcon.draft
	var bg := ColorRect.new()
	bg.color = Color("#fffdf8")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(28, 18)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(Style.label("진영 아이콘 시안 · " + d, 26, Style.INK))
	var big := HBoxContainer.new()
	big.add_theme_constant_override("separation", 26)
	v.add_child(big)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 26)
	v.add_child(chips)
	var dark := PanelContainer.new()
	dark.add_theme_stylebox_override("panel", Style.box(Color("#3a2d4f"), Color("#3a2d4f"), 16, 0, 0))
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 30)
	dark.add_child(dh)
	v.add_child(dark)
	for land in FactionIcon.LANDS:
		var col := Color.html(str(Defs.trait_def(land).get("color", "#a35cff"))) if land != "legend" and land != "joker" and land != "lava" else Color({"legend": "#e0a020", "joker": "#a35cff", "lava": "#ff6a3a"}[land])
		var c := VBoxContainer.new()
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.custom_minimum_size.x = maxf(150, big_px + 20)
		var r := FactionIcon.rect(land, big_px, d)
		r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(r)
		var nl := Style.label(NAMES[land], 16, Style.INK_SOFT)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(nl)
		big.add_child(c)
		# 실제 크기: 세력 시너지 칩(켜짐/꺼짐) + 상점 딱지 크기 + 글자 옆
		var k := HBoxContainer.new()
		k.custom_minimum_size.x = 150
		k.add_theme_constant_override("separation", 6)
		k.alignment = BoxContainer.ALIGNMENT_CENTER
		for on in [true, false]:
			var p := PanelContainer.new()
			var sb := Style.box(col if on else Color("#cfc6da"), Color(0, 0, 0, 0), 10, 0, 0)
			sb.set_content_margin_all(3)
			p.add_theme_stylebox_override("panel", sb)
			p.custom_minimum_size = Vector2(38, 32)
			var ir := FactionIcon.rect(land, 26, d)
			p.add_child(ir)
			k.add_child(p)
		k.add_child(FactionIcon.rect(land, 18, d))
		chips.add_child(k)
		var dc := VBoxContainer.new()
		dc.custom_minimum_size.x = 120
		dc.add_child(FactionIcon.rect(land, 48, d))
		dh.add_child(dc)
	var hint := Style.label("위: 크게 · 가운데: 세력 시너지 칩(켜짐/꺼짐)과 상점 딱지 크기 · 아래: 어두운 바탕", 15, Style.INK_SOFT)
	v.add_child(hint)
