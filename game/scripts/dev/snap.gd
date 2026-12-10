# 스크린샷 도우미: SNAP_OUT 환경변수 경로로 저장 후 종료
# GLYPH_AUDIT=1 이면 저장 직전에 화면에 떠 있는 모든 글자가 '게임에 넣은 글꼴'로 그려지는지 검사해 출력한다.
# (데스크톱은 시스템 글꼴이 빠진 글자를 대신 그려 주지만, 웹에는 없어서 네모(□)로 나온다)
extends Node

func _ready() -> void:
	var wait := float(OS.get_environment("SNAP_WAIT")) if OS.get_environment("SNAP_WAIT") != "" else 0.6
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	if OS.get_environment("GLYPH_AUDIT") != "":
		glyph_audit(get_tree().root)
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
