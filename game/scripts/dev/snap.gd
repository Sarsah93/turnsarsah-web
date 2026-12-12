# 스크린샷 도우미: SNAP_OUT 환경변수 경로로 저장 후 종료
# GLYPH_AUDIT=1 이면 저장 직전에 화면에 떠 있는 모든 글자가 '게임에 넣은 글꼴'로 그려지는지 검사해 출력한다.
# PAD_AUDIT=1 이면 둥근 판 안의 글자가 테두리(모서리 곡선 포함)에 너무 붙은 곳을 출력한다.
# (데스크톱은 시스템 글꼴이 빠진 글자를 대신 그려 주지만, 웹에는 없어서 네모(□)로 나온다)
extends Node

func _ready() -> void:
	var wait := float(OS.get_environment("SNAP_WAIT")) if OS.get_environment("SNAP_WAIT") != "" else 0.6
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	if OS.get_environment("GLYPH_AUDIT") != "":
		glyph_audit(get_tree().root)
	if OS.get_environment("PAD_AUDIT") != "":
		pad_audit(get_tree().root)
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("SNAP_OUT"))
	print("saved ", OS.get_environment("SNAP_OUT"))
	get_tree().quit()

static func font_has(f: Font, c: int, depth := 0) -> bool:
	if f == null or depth > 6:
		return false
	if f is FontVariation:
		if font_has((f as FontVariation).base_font, c, depth + 1):
			return true
	elif f.has_char(c):
		return true
	for fb in f.fallbacks:
		if font_has(fb, c, depth + 1):
			return true
	return false

static func _check(where: String, text: String, f: Font, out: Dictionary) -> void:
	for i in text.length():
		var c := text.unicode_at(i)
		if c <= 0x20 or c in [0x200D, 0xFE0F, 0xFE0E, 0x2060, 0x200B, 0xA0]:
			continue
		if not font_has(f, c):
			var k := "%s|U+%04X" % [where, c]
			if not out.has(k):
				out[k] = "[glyph] MISSING %s (U+%04X) in %s: \"%s\"" % [String.chr(c), c, where, text.substr(0, 60).replace("\n", " ")]

static func glyph_audit(root: Node) -> void:
	var out := {}
	var n_text := 0
	for n in root.find_children("*", "", true, false):
		var where := str(n.get_path()).get_slice("/", 3) + "/…/" + n.name + ":" + n.get_class()
		if n is Control:
			var c := n as Control
			if not c.is_visible_in_tree():
				continue
			var f := c.get_theme_font("normal_font" if c is RichTextLabel else "font")
			var t := ""
			if c is Label: t = (c as Label).text
			elif c is Button: t = (c as Button).text
			elif c is RichTextLabel: t = (c as RichTextLabel).get_parsed_text()
			elif c is LineEdit: t = (c as LineEdit).text + (c as LineEdit).placeholder_text
			elif c is TextEdit: t = (c as TextEdit).text
			if t != "":
				n_text += 1
				_check(where, t, f, out)
			if c.tooltip_text != "":
				_check(where + "(tooltip)", c.tooltip_text, Style.font(), out)
		elif n is Label3D:
			var l := n as Label3D
			if l.is_visible_in_tree() and l.text != "":
				n_text += 1
				_check(where, l.text, l.font if l.font else ThemeDB.fallback_font, out)
	for k in out:
		print(out[k])
	print("[glyph] checked %d texts, %d missing" % [n_text, out.size()])

# ── 여백 검사 ──
# 글자가 그려지는 사각형(정렬·줄 수로 계산)이 둥근 판의 안쪽 모양에서 얼마나 떨어져 있는지 잰다.
# 모서리가 둥글수록 더 넉넉해야 답답해 보이지 않는다 → 기준을 실제 둥글기(r)에 비례시킨다.
# 곧은 변: 좌우 6+0.3r, 위아래 3 이상 / 모서리: 곡선 안쪽으로 3+0.15r 이상 떨어져야 통과.
static func _need(r: float) -> Vector3:
	return Vector3(6.0 + 0.3 * r, 3.0, 3.0 + 0.15 * r)

static func _flat(c: Control) -> StyleBoxFlat:
	var sb: StyleBox = null
	if c is PanelContainer or c is Panel:
		sb = c.get_theme_stylebox("panel")
	elif c is Button:
		sb = c.get_theme_stylebox("normal")
	if sb is StyleBoxFlat:
		var f := sb as StyleBoxFlat
		var vis := f.bg_color.a > 0.15 or (f.border_color.a > 0.15 and f.border_width_left > 0)
		if vis and f.draw_center or (f.border_color.a > 0.15 and f.border_width_left > 0):
			return f
	return null

