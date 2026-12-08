# 개발용: 글꼴별 잉크 위치 측정. 기준선 y=200 에 글자를 하나씩 그린다(열마다 160px).
extends Control

const ITEMS := ["H", "가", "1", "♥", "♣", "♠", "♦", "★", "🔓", "🔥", "🪙", "→"]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			TranslationServer.set_locale(a.substr(7))
	if OS.get_environment("SNAP_OUT") != "":
		add_child(load("res://scripts/dev/snap.gd").new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.WHITE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.show_behind_parent = true
	add_child(bg)
	move_child(bg, 0)
	theme = Style.make_theme()
	var row := HBoxContainer.new()
	row.position = Vector2(20, 320)
	row.scale = Vector2(3, 3)
	add_child(row)
	for c in [[10, "H"], [10, "C"], [5, "H"], [5, "C"], [10, "S"], [7, "D"]]:
		row.add_child(Hud.mini_card(c[0], c[1]))
	var b := Style.button("🔓 " + tr("BTN_LOCK"), Style.PAPER, 16)
	b.custom_minimum_size = Vector2(150, 0)
	row.add_child(b)
	var bar := Hud.bar(0.2, Color("#5ac8e0"), 100, 22, "12/56")
	row.add_child(bar)
	var row2 := HBoxContainer.new()
	row2.position = Vector2(20, 560)
	row2.scale = Vector2(3, 3)
	add_child(row2)
	row2.add_child(Style.chip("🔥 3", Style.PINK, 16))
	row2.add_child(Style.button(tr("BTN_REROLL") + " 🪙2", Style.PAPER, 16))
	row2.add_child(Style.chip("Lv.7", Style.INK, 16))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var f := Style.font()
	for i in ITEMS.size():
		draw_string(f, Vector2(20 + i * 130, 200), ITEMS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 100, Color.BLACK)
	# 줄 높이 정보
	print("ASC ", f.get_ascent(100), " DESC ", f.get_descent(100), " H ", f.get_height(100))
