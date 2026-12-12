# 순위표에서 누른 사람의 보드·대기석 엿보기. 봇은 상대에 맞춰 배치를 바꾸기도 하니 나도 상대를 볼 수 있어야 공평하다.
# 위쪽이 그 사람의 뒷줄, 아래쪽이 앞줄(나와 마주 보는 쪽). 봇의 운영 스타일은 한 번 맞붙은 뒤에만 보인다.
class_name PlayerPeek
extends Control

const STYLE_ICON := {"flex": "star", "reroll": "reroll", "fast": "arrow_up", "suit": "cards", "land": "map"}

var _p: Dictionary

static func open(host: Control, p: Dictionary, compact: bool) -> PlayerPeek:
	var pk := PlayerPeek.new()
	pk._p = p
	pk.set_anchors_preset(Control.PRESET_FULL_RECT)
	pk.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(pk)
	pk._build(compact)
	return pk

## 이 봇의 운영 스타일을 보여도 되나: 한 번이라도 맞붙었으면
static func style_known(p: Dictionary) -> bool:
	return p.idx in Game.me().get("met", [])

static func style_id(p: Dictionary) -> String:
	var a = p.get("ai", {})
	return str(a.get("style", "")) if a is Dictionary else ""

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		_close()

func _close() -> void:
	Audio.sfx("ui_close")
	queue_free()

func _build(c: bool) -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.12, 0.08, 0.2, 0.45)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var pan := Style.panel(Style.PAPER, 22)
	pan.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if c else 10)
	pan.add_child(v)
	# 머리: 얼굴 · 이름 · 레벨 · 체력 · 닫기
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(Style.avatar(_p, 18 if c else 22))
	var nm := Style.label(Game.pname(_p), 18 if c else 22, Style.INK)
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(nm)
	head.add_child(Style.chip(tr("LBL_LEVEL") % int(_p.level), Style.hex("#5ac8e0"), 13 if c else 15))
	head.add_child(Style.chip("%s %d" % [tr("LBL_HP"), maxi(0, int(_p.hp))], Style.PINK, 13 if c else 15))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(Style.button("✕", Style.PAPER, 16, _close))
	v.add_child(head)
	# 봇: 운영 스타일(맞붙은 뒤에만) + 골고루 판이면 난이도
	if not _p.get("human", false):
		var tags := HBoxContainer.new()
		tags.add_theme_constant_override("separation", 6)
		var sid := style_id(_p)
		if sid != "" and style_known(_p):
			tags.add_child(Style.icon_chip(STYLE_ICON.get(sid, "star"), tr("STYLE_" + sid), Style.hex("#7a5cff"), 13 if c else 15))
			tags.add_child(_wrap(tr("STYLE_%s_DESC" % sid), 12 if c else 14))
		elif sid != "":
			tags.add_child(Style.icon_chip("lock", "?", Style.hex("#9aa5b8"), 13 if c else 15))
			tags.add_child(_wrap(tr("LBL_STYLE_HIDDEN"), 12 if c else 14))
		var d := str(_p.get("ai", {}).get("diff", "")) if _p.get("ai", {}) is Dictionary else ""
		if Game.me().get("lobby", "") == "mixed" and d != "":
			tags.add_child(Style.chip(tr("DIFF_" + d), Style.hex(Screens.DIFF_COLORS.get(d, "#5ac8e0")), 13 if c else 15))
		v.add_child(tags)
	# 족보 + 고른 은총 (등급 틀에 담은 작은 그림, 대면 이름)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 6)
	if not _p.board.is_empty():
		var hand := Synergy.boost_hand(Synergy.compute_hand(_p.board, {"merge_suits": "dyschromatopsia" in _p.get("augments", [])}), _p.get("augments", []))
		var hc := Style.chip(tr("HAND_" + hand.type), Style.hex(Defs.HAND_BONUS[hand.type].color), 13 if c else 15, Style.INK)
		hc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hr.add_child(hc)
	for id in _p.get("augments", []):
		var px := 30.0 if c else 38.0
		var tile := Control.new()
		tile.custom_minimum_size = Vector2(px, px)
		tile.tooltip_text = "%s\n%s" % [tr("AUG_" + id), tr("AUG_%s_DESC" % id)]
		tile.add_child(AugTier.make(int(Defs.augment_def(id).get("tier", 1)), 9.0, 3.0))
		var ic := AugIcon.make(id, px - 8)
		ic.position = Vector2(4, 4)
		tile.add_child(ic)
		hr.add_child(tile)
	if hr.get_child_count() > 0:
		v.add_child(hr)
	# 보드: 7칸 × 4줄 육각 배치(홀수 줄은 반 칸 밀림)
	var cell := 40.0 if c else 54.0
	var board := Control.new()
	board.custom_minimum_size = Vector2(cell * 7.5 + 8, cell * 4 * 0.9 + 8)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", Style.box(Color("#f4eff7"), Color(0, 0, 0, 0), 14, 0, 0))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(bg)
	var at := {}
	for b in _p.board:
		at[b.hex] = b.unit
	for r in 4:
		for col in 7:
			var pos := Vector2(4 + col * cell + (cell * 0.5 if r % 2 == 1 else 0.0), 4 + (3 - r) * cell * 0.9)
			var dot := Panel.new()
			dot.add_theme_stylebox_override("panel", Style.box(Color("#e6dcef"), Color(0, 0, 0, 0), int(cell / 2), 0, 0))
			dot.position = pos + Vector2(cell * 0.1, cell * 0.1)
			dot.size = Vector2(cell * 0.8, cell * 0.8)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			board.add_child(dot)
			var hx := Vector2i(col, r)
			if at.has(hx):
				board.add_child(_unit(at[hx], cell, pos))
	v.add_child(board)
	# 대기석
	var bench := HBoxContainer.new()
	bench.add_theme_constant_override("separation", 2)
	var any := false
	for u in _p.get("bench", []):
		if u != null:
			any = true
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(cell * 0.8, cell * 0.8)
			holder.add_child(_unit(u, cell * 0.8, Vector2.ZERO))
			bench.add_child(holder)
	if any:
		v.add_child(bench)
	pan.reset_size()
	var area := get_viewport_rect().size
	pan.position = ((area - pan.size) / 2).floor()

func _unit(u: Dictionary, size: float, pos: Vector2) -> Control:
	var box := Control.new()
	box.position = pos
	box.size = Vector2(size, size)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Hud.thumb(u.def, int(size), str(_p.get("skins", {}).get(u.def, "")))
	box.add_child(t)
	if int(u.star) >= 2:
		var s := Style.label("★".repeat(int(u.star)), int(size * 0.26), Style.GOLD, 4)
		s.position = Vector2(0, size * 0.66)
		s.size = Vector2(size, size * 0.3)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(s)
	return box

func _wrap(text: String, size: int) -> Label:
	var l := Style.label(text, size, Style.INK_SOFT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l