## 글자 사각형(전역). 없으면 크기 0
static func _text_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var t := ""
	var size := 16
	var f: Font = c.get_theme_font("font")
	var ha := HORIZONTAL_ALIGNMENT_LEFT
	var va := VERTICAL_ALIGNMENT_CENTER
	var lines := 1
	var wrap := false
	var extra_w := 0.0
	if c is Label:
		var l := c as Label
		t = l.text
		size = l.get_theme_font_size("font_size")
		ha = l.horizontal_alignment
		va = l.vertical_alignment
		lines = maxi(1, l.get_visible_line_count())
		wrap = l.autowrap_mode != TextServer.AUTOWRAP_OFF and lines > 1
	elif c is Button:
		var b := c as Button
		t = b.text
		size = b.get_theme_font_size("font_size")
		ha = b.alignment
		if b.icon:
			extra_w = b.icon.get_width() + b.get_theme_constant("h_separation")
		var sb := b.get_theme_stylebox("normal")
		r = Rect2(r.position + Vector2(sb.content_margin_left, sb.content_margin_top), r.size - Vector2(sb.content_margin_left + sb.content_margin_right, sb.content_margin_top + sb.content_margin_bottom))
	if t.strip_edges() == "":
		return Rect2()
	var lh := f.get_height(size)
	var w := r.size.x if wrap else 0.0
	if not wrap:
		for ln in t.split("\n"):
			w = maxf(w, f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		w += extra_w
	w = minf(w, r.size.x)
	var h := lh * lines
	var x := r.position.x
	if ha == HORIZONTAL_ALIGNMENT_CENTER: x += (r.size.x - w) / 2
	elif ha == HORIZONTAL_ALIGNMENT_RIGHT: x += r.size.x - w
	var y := r.position.y + (r.size.y - h) / 2
	if va == VERTICAL_ALIGNMENT_TOP: y = r.position.y
	elif va == VERTICAL_ALIGNMENT_BOTTOM: y = r.position.y + r.size.y - h
	# 줄 상자의 위아래 빈 몫(어센트 여유·디센트)을 덜어 실제 글자 높이에 가깝게
	var trim := lh * 0.14
	return Rect2(x, y + trim, w, maxf(1.0, h - trim * 2))

## 모서리 곡선 구역 안의 점이 곡선 안쪽에서 얼마나 떨어졌는지(음수면 곡선 밖). 구역 밖이면 INF
static func _clear(pt: Vector2, pr: Rect2, sb: StyleBoxFlat) -> float:
	var bw := float(sb.border_width_left)
	var rad := float(sb.corner_radius_top_left)
	rad = minf(rad, minf(pr.size.x, pr.size.y) / 2.0)
	var lx := pt.x - pr.position.x
	var rx := pr.end.x - pt.x
	var ty := pt.y - pr.position.y
	var by := pr.end.y - pt.y
	var cx := lx if lx < rx else rx
	var cy := ty if ty < by else by
	if cx < rad and cy < rad:
		return rad - Vector2(rad - cx, rad - cy).length() - bw
	return INF # 곧은 변 쪽은 위의 좌우·위아래 검사가 맡는다

static func pad_audit(root: Node) -> void:
	var out := {}
	var n := 0
	for node in root.find_children("*", "", true, false):
		if not (node is Label or node is Button):
			continue
		var c := node as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.1:
			continue
		var tr := _text_rect(c)
		if tr.size == Vector2.ZERO:
			continue
		# 가장 가까운 보이는 둥근 판 (버튼은 자기 자신)
		var p: Control = c if c is Button else null
		var sb: StyleBoxFlat = _flat(c) if c is Button else null
		if sb == null:
			p = null
			var a := c.get_parent()
			while a and a is Control:
				if a is ScrollContainer or (a as Control).clip_contents:
					break
				sb = _flat(a)
				if sb:
					p = a
					break
				a = a.get_parent()
		if p == null:
			continue
		# 스크롤·잘라내기 영역 밖으로 나간(안 보이는) 줄은 건너뜀
		var clip := p.get_parent()
		var hidden := false
		while clip and clip is Control:
			if (clip as Control).clip_contents and not (clip as Control).get_global_rect().grow(1).encloses(p.get_global_rect()):
				hidden = true
				break
			clip = clip.get_parent()
		if hidden:
			continue
		n += 1
		var pr := p.get_global_rect()
		var worst := 999.0
		var side := ""
		var re := minf(float(sb.corner_radius_top_left), minf(pr.size.x, pr.size.y) / 2.0)
		var need := _need(re)
		var lx := tr.position.x - pr.position.x - sb.border_width_left
		var rx := pr.end.x - tr.end.x - sb.border_width_right
		var ty := tr.position.y - pr.position.y - sb.border_width_top
		var by := pr.end.y - tr.end.y - sb.border_width_bottom
		for e in [[lx - need.x, "left"], [rx - need.x, "right"], [ty - need.y, "top"], [by - need.y, "bottom"]]:
			if e[0] < worst:
				worst = e[0]; side = e[1]
		for pt in [tr.position, Vector2(tr.end.x, tr.position.y), Vector2(tr.position.x, tr.end.y), tr.end]:
			var cl := _clear(pt, pr, sb) - need.z
			if cl < worst:
				worst = cl; side = "corner"
		if worst < 0:
			var txt: String = (c.text as String).substr(0, 24).replace("\n", " ")
			var k := "%s|%s" % [p.get_path(), txt]
			if OS.get_environment("PAD_DEBUG") != "" and txt.begins_with(OS.get_environment("PAD_DEBUG")):
				print("[pad-debug] text=", tr, " panel=", pr, " label=", c.get_global_rect(), " r=", sb.corner_radius_top_left, " need=", need)
			out[k] = "[pad] %5.1f %-6s r=%d '%s'  in %s" % [worst, side, sb.corner_radius_top_left, txt, p.get_class() + "<" + (p.get_parent().get_class() if p.get_parent() else "") + "<" + (p.get_parent().get_parent().get_class() if p.get_parent() and p.get_parent().get_parent() else "")]
	var lines := out.values()
	lines.sort()
	var fo := FileAccess.open(OS.get_environment("SNAP_OUT") + ".pad.txt", FileAccess.WRITE)
	for l in lines:
		print(l)
		if fo: fo.store_line(l)
	print("[pad] checked %d texts in boxes, %d too tight" % [n, out.size()])
