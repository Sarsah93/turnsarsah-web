# 진영 아이콘 시안 3 — 걸개 깃발 (Hanging banner)
# 나무 막대에 매단 제비꼬리 천 깃발(진영색) + 바느질 테두리, 상징은 천 조각을 덧댄 아플리케(크림색 + 진영 진한색 테).
# 세로로 길쭉한 실루엣이라 둥근 칩들 사이에서 모양부터 구별된다.
extends RefCounted

const _FLAG := '<path d="M11.5 7.5 H36.5 V41.5 L24 35.4 L11.5 41.5 Z" fill="%s" stroke="#3a2d4f" stroke-width="2.6" stroke-linejoin="round"/><path d="M14.4 10.4 H33.6 V36.8 L24 32.2 L14.4 36.8 Z" fill="none" stroke="#fff6e0" stroke-width="1.2" stroke-dasharray="2.2 1.8" opacity="0.75"/><path d="M13.6 9.4 V36" stroke="#ffffff" stroke-width="2" stroke-linecap="round" opacity="0.28"/><rect x="7.5" y="4" width="33" height="4.6" rx="2.3" fill="#c98e5c" stroke="#3a2d4f" stroke-width="2.2"/><circle cx="6.4" cy="6.3" r="2.6" fill="#ffd35c" stroke="#3a2d4f" stroke-width="2"/><circle cx="41.6" cy="6.3" r="2.6" fill="#ffd35c" stroke="#3a2d4f" stroke-width="2"/>'
# 아플리케: 크림 천 + 진영 진한색 테 + 안쪽 홈질
const _PATCH := '<g fill="#fff6e0" stroke="%s" stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round">%s</g>'

const _E_MEADOW := '<path d="M24 21 L24 12.4 L30.4 15.4 Z M24 21 L32.6 21 L29.6 27.4 Z M24 21 L24 29.6 L17.6 26.6 Z M24 21 L15.4 21 L18.4 14.6 Z"/><circle cx="24" cy="21" r="1.6"/>'
const _E_DESERT := '<path d="M16.4 25 A7.6 7.6 0 0 1 31.6 25 Z"/><path fill="none" d="M24 12.6 V14.6 M16.6 15.6 L18 17 M31.4 15.6 L30 17 M13.6 21.4 H15.4 M34.4 21.4 H32.6"/><path d="M14 30 C17.4 27.4 21 27.4 24 29 C27 27.4 30.6 27.4 34 30 Z"/>'
const _E_FOREST := '<path fill="none" d="M15.6 11.8 L20.4 16.4 M32.4 11.8 L27.6 16.4"/><path d="M16.4 17 V26.4 C16.4 30 31.6 30 31.6 26.4 V17 Z"/><ellipse cx="24" cy="17" rx="7.6" ry="2.6"/><path fill="none" d="M16.8 20.6 L19.6 26.6 L22.2 20.8 L24.8 27 L27.4 20.8 L30 26.6 L31.2 21.4"/>'
const _E_CAVE := '<path d="M24 11.4 L29 17 L27.6 29.4 L24 32 L20.4 29.4 L19 17 Z"/><path fill="none" d="M19 17 H29 M24 17 V31"/><path d="M16.6 22.4 L18.6 25.2 L17.6 30 L15.6 30 L14.6 25.2 Z M31.4 22.4 L33.4 25.2 L32.4 30 L30.4 30 L29.4 25.2 Z"/>'
const _E_SWAMP := '<path d="M24 12 C27.6 15.6 27.6 23.4 24 28 C20.4 23.4 20.4 15.6 24 12 Z"/><path d="M22.8 28.4 C18.4 28 15 24.6 15 19.6 C19 20.2 21.8 23 22.8 28.4 Z M25.2 28.4 C29.6 28 33 24.6 33 19.6 C29 20.2 26.2 23 25.2 28.4 Z"/><path fill="none" d="M15.6 31.4 C19.6 30 28.4 30 32.4 31.4"/>'
const _E_LAVA := '<path d="M14.4 16.4 H31 Q34.6 16.4 35 19 Q32 20.4 29 20.4 L27.8 22.8 H20.2 L19 20.4 H16 Q14.4 18.8 14.4 16.4 Z"/><path d="M19.8 23.8 H28.2 V26 H30.6 V29.6 H17.4 V26 H19.8 Z"/><path fill="none" d="M31.4 11.2 V14 M30 12.6 H32.8"/>'
const _E_JOKER := '<path d="M16.6 27.2 C16.6 22.4 15.8 19.2 14.8 16.8 C18.2 17.6 20.6 20 22 23.4 C21.8 19 22.4 15.6 24 12.8 C25.6 15.6 26.2 19 26 23.4 C27.4 20 29.8 17.6 33.2 16.8 C32.2 19.2 31.4 22.4 31.4 27.2 Z"/><rect x="16" y="27.2" width="16" height="3.6" rx="1.6"/><circle cx="14.8" cy="15.2" r="1.7"/><circle cx="24" cy="11.2" r="1.7"/><circle cx="33.2" cy="15.2" r="1.7"/>'
const _E_LEGEND := '<path d="M24 11.4 L26.6 17.6 L33.2 18.2 L28.2 22.6 L29.8 29.2 L24 25.6 L18.2 29.2 L19.8 22.6 L14.8 18.2 L21.4 17.6 Z"/>'

const BODY := {
	"meadow": _FLAG % "#6cc04a" + _PATCH % ["#3c7a24", _E_MEADOW],
	"desert": _FLAG % "#e8a83c" + _PATCH % ["#8c5a12", _E_DESERT],
	"forest": _FLAG % "#7f9f4c" + _PATCH % ["#435c20", _E_FOREST],
	"cave": _FLAG % "#8f80e6" + _PATCH % ["#4636a0", _E_CAVE],
	"swamp": _FLAG % "#3fa8a6" + _PATCH % ["#185c5c", _E_SWAMP],
	"lava": _FLAG % "#ff6e3e" + _PATCH % ["#a22e12", _E_LAVA],
	"joker": _FLAG % "#a862ff" + _PATCH % ["#5e22b4", _E_JOKER],
	"legend": _FLAG % "#e8ac26" + _PATCH % ["#8e600a", _E_LEGEND],
}
