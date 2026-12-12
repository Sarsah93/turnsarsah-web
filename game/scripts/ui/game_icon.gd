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
		# ── 플레이어 얼굴 (아바타) ──
		"face_bot":
			return '<path d="M12 5.5 V3" %s/><circle cx="12" cy="2.6" r="1.5" fill="#ff5fa2" %s/><rect x="2.6" y="10" width="2.4" height="4.5" rx="1" fill="#c8d4e8" %s/><rect x="19" y="10" width="2.4" height="4.5" rx="1" fill="#c8d4e8" %s/><rect x="4.5" y="5.5" width="15" height="14" rx="4.5" fill="#e6ecf5" %s/><rect x="7" y="8.5" width="10" height="6.5" rx="2.6" fill="%s"/><circle cx="9.8" cy="11.8" r="1.2" fill="#7fd3ff"/><circle cx="14.2" cy="11.8" r="1.2" fill="#7fd3ff"/><path d="M10.2 17.4 h3.6" %s/>' % [s, s, s, s, s, INK, s]
		"face_fox":
			return '<path d="M4.4 11 L4.4 2.2 L11.4 6.4 Z" fill="#ffa25c" %s/><path d="M19.6 11 L19.6 2.2 L12.6 6.4 Z" fill="#ffa25c" %s/><path d="M4.4 10.2 C4.4 7.2 7 6 12 6 C17 6 19.6 7.2 19.6 10.2 C19.6 14.4 16.2 19 12 20.4 C7.8 19 4.4 14.4 4.4 10.2 Z" fill="#ffa25c" %s/><path d="M7.4 13.6 C9.2 12.8 11 13.8 12 15.4 C13 13.8 14.8 12.8 16.6 13.6 C16 16.8 14 19.4 12 20.2 C10 19.4 8 16.8 7.4 13.6 Z" fill="#fffdf8"/><circle cx="9.2" cy="11.2" r="1.15" fill="%s"/><circle cx="14.8" cy="11.2" r="1.15" fill="%s"/><circle cx="12" cy="16.4" r="1.1" fill="%s"/>' % [s, s, s, INK, INK, INK]
		"face_rabbit":
			return '<ellipse cx="9" cy="6.4" rx="2.4" ry="5" transform="rotate(-12 9 6.4)" fill="#fffdf8" %s/><ellipse cx="15" cy="6.4" rx="2.4" ry="5" transform="rotate(12 15 6.4)" fill="#fffdf8" %s/><ellipse cx="9" cy="6.6" rx="0.9" ry="3" transform="rotate(-12 9 6.6)" fill="#ffb3cf"/><ellipse cx="15" cy="6.6" rx="0.9" ry="3" transform="rotate(12 15 6.6)" fill="#ffb3cf"/><circle cx="12" cy="14.6" r="6.6" fill="#fffdf8" %s/><circle cx="9.6" cy="13.6" r="1.1" fill="%s"/><circle cx="14.4" cy="13.6" r="1.1" fill="%s"/><ellipse cx="12" cy="16" rx="1.1" ry="0.8" fill="#ff8fbd"/><circle cx="8" cy="16.4" r="1.2" fill="#ffd0e3"/><circle cx="16" cy="16.4" r="1.2" fill="#ffd0e3"/>' % [s, s, s, INK, INK]
		"face_bear":
			return '<circle cx="6.4" cy="7.4" r="2.7" fill="#c9956a" %s/><circle cx="17.6" cy="7.4" r="2.7" fill="#c9956a" %s/><circle cx="12" cy="13.2" r="7.6" fill="#c9956a" %s/><circle cx="6.6" cy="7.6" r="1.1" fill="#8a5f3e"/><circle cx="17.4" cy="7.6" r="1.1" fill="#8a5f3e"/><ellipse cx="12" cy="15.8" rx="3.4" ry="2.6" fill="#f0d2b0"/><ellipse cx="12" cy="14.8" rx="1.3" ry="0.95" fill="%s"/><circle cx="9" cy="11.8" r="1.15" fill="%s"/><circle cx="15" cy="11.8" r="1.15" fill="%s"/>' % [s, s, s, INK, INK, INK]
		"face_frog":
			return '<circle cx="7.6" cy="8.6" r="3.2" fill="#7fd99f" %s/><circle cx="16.4" cy="8.6" r="3.2" fill="#7fd99f" %s/><ellipse cx="12" cy="14.6" rx="8.6" ry="6" fill="#7fd99f" %s/><circle cx="7.6" cy="8.6" r="1.7" fill="#fffdf8"/><circle cx="16.4" cy="8.6" r="1.7" fill="#fffdf8"/><circle cx="7.9" cy="8.9" r="0.95" fill="%s"/><circle cx="16.1" cy="8.9" r="0.95" fill="%s"/><path d="M8.6 15.6 Q12 18.4 15.4 15.6" fill="none" %s/><circle cx="6.2" cy="15.4" r="1.2" fill="#ffb3cf"/><circle cx="17.8" cy="15.4" r="1.2" fill="#ffb3cf"/>' % [s, s, s, INK, INK, s]
		"face_unicorn":
			return '<path d="M5.2 11 L5.4 3.4 L10.8 7 Z" fill="#fffdf8" %s/><path d="M18.8 11 L18.6 3.4 L13.2 7 Z" fill="#fffdf8" %s/><circle cx="12" cy="13.8" r="7" fill="#fffdf8" %s/><path d="M12 0.8 L14.8 8 H9.2 Z" fill="#ffd35c" %s/><path d="M7.6 8.6 C9 6.4 12.6 6.2 14.6 8 C12.8 8.2 11.4 9.2 11 11 C10 9.8 9 9 7.6 8.6 Z" fill="#d6b8ff" %s/><circle cx="9.4" cy="14" r="1.1" fill="%s"/><circle cx="14.6" cy="14" r="1.1" fill="%s"/><circle cx="7.8" cy="16.6" r="1.2" fill="#ffd0e3"/><circle cx="16.2" cy="16.6" r="1.2" fill="#ffd0e3"/>' % [s, s, s, s, s, INK, INK]
		"face_penguin":
			return '<circle cx="12" cy="12.8" r="7.8" fill="#6077a8" %s/><path d="M12 9.6 C10.4 7.8 6.6 8.4 6.6 12.4 C6.6 16.4 9 19.4 12 19.4 C15 19.4 17.4 16.4 17.4 12.4 C17.4 8.4 13.6 7.8 12 9.6 Z" fill="#fffdf8"/><circle cx="9.8" cy="12.6" r="1.1" fill="%s"/><circle cx="14.2" cy="12.6" r="1.1" fill="%s"/><path d="M10.5 14.6 H13.5 L12 16.6 Z" fill="#ffb21e" stroke="#3a2d4f" stroke-width="1.2" stroke-linejoin="round"/>' % [s, INK, INK]
		"face_cat":
			return '<path d="M4.8 10.6 L5.4 3.8 L10.6 6.8 Z" fill="#ffd35c" %s/><path d="M19.2 10.6 L18.6 3.8 L13.4 6.8 Z" fill="#ffd35c" %s/><ellipse cx="12" cy="13.4" rx="7.9" ry="6.9" fill="#ffd35c" %s/><path d="M12 7 V8.8 M9.8 7.3 V8.6 M14.2 7.3 V8.6" stroke="#e0a020" stroke-width="1.4" stroke-linecap="round"/><circle cx="9.2" cy="12.4" r="1.15" fill="%s"/><circle cx="14.8" cy="12.4" r="1.15" fill="%s"/><path d="M11.2 14.4 H12.8 L12 15.3 Z" fill="#ff8fbd"/><path d="M10.4 16 Q11.2 17 12 16 Q12.8 17 13.6 16" fill="none" stroke="#3a2d4f" stroke-width="1.3" stroke-linecap="round"/><path d="M3.4 14 L6.6 14.6 M3.8 16.8 L6.8 16 M20.6 14 L17.4 14.6 M20.2 16.8 L17.2 16" stroke="#3a2d4f" stroke-width="1.1" stroke-linecap="round"/>' % [s, s, s, INK, INK]
		# ── 업적·선물 ──
		"confetti":
			return '<path d="M4 20.5 L8.6 8.6 L15.4 15.4 Z" fill="#ff8fbd" %s/><path d="M6.2 15 L10.4 18.6" stroke="#ffd0e3" stroke-width="1.6" stroke-linecap="round"/><path d="M12 6 L13 3.6" stroke="#ffd35c" stroke-width="2.2" stroke-linecap="round"/><path d="M18 12 L20.4 11" stroke="#7fd3ff" stroke-width="2.2" stroke-linecap="round"/><circle cx="17" cy="5" r="1.4" fill="#a35cff"/><circle cx="20" cy="8" r="1" fill="#ff5f6d"/><circle cx="14.6" cy="9" r="1" fill="#3fbf7f"/>' % s
		"medal":
			return '<path d="M6.6 2.8 H10.8 L13 9.6 H8.8 Z" fill="#7fd3ff" %s/><path d="M17.4 2.8 H13.2 L11 9.6 H15.2 Z" fill="#ff8fbd" %s/><circle cx="12" cy="15.2" r="5.6" fill="#e6ecf5" %s/><circle cx="12" cy="15.2" r="3" fill="none" stroke="#b8c4d8" stroke-width="1.6"/>' % [s, s, s]
		"trophy":
			return '<path d="M7.4 6 H4.6 C4.6 9.6 6 10.8 7.8 10.9 M16.6 6 H19.4 C19.4 9.6 18 10.8 16.2 10.9" fill="none" %s/><path d="M7 3.8 H17 V9 C17 12.5 14.8 14.6 12 14.6 C9.2 14.6 7 12.5 7 9 Z" fill="#ffd35c" %s/><path d="M12 14.6 V17.4" %s/><rect x="7.6" y="17.4" width="8.8" height="3.2" rx="1.2" fill="#c9a27a" %s/><path d="M9.6 6.4 V9" stroke="#fff6d0" stroke-width="1.6" stroke-linecap="round"/>' % [s, s, s, s]
		"dice":
			return '<rect x="4" y="4" width="16" height="16" rx="4" fill="#fffdf8" %s/><circle cx="8.6" cy="8.6" r="1.4" fill="%s"/><circle cx="15.4" cy="8.6" r="1.4" fill="%s"/><circle cx="12" cy="12" r="1.4" fill="#ff5fa2"/><circle cx="8.6" cy="15.4" r="1.4" fill="%s"/><circle cx="15.4" cy="15.4" r="1.4" fill="%s"/>' % [s, INK, INK, INK, INK]
		"star":
			return '<path d="M12 3 L14.6 8.6 L20.6 9.3 L16.1 13.3 L17.4 19.3 L12 16.2 L6.6 19.3 L7.9 13.3 L3.4 9.3 L9.4 8.6 Z" fill="#ffd35c" %s/>' % s
		"star_glow":
			return '<path d="M12 5.4 L14.1 9.9 L19 10.5 L15.4 13.7 L16.4 18.6 L12 16.1 L7.6 18.6 L8.6 13.7 L5 10.5 L9.9 9.9 Z" fill="#ffd35c" %s/><path d="M19.0 2.0 C19.4 4.3 19.7 4.6 22.0 5.0 C19.7 5.4 19.4 5.7 19.0 8.0 C18.6 5.7 18.3 5.4 16.0 5.0 C18.3 4.6 18.6 4.3 19.0 2.0 Z" fill="#ff8fbd" stroke="#3a2d4f" stroke-width="1.3" stroke-linejoin="round"/><path d="M5.0 16.3 C5.3 18.0 5.5 18.2 7.2 18.5 C5.5 18.8 5.3 19.0 5.0 20.7 C4.7 19.0 4.5 18.8 2.8 18.5 C4.5 18.2 4.7 18.0 5.0 16.3 Z" fill="#7fd3ff" stroke="#3a2d4f" stroke-width="1.3" stroke-linejoin="round"/>' % s
		"stairs":
			return '<path d="M3.5 20.5 V16 H8 V12 H12.2 V8 H16.4 V3.6 H20.5 V20.5 Z" fill="#9fe0c4" %s/>' % s
		"cards":
			return '<rect x="3.6" y="6" width="9" height="13" rx="2" transform="rotate(-16 8.1 12.5)" fill="#fffdf8" %s/><rect x="11.4" y="6" width="9" height="13" rx="2" transform="rotate(16 15.9 12.5)" fill="#fffdf8" %s/><rect x="7.5" y="4.4" width="9" height="13" rx="2" fill="#fffdf8" %s/><path d="M12 8 C13.6 9.6 14.4 10.6 14.4 11.6 A1.4 1.4 0 0 1 12 12.6 A1.4 1.4 0 0 1 9.6 11.6 C9.6 10.6 10.4 9.6 12 8 Z" fill="#ff5f6d"/>' % [s, s, s]
		"gem":
			return '<path d="M7 4 H17 L21 9 L12 20.5 L3 9 Z" fill="#9fd0ff" %s/><path d="M3.4 9 H20.6 M9.2 4.2 L8.2 9 L12 20 L15.8 9 L14.8 4.2" fill="none" stroke="#3a2d4f" stroke-width="1.2" stroke-linejoin="round"/><path d="M6 8.2 L7.6 5.6" stroke="#e6f7ff" stroke-width="1.6" stroke-linecap="round"/>' % s
		"pouch":
			return '<path d="M8.6 8 C5 10.6 4 14 4.5 16.6 C5 19.6 8 20.6 12 20.6 C16 20.6 19 19.6 19.5 16.6 C20 14 19 10.6 15.4 8 Z" fill="#e8c49a" %s/><path d="M8.6 8 L7 4.4 C10 5.4 14 5.4 17 4.4 L15.4 8 Z" fill="#e8c49a" %s/><path d="M8.2 8 H15.8" %s/><circle cx="12" cy="14.8" r="2.7" fill="#ffd35c" stroke="#3a2d4f" stroke-width="1.5"/>' % [s, s, s]
		"backpack":
			return '<path d="M9.4 7 V5.6 a2.6 2.6 0 0 1 5.2 0 V7" fill="none" %s/><rect x="5.4" y="7" width="13.2" height="13.6" rx="4" fill="#9fe0c4" %s/><rect x="8" y="13.4" width="8" height="5" rx="1.6" fill="#d4f4e4" %s/><path d="M5.8 11.4 H18.2" %s/>' % [s, s, s, s]
		"map":
			return '<path d="M3.5 6 L9 4 L15 6 L20.5 4 V18 L15 20 L9 18 L3.5 20 Z" fill="#fff6d0" %s/><path d="M9 4 V18 M15 6 V20" stroke="#3a2d4f" stroke-width="1.3"/><path d="M5.6 15.4 C7.6 12 10.6 15.6 12.6 11.6" fill="none" stroke="#ff5f6d" stroke-width="1.6" stroke-linecap="round" stroke-dasharray="1.6 2"/><path d="M15.8 8.2 L18.4 10.8 M18.4 8.2 L15.8 10.8" stroke="#ff5f6d" stroke-width="2" stroke-linecap="round"/>' % s
		"book":
			return '<path d="M12 6.4 C9.6 4.6 6 4.4 3.4 5.4 V18.6 C6 17.6 9.6 17.8 12 19.6 C14.4 17.8 18 17.6 20.6 18.6 V5.4 C18 4.4 14.4 4.6 12 6.4 Z" fill="#fffdf8" %s/><path d="M12 6.4 V19.4" %s/><path d="M6 9 C7.4 8.6 8.8 8.8 9.8 9.3 M6 12 C7.4 11.6 8.8 11.8 9.8 12.3" stroke="#c8bcd6" stroke-width="1.3" stroke-linecap="round" fill="none"/>' % [s, s]
		"books":
			return '<rect x="3.6" y="6.4" width="4.6" height="14" rx="1.2" fill="#ff8fbd" %s/><rect x="8.2" y="3.8" width="4.6" height="16.6" rx="1.2" fill="#7fd3ff" %s/><rect x="13.6" y="5.4" width="4.6" height="15" rx="1.2" transform="rotate(14 15.9 12.9)" fill="#ffd35c" %s/><path d="M8.2 8 h4.6 M3.6 10 h4.6" stroke="#3a2d4f" stroke-width="1.2"/>' % [s, s, s]
		"rainbow":
			return '<path d="M3.75 18 A8.25 8.25 0 0 1 20.25 18" fill="none" stroke="#ff8fbd" stroke-width="1.7"/><path d="M5.5 18 A6.5 6.5 0 0 1 18.5 18" fill="none" stroke="#ffd35c" stroke-width="1.8"/><path d="M7.25 18 A4.75 4.75 0 0 1 16.75 18" fill="none" stroke="#7fd3ff" stroke-width="1.7"/><path d="M2.9 18 A9.1 9.1 0 0 1 21.1 18 H15.9 A3.9 3.9 0 0 0 8.1 18 Z" fill="none" %s/><circle cx="4.6" cy="18.6" r="2.4" fill="#fffdf8" %s/><circle cx="19.4" cy="18.6" r="2.4" fill="#fffdf8" %s/>' % [s, s, s]
		"boon": # 은총
			return '<ellipse cx="12" cy="4.6" rx="5.4" ry="2" fill="none" stroke="#3a2d4f" stroke-width="3.8"/><ellipse cx="12" cy="4.6" rx="5.4" ry="2" fill="none" stroke="#ffd35c" stroke-width="1.6"/><path d="M12 8.4 C12.6 12 13.8 13.4 18 14.4 C13.8 15.4 12.6 16.8 12 20.6 C11.4 16.8 10.2 15.4 6 14.4 C10.2 13.4 11.4 12 12 8.4 Z" fill="#ffd35c" %s/>' % s
		"reroll":
			return '<path d="M18.6 9.6 A7 7 0 0 0 6.4 8" fill="none" stroke="#3a2d4f" stroke-width="4.4" stroke-linecap="round"/><path d="M5.4 14.4 A7 7 0 0 0 17.6 16" fill="none" stroke="#3a2d4f" stroke-width="4.4" stroke-linecap="round"/><path d="M18.6 9.6 A7 7 0 0 0 6.4 8" fill="none" stroke="#7fd3ff" stroke-width="2" stroke-linecap="round"/><path d="M5.4 14.4 A7 7 0 0 0 17.6 16" fill="none" stroke="#7fd3ff" stroke-width="2" stroke-linecap="round"/><path d="M3.2 6.6 L6.6 11.6 L9.4 6.2 Z" fill="#7fd3ff" %s/><path d="M20.8 17.4 L17.4 12.4 L14.6 17.8 Z" fill="#7fd3ff" %s/>' % [s, s]
		"arrow_up":
			return '<path d="M6 12.5 L12 6.5 L18 12.5 M6 18.5 L12 12.5 L18 18.5" fill="none" stroke="#3a2d4f" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/><path d="M6 12.5 L12 6.5 L18 12.5 M6 18.5 L12 12.5 L18 18.5" fill="none" stroke="#3fbf7f" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>'
		# ── 감정·효과 (얼굴 대신) ──
		"exclaim":
			return '<rect x="9.6" y="2.8" width="4.8" height="12" rx="2.4" fill="#ffd35c" %s/><circle cx="12" cy="18.8" r="2.4" fill="#ffd35c" %s/>' % [s, s]
		"tears":
			return '<path d="M8 5 C10 8.4 11.6 10.6 11.6 12.8 A3.6 3.6 0 0 1 4.4 12.8 C4.4 10.6 6 8.4 8 5 Z" fill="#7fd3ff" %s/><path d="M16.4 11 C18 13.6 19.2 15.2 19.2 16.8 A2.8 2.8 0 0 1 13.6 16.8 C13.6 15.2 14.8 13.6 16.4 11 Z" fill="#7fd3ff" %s/><path d="M6.4 13.2 a1.6 1.6 0 0 0 1 1.4" fill="none" stroke="#e6f7ff" stroke-width="1.4" stroke-linecap="round"/>' % [s, s]
		"anger":
			return '<path d="M10 4 C10 8 8 10 4 10 M14 4 C14 8 16 10 20 10 M10 20 C10 16 8 14 4 14 M14 20 C14 16 16 14 20 14" fill="none" stroke="#3a2d4f" stroke-width="4.6" stroke-linecap="round"/><path d="M10 4 C10 8 8 10 4 10 M14 4 C14 8 16 10 20 10 M10 20 C10 16 8 14 4 14 M14 20 C14 16 16 14 20 14" fill="none" stroke="#ff5f6d" stroke-width="2.2" stroke-linecap="round"/>'
		"note":
			return '<path d="M11.4 16.6 V4 C14.2 5 17.2 6.6 16.8 10.8 C15.8 8.8 13.8 8.2 11.4 8.2" fill="#ff8fbd" %s/><ellipse cx="8.4" cy="17.4" rx="3.2" ry="2.5" transform="rotate(-20 8.4 17.4)" fill="#ff8fbd" %s/>' % [s, s]
		"thumb":
			return '<rect x="3.6" y="10.4" width="3.6" height="10" rx="1" fill="#7fd3ff" %s/><path d="M7.2 11 L10.4 6.6 C11 5 11 3.6 12.6 3.6 C14.2 3.6 14.4 5.6 13.8 7.6 L13.2 10 H18 C19.4 10 20.2 11.1 19.9 12.3 L18.6 18.7 C18.4 19.7 17.6 20.4 16.6 20.4 H7.2 Z" fill="#ffd9b8" %s/><path d="M14 13.6 H19.4 M13.8 16.8 H18.8" stroke="#3a2d4f" stroke-width="1.3" stroke-linecap="round"/>' % [s, s]
		"flower":
			return '<circle cx="12" cy="6.6" r="3.4" fill="#ffb3cf" %s/><circle cx="17.1" cy="10.3" r="3.4" fill="#ffb3cf" %s/><circle cx="15.2" cy="16.4" r="3.4" fill="#ffb3cf" %s/><circle cx="8.8" cy="16.4" r="3.4" fill="#ffb3cf" %s/><circle cx="6.9" cy="10.3" r="3.4" fill="#ffb3cf" %s/><circle cx="12" cy="12" r="3" fill="#ffd35c" %s/>' % [s, s, s, s, s, s]
		"dizzy":
			return '<ellipse cx="12" cy="12" rx="9" ry="3.6" fill="none" stroke="#3a2d4f" stroke-width="1.6" stroke-dasharray="3 2.4"/><path d="M5.0 8.5 C5.4 10.8 5.7 11.1 8.0 11.5 C5.7 11.9 5.4 12.2 5.0 14.5 C4.6 12.2 4.3 11.9 2.0 11.5 C4.3 11.1 4.6 10.8 5.0 8.5 Z" fill="#ffd35c" stroke="#3a2d4f" stroke-width="1.4" stroke-linejoin="round"/><path d="M19.0 9.9 C19.3 11.9 19.6 12.2 21.6 12.5 C19.6 12.8 19.3 13.1 19.0 15.1 C18.7 13.1 18.4 12.8 16.4 12.5 C18.4 12.2 18.7 11.9 19.0 9.9 Z" fill="#ffd35c" stroke="#3a2d4f" stroke-width="1.4" stroke-linejoin="round"/><circle cx="12" cy="15.4" r="1.3" fill="#ff8fbd"/>'
		"chat":
			return '<path d="M5 4.6 H19 A2.6 2.6 0 0 1 21.6 7.2 V14 A2.6 2.6 0 0 1 19 16.6 H11.4 L7 20.4 V16.6 H5 A2.6 2.6 0 0 1 2.4 14 V7.2 A2.6 2.6 0 0 1 5 4.6 Z" fill="#fffdf8" %s/><circle cx="8" cy="10.6" r="1.3" fill="%s"/><circle cx="12" cy="10.6" r="1.3" fill="%s"/><circle cx="16" cy="10.6" r="1.3" fill="%s"/>' % [s, INK, INK, INK]
		"speaker":
			return '<path d="M3.6 9.4 H7.4 L12.4 5 V19 L7.4 14.6 H3.6 Z" fill="#fffdf8" %s/><path d="M15.6 9 A4.2 4.2 0 0 1 15.6 15 M18.2 6.4 A7.8 7.8 0 0 1 18.2 17.6" fill="none" %s/>' % [s, s]
		"speaker_off":
			return '<path d="M3.6 9.4 H7.4 L12.4 5 V19 L7.4 14.6 H3.6 Z" fill="#e3dcea" %s/><path d="M15.8 9.4 L21 14.6 M21 9.4 L15.8 14.6" %s/>' % [s, s]
		# ── 조작 ──
		"pause":
			return '<rect x="6" y="5" width="4.4" height="14" rx="1.6" fill="#fffdf8" %s/><rect x="13.6" y="5" width="4.4" height="14" rx="1.6" fill="#fffdf8" %s/>' % [s, s]
		"menu":
			return '<path d="M5 7 H19 M5 12 H19 M5 17 H19" %s/>' % s
		"fast":
			return '<path d="M3.6 6 L11.4 12 L3.6 18 Z" fill="#7fd3ff" %s/><path d="M12 6 L19.8 12 L12 18 Z" fill="#7fd3ff" %s/>' % [s, s]
		"hourglass":
			return '<path d="M6.5 3.5 H17.5 M6.5 20.5 H17.5" %s/><path d="M7.5 3.5 C7.5 8.5 11 10 11 12 C11 14 7.5 15.5 7.5 20.5 H16.5 C16.5 15.5 13 14 13 12 C13 10 16.5 8.5 16.5 3.5 Z" fill="#fffdf8" %s/><path d="M9 19.4 C9.6 17.4 11 16.6 12 16.4 C13 16.6 14.4 17.4 15 19.4 Z" fill="#ffd35c"/>' % [s, s]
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
	if name.begins_with("land_"):
		return FactionIcon.tex(name.substr(5), px)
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
	h.add_child(rect(name, int(size * (1.45 if name.begins_with("land_") else 1.15))))
	if text != "":
		h.add_child(Style.label(text, size, color))
	return h
