# 진영(땅) 아이콘: 시안(draft)별 SVG 묶음에서 골라 쓴다 (docs/DESIGN_RULES.md 1장, 이모지 대신)
# 게임 어디서든 GameIcon 이름 "land_<땅>" 으로 부르면 여기로 온다 (Defs.TRAITS 의 icon 값)
# 시안 파일: scripts/ui/faction_drafts/<draft>.gd 의 const BODY := {land: "<svg 안쪽, viewBox 0 0 48 48>"}
# 비교 시트: scenes/faction_sheet.tscn (FACTION_DRAFT=crest_01 같은 환경변수로 시안 선택)
class_name FactionIcon
extends RefCounted

const LANDS := ["meadow", "desert", "forest", "cave", "swamp", "lava", "joker", "legend"]
## 사용자가 고른 후보 5개 (설정 > 화면 > 진영 아이콘에서 바꿈). 1 문장 방패 / 2 밀랍 봉인 / 5 트럼프 카드 / 6 젤리 사탕 / 10 다이컷 스티커
const SHORTLIST := ["crest_01", "crest_02", "crest_05", "crest_06", "crest_10"]
## 설정이 없을 때 쓰는 시안
static var draft := "crest_06"
static var _cache := {}

## 지금 화면에 쓰는 시안: 설정값(후보 중 하나) → 없으면 draft
static func current() -> String:
	var ml := Engine.get_main_loop() as SceneTree
	var st: Node = ml.root.get_node_or_null("Settings") if ml else null
	if st:
		var v := str(st.get_v("land_icon"))
		if v in SHORTLIST:
			return v
	return draft

static func body(land: String, which := "") -> String:
	var d := which if which != "" else current()
	var path := "res://scripts/ui/faction_drafts/%s.gd" % d
	if not ResourceLoader.exists(path):
		return ""
	var sc: GDScript = load(path)
	var b: Dictionary = sc.get_script_constant_map().get("BODY", {})
	return str(b.get(land, ""))

static func tex(land: String, px: int, which := "") -> Texture2D:
	var d := which if which != "" else current()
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
