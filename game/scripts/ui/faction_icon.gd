# 진영(땅) 아이콘: 시안(draft)별 SVG 묶음에서 골라 쓴다 (docs/DESIGN_RULES.md 1장, 이모지 대신)
# 시안 파일: scripts/ui/faction_drafts/<draft>.gd 의 const BODY := {land: "<svg 안쪽, viewBox 0 0 48 48>"}
# 비교 시트: scenes/faction_sheet.tscn (FACTION_DRAFT=crest_01 같은 환경변수로 시안 선택)
class_name FactionIcon
extends RefCounted

const LANDS := ["meadow", "desert", "forest", "cave", "swamp", "lava", "joker", "legend"]
## 게임에 쓰는 시안 (고르기 전까지는 비교용, 화면은 아직 이모지)
static var draft := "crest_01"
static var _cache := {}

static func body(land: String, which := "") -> String:
	var d := which if which != "" else draft
	var path := "res://scripts/ui/faction_drafts/%s.gd" % d
	if not ResourceLoader.exists(path):
		return ""
	var sc: GDScript = load(path)
	var b: Dictionary = sc.get_script_constant_map().get("BODY", {})
	return str(b.get(land, ""))

static func tex(land: String, px: int, which := "") -> Texture2D:
	var d := which if which != "" else draft
	var key := "%s/%s@%d" % [d, land, px]
	if _cache.has(key):
		return _cache[key]
	var b := body(land, d)
	if b == "":
		return null
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48">%s</svg>' % b, px * 2 / 48.0)
	var t := ImageTexture.create_from_image(img)
	t.set_size_override(Vector2i(px, px))
	_cache[key] = t
	return t

## 땅 기본 색 (시안 비교용)
static func color(land: String) -> String:
	return {"meadow": "#6cc04a", "desert": "#e0a03a", "forest": "#7a9a4a", "cave": "#8a7ae0", "swamp": "#3aa0a0", "lava": "#ff6a3a", "joker": "#a35cff", "legend": "#e0a020"}.get(land, "#a35cff")

static func rect(land: String, px: int, which := "") -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(land, px, which)
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
