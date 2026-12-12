# 진영 아이콘 시안 5 — 트럼프 카드 (Playing card)
# 갭데이가 카드 패 게임이라는 점을 살려, 살짝 기운 크림색 카드 한 장 + 진영색 속테두리·모서리 무늬,
# 가운데 상징은 카드 무늬(♠♥처럼)로 쓰는 진영색 실루엣. 다른 시안과 달리 바탕이 크림색이라 진영색 칩 위에서도 뜬다.
extends RefCounted

const _CARD := '<g transform="rotate(-7 24 24)"><rect x="10.5" y="4" width="27" height="40" rx="4.6" fill="#3a2d4f"/><rect x="10.5" y="3" width="27" height="39.6" rx="4.6" fill="#fffdf8" stroke="#3a2d4f" stroke-width="2.6"/><rect x="14" y="6.6" width="20" height="32.4" rx="2.4" fill="none" stroke="%s" stroke-width="1.5" opacity="0.85"/><path d="M15.6 8.6 L17.2 10.6 L15.6 12.6 L14 10.6 Z M32.4 33 L34 35 L32.4 37 L30.8 35 Z" fill="%s"/></g>'
const _PIP := '<g transform="rotate(-7 24 24)" fill="%s" stroke="#3a2d4f" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round">%s</g><g transform="rotate(-7 24 24)" fill="none" stroke="#ffffff" stroke-width="1.5" stroke-linecap="round" opacity="0.7">%s</g>'

