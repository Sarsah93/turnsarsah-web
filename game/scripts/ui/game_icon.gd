# 화면 아이콘 세트: 그림 이모지 대신 쓰는 직접 그린 아이콘 (docs/DESIGN_RULES.md 1장)
# 한 화풍: 24 격자, 잉크(#3a2d4f) 선 2px·둥근 끝, 게임 팔레트의 파스텔 속.
# SVG 글자로 정의해 크기마다 텍스처로 구워 쓴다 → Button.icon, TextureRect, 칩 어디에나 같은 그림.
class_name GameIcon
extends RefCounted

const INK := "#3a2d4f"
const _S := 'stroke="#3a2d4f" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"'

static var _cache := {}

## name 의 SVG 몸통 (viewBox 0 0 24 24). 빈 문자열이면 없는 아이콘.
static func body(name: String) -> String:
	var s := _S
	match name:
		"coin":
			return '<circle cx="12" cy="12" r="9" fill="#ffd35c" %s/><circle cx="12" cy="12" r="5.2" fill="none" stroke="#e0a020" stroke-width="1.6"/><path d="M8.6 8.2 A5 5 0 0 1 12 7" fill="none" stroke="#fff6d0" stroke-width="1.6" stroke-linecap="round"/>' % s
		"lock":
			return '<path d="M7.5 10.5 V8 a4.5 4.5 0 0 1 9 0 v2.5" fill="none" %s/><rect x="5" y="10.5" width="14" height="10" rx="3" fill="#ffd35c" %s/><circle cx="12" cy="15" r="1.4" fill="%s"/><path d="M12 15.5 v2" %s/>' % [s, s, INK, s]
		"unlock":
			return '<path d="M7.5 10.5 V8 a4.5 4.5 0 0 1 8.6 -1.8" fill="none" %s/><rect x="5" y="10.5" width="14" height="10" rx="3" fill="#fffdf8" %s/><circle cx="12" cy="15" r="1.4" fill="%s"/><path d="M12 15.5 v2" %s/>' % [s, s, INK, s]
		"crown":
			return '<path d="M4 18 L3 8 L8.2 12 L12 5.5 L15.8 12 L21 8 L20 18 Z" fill="#ffd35c" %s/><path d="M4.4 18 h15.2" %s/><circle cx="12" cy="13.6" r="1.3" fill="#ff5fa2"/>' % [s, s]
		"heart":
			return '<path d="M12 20 C5 15.5 3 12 3 8.8 A4.6 4.6 0 0 1 12 7 A4.6 4.6 0 0 1 21 8.8 C21 12 19 15.5 12 20 Z" fill="#ff5f6d" %s/><path d="M7 8.6 a2.2 2.2 0 0 1 2 -1.6" fill="none" stroke="#ffd0d6" stroke-width="1.6" stroke-linecap="round"/>' % s
		"heart_empty":
			return '<path d="M12 20 C5 15.5 3 12 3 8.8 A4.6 4.6 0 0 1 12 7 A4.6 4.6 0 0 1 21 8.8 C21 12 19 15.5 12 20 Z" fill="#f1eaf6" %s/>' % s
		"fire":
			return '<path d="M12 21 C7.5 21 5 18 5 14.5 C5 10.5 8.5 9 9 5 C11.5 6.5 12.5 9 12.5 10.5 C13.5 9.5 14 8.5 14 7.5 C17 9.5 19 12 19 14.8 C19 18.3 16.5 21 12 21 Z" fill="#ff8a3d" %s/><path d="M12 21 C10 21 9 19.6 9 18 C9 16 10.8 15.2 11.4 13.5 C13.6 14.8 15 16.4 15 18 C15 19.8 13.8 21 12 21 Z" fill="#ffd35c" stroke="none"/>' % s
		"drop":
			return '<path d="M12 3.5 C15 8 18.5 11.5 18.5 15 A6.5 6.5 0 0 1 5.5 15 C5.5 11.5 9 8 12 3.5 Z" fill="#7fd3ff" %s/><path d="M9 15.5 a3 3 0 0 0 2.2 2.6" fill="none" stroke="#e6f7ff" stroke-width="1.6" stroke-linecap="round"/>' % s
		"swords": # 대결 라운드
			return '<path d="M5 4 L15.5 14.5 M4 5 L14.5 15.5" %s/><path d="M5 4 L4 5 L14.5 15.5 L15.5 14.5 Z" fill="#c8d4e8" %s/><path d="M13 17.5 L17.5 13 M16 19 l3 -3 M18 18 l2.5 2.5" %s/><path d="M19 4 L8.5 14.5 L9.5 15.5 L20 5 Z" fill="#c8d4e8" %s/><path d="M11 17.5 L6.5 13 M8 19 l-3 -3 M6 18 l-2.5 2.5" %s/>' % [s, s, s, s, s]
		"paw": # 몬스터 라운드
			return '<ellipse cx="12" cy="15.5" rx="5" ry="4.2" fill="#d9b48f" %s/><circle cx="6" cy="10.5" r="2" fill="#d9b48f" %s/><circle cx="9.6" cy="6.8" r="2" fill="#d9b48f" %s/><circle cx="14.4" cy="6.8" r="2" fill="#d9b48f" %s/><circle cx="18" cy="10.5" r="2" fill="#d9b48f" %s/>' % [s, s, s, s, s]
		"gift":
			return '<rect x="4" y="10" width="16" height="10" rx="2" fill="#ff8fbd" %s/><rect x="3" y="7" width="18" height="4" rx="1.5" fill="#ffd0e3" %s/><path d="M12 7 V20" %s/><path d="M12 7 C10 3.5 6.5 4 7.5 6.2 C8 7 10 7 12 7 C14 7 16 7 16.5 6.2 C17.5 4 14 3.5 12 7 Z" fill="#ffd35c" %s/>' % [s, s, s, s]
		"card": # 조커 카드 (클래식·엔드리스 라운드)
			return '<rect x="6" y="3.5" width="12" height="17" rx="2.5" fill="#fffdf8" %s/><path d="M9 9 l1.5 -2 1.5 2 1.5 -2 1.5 2 v2.5 h-6 Z" fill="#a35cff" %s/><circle cx="12" cy="15" r="1.6" fill="#ff5fa2"/>' % [s, s]
		"candle": # 롱 테이블
			return '<rect x="8.5" y="10" width="7" height="10.5" rx="1.5" fill="#fff6d0" %s/><path d="M12 10 V8" %s/><path d="M12 3 C13.8 5 14.2 6.2 12 8 C9.8 6.2 10.2 5 12 3 Z" fill="#ffb21e" %s/>' % [s, s, s]
		"infinity":
			return '<path d="M12 12 C9.5 8.5 4 8.5 4 12 C4 15.5 9.5 15.5 12 12 C14.5 8.5 20 8.5 20 12 C20 15.5 14.5 15.5 12 12 Z" fill="none" %s/>' % s
		"shield": # 탱커
			return '<path d="M12 3 L19.5 6 V11.5 C19.5 16 16.3 19.2 12 21 C7.7 19.2 4.5 16 4.5 11.5 V6 Z" fill="#9fd0ff" %s/><path d="M12 6 V18" stroke="#ffffff" stroke-width="1.6" stroke-linecap="round" opacity="0.8"/>' % s
		"sword": # 전사
			return '<path d="M17.5 3.5 L20.5 3.5 L20.5 6.5 L10 17 L7 14 Z" fill="#e6ecf5" %s/><path d="M5.5 12.5 L11.5 18.5" %s/><path d="M8.5 15.5 L4.5 19.5" %s/>' % [s, s, s]
		"dagger": # 암살자
			return '<path d="M12 2.8 C14 5.5 14.2 9 13.6 13 H10.4 C9.8 9 10 5.5 12 2.8 Z" fill="#e6ecf5" %s/><path d="M7.5 13.2 H16.5" %s/><path d="M12 13.5 V19.5" %s/><circle cx="12" cy="20.5" r="1.3" fill="%s"/>' % [s, s, s, INK]
		"bow": # 원거리
			return '<path d="M7 3.5 C15.5 6 15.5 18 7 20.5" fill="none" %s/><path d="M7 3.5 V20.5" stroke="#3a2d4f" stroke-width="1.2"/><path d="M5 12 H20" %s/><path d="M20 12 l-3.2 -2.4 M20 12 l-3.2 2.4" %s/>' % [s, s, s]
		"orb": # 마법사
			return '<circle cx="12" cy="10.5" r="6.5" fill="#d6b8ff" %s/><path d="M8.5 9 a3.6 3.6 0 0 1 3 -2.6" fill="none" stroke="#f3eaff" stroke-width="1.6" stroke-linecap="round"/><path d="M7.5 20 h9 l-1.6 -3.4 h-5.8 Z" fill="#c9a27a" %s/>' % [s, s]
		"sparkle": # 스킬
			return '<path d="M12 3 C12.7 8 14 10.6 20 12 C14 13.4 12.7 16 12 21 C11.3 16 10 13.4 4 12 C10 10.6 11.3 8 12 3 Z" fill="#ffd35c" %s/>' % s
		"compass": # 원정(스토리)
			return '<circle cx="12" cy="12" r="9" fill="#fffdf8" %s/><path d="M14.8 9.2 L13 13 L9.2 14.8 L11 11 Z" fill="#ff5fa2" %s/>' % [s, s]
		"globe": # 온라인
			return '<circle cx="12" cy="12" r="9" fill="#9fe0c4" %s/><path d="M3 12 H21 M12 3 C8.5 7 8.5 17 12 21 M12 3 C15.5 7 15.5 17 12 21" fill="none" stroke="#3a2d4f" stroke-width="1.5"/>' % s
		"bolt": # 빠른 대전
			return '<path d="M13.5 2.5 L5 13.5 H11 L10 21.5 L19 10 H13 Z" fill="#ffd35c" %s/>' % s
		"house": # 방 만들기
			return '<path d="M4 11 L12 4 L20 11" fill="none" %s/><path d="M6 10 V19.5 H18 V10" fill="#ffd0e3" %s/><rect x="10" y="13.5" width="4" height="6" rx="1" fill="#fffdf8" %s/>' % [s, s, s]
		"puzzle": # 퍼즐 스테이지
			return '<path d="M5 7 H9 C9 4 13 4 13 7 H17 V11 C20 11 20 15 17 15 V19 H5 Z" fill="#9fd0ff" %s/>' % s
		"tent": # 짧은 런(축제)
			return '<path d="M3 19.5 L12 5 L21 19.5 Z" fill="#ff8fbd" %s/><path d="M12 5 V19.5 M9.5 19.5 L12 14 L14.5 19.5" fill="#fffdf8" %s/><path d="M12 5 V2.5 l3 1.2 -3 1.2" fill="#ffd35c" %s/>' % [s, s, s]
		"bookmark": # 저장된 진행
			return '<path d="M6.5 3.5 H17.5 V20.5 L12 16.5 L6.5 20.5 Z" fill="#9fe0c4" %s/>' % s
		"shirt": # 옷장
			return '<path d="M8.5 4 L4 7 L6 11 L8 10 V20 H16 V10 L18 11 L20 7 L15.5 4 C14.5 6 9.5 6 8.5 4 Z" fill="#ffd0e3" %s/>' % s
		"dot_green":
			return '<circle cx="12" cy="12" r="6" fill="#3fbf7f" %s/>' % s
		"dot_yellow":
			return '<circle cx="12" cy="12" r="6" fill="#ffd35c" %s/>' % s
		"dot_red":
			return '<circle cx="12" cy="12" r="6" fill="#ff5f6d" %s/>' % s
		"dot_grey":
			return '<circle cx="12" cy="12" r="6" fill="#d8d0e2" %s/>' % s
	return ""

static func has(name: String) -> bool:
	return body(name) != ""

## px 크기 텍스처 (화면 배율을 따라 2배로 구워 흐림을 막는다)
static func tex(name: String, px: int) -> Texture2D:
	var key := "%s@%d" % [name, px]
	if _cache.has(key):
		return _cache[key]
	var b := body(name)
	if b == "":
		return null
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">%s</svg>' % b
	var img := Image.new()
	img.load_svg_from_string(svg, px * 2 / 24.0)
	var t := ImageTexture.create_from_image(img)
	t.set_size_override(Vector2i(px, px))
	_cache[key] = t
	return t

static func rect(name: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name, px)
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## 아이콘 + 글자 한 줄
static func row(name: String, text: String, size: int, color: Color, gap := 4) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(rect(name, int(size * 1.15)))
	if text != "":
		h.add_child(Style.label(text, size, color))
	return h