const _E_MEADOW := '<path d="M24 22.8 L24 13.6 C28.8 13.6 30.6 18 24 22.8 Z M24 22.8 L33.2 22.8 C33.2 27.6 28.8 29.4 24 22.8 Z M24 22.8 L24 32 C19.2 32 17.4 27.6 24 22.8 Z M24 22.8 L14.8 22.8 C14.8 18 19.2 16.2 24 22.8 Z"/><circle cx="24" cy="22.8" r="1.6" fill="#fffdf8"/>'
const _H_MEADOW := '<path d="M25.6 16 C26.6 16.4 27 17.2 26.8 18"/>'
const _E_DESERT := '<path fill="none" stroke-width="4.4" d="M31.8 22.8 L34.0 22.8 M29.5 28.3 L31.1 29.9 M24.0 30.6 L24.0 32.8 M18.5 28.3 L16.9 29.9 M16.2 22.8 L14.0 22.8 M18.5 17.3 L16.9 15.7 M24.0 15.0 L24.0 12.8 M29.5 17.3 L31.1 15.7"/><path fill="none" stroke="#f2a93a" stroke-width="1.8" d="M31.8 22.8 L34.0 22.8 M29.5 28.3 L31.1 29.9 M24.0 30.6 L24.0 32.8 M18.5 28.3 L16.9 29.9 M16.2 22.8 L14.0 22.8 M18.5 17.3 L16.9 15.7 M24.0 15.0 L24.0 12.8 M29.5 17.3 L31.1 15.7"/><circle cx="24" cy="22.8" r="5.6"/>'
const _H_DESERT := '<path d="M21.4 21 C21.8 20 22.6 19.4 23.6 19.4"/>'
const _E_FOREST := '<path d="M16.4 17.6 V27.4 C16.4 31 31.6 31 31.6 27.4 V17.6 Z"/><ellipse cx="24" cy="17.6" rx="7.6" ry="2.8" fill="#fffdf8"/><path fill="none" d="M18.2 14.6 L15.2 11.6 M29.8 14.6 L32.8 11.6"/>'
const _H_FOREST := '<path d="M18.4 21.4 L20.6 26.6 L22.8 21.6 L25.2 26.8 L27.4 21.6 L29.6 26.6"/>'
const _E_CAVE := '<path d="M24 12 L28.2 17.2 V28.6 L24 33.2 L19.8 28.6 V17.2 Z"/><path d="M16.4 20.6 L18.6 23.4 V29.6 L16.4 31.4 L14.2 29.6 V23.4 Z M31.6 20.6 L33.8 23.4 V29.6 L31.6 31.4 L29.4 29.6 V23.4 Z"/>'
const _H_CAVE := '<path d="M22.2 18.6 V25"/>'
const _E_SWAMP := '<path d="M24 13.2 C27.8 17.2 27.8 25 24 30.2 C20.2 25 20.2 17.2 24 13.2 Z"/><path d="M22.6 30.6 C17.6 30.2 14.6 26.4 14.8 21.4 C18.8 22 21.6 25 22.6 30.6 Z M25.4 30.6 C30.4 30.2 33.4 26.4 33.2 21.4 C29.2 22 26.4 25 25.4 30.6 Z"/>'
const _H_SWAMP := '<path d="M22.6 18.6 C22.6 20.4 22.8 22.2 23.2 23.6"/>'
const _E_LAVA := '<path d="M13.4 18.4 H31.4 Q35 18.4 35.6 21.2 Q32.6 22.6 29.4 22.6 L28.2 25.2 H20 L18.8 22.6 H15.2 Q13.4 20.8 13.4 18.4 Z"/><path d="M19.6 25.2 H28.6 V27.8 H31.2 V31.8 H17 V27.8 H19.6 Z"/><path d="M30.6 11.4 L31.3 13.6 L33.4 14.3 L31.3 15 L30.6 17.2 L29.9 15 L27.8 14.3 L29.9 13.6 Z"/>'
const _H_LAVA := '<path d="M15.6 20 H22"/>'
const _E_JOKER := '<path d="M16 29 C16 24 15.2 20.6 14.2 18 C17.8 18.8 20.4 21.4 21.8 25 C21.6 20.4 22.2 16.8 24 13.8 C25.8 16.8 26.4 20.4 26.2 25 C27.6 21.4 30.2 18.8 33.8 18 C32.8 20.6 32 24 32 29 Z"/><rect x="15.4" y="29" width="17.2" height="3.6" rx="1.6"/><circle cx="14.2" cy="16.4" r="1.7"/><circle cx="24" cy="12.2" r="1.7"/><circle cx="33.8" cy="16.4" r="1.7"/>'
const _H_JOKER := '<path d="M23.2 18 C22.8 19.6 22.6 21.4 22.6 23"/>'
const _E_LEGEND := '<path d="M24 12.4 L27 19.4 L34.4 20.2 L28.8 25.2 L30.6 32.6 L24 28.6 L17.4 32.6 L19.2 25.2 L13.6 20.2 L21 19.4 Z"/>'
const _H_LEGEND := '<path d="M22.6 18.6 L21.6 21"/>'

const BODY := {
	"meadow": _CARD % ["#6cc04a", "#6cc04a"] + _PIP % ["#6cc04a", _E_MEADOW, _H_MEADOW],
	"desert": _CARD % ["#e8a83c", "#e8a83c"] + _PIP % ["#f2a93a", _E_DESERT, _H_DESERT],
	"forest": _CARD % ["#7f9f4c", "#7f9f4c"] + _PIP % ["#7f9f4c", _E_FOREST, _H_FOREST],
	"cave": _CARD % ["#8f80e6", "#8f80e6"] + _PIP % ["#8f80e6", _E_CAVE, _H_CAVE],
	"swamp": _CARD % ["#3fa8a6", "#3fa8a6"] + _PIP % ["#3fa8a6", _E_SWAMP, _H_SWAMP],
	"lava": _CARD % ["#ff6e3e", "#ff6e3e"] + _PIP % ["#ff6e3e", _E_LAVA, _H_LAVA],
	"joker": _CARD % ["#a862ff", "#a862ff"] + _PIP % ["#a862ff", _E_JOKER, _H_JOKER],
	"legend": _CARD % ["#e8ac26", "#e8ac26"] + _PIP % ["#f0b020", _E_LEGEND, _H_LEGEND],
}
