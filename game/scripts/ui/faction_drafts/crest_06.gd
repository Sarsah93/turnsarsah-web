# 진영 아이콘 시안 6 — 젤리 사탕 (Jelly gumdrop)
# 게임의 젤리 테마(말랑한 UI)와 맞춘 반투명 젤리 덩어리: 위쪽 밝은 그라데이션 + 큰 광택, 상징은 테두리 없는
# 통통한 흰 사탕 모양(아래로 진영 진한색 그림자). 잉크 선이 가장 적어 부드럽고, 시안 중 제일 "말랑"하다.
extends RefCounted

const _JELLY := '<defs><radialGradient id="j" cx="0.38" cy="0.3" r="0.78"><stop offset="0" stop-color="%s"/><stop offset="0.55" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient></defs><path d="M24 5.6 C33.8 5.6 40.4 12.8 41.6 23.6 C43 34.6 40.6 42.6 24 42.6 C7.4 42.6 5 34.6 6.4 23.6 C7.6 12.8 14.2 5.6 24 5.6 Z" fill="url(#j)" stroke="#3a2d4f" stroke-width="2.6" stroke-linejoin="round"/><ellipse cx="16.6" cy="13.6" rx="5.6" ry="3" transform="rotate(-32 16.6 13.6)" fill="#ffffff" opacity="0.75"/><circle cx="11.4" cy="20.2" r="1.4" fill="#ffffff" opacity="0.7"/><path d="M12 37.6 C17 40 31 40 36 37.6" fill="none" stroke="#ffffff" stroke-width="1.6" stroke-linecap="round" opacity="0.35"/>'
# 통통한 사탕 상징: 진한색 그림자(아래로 1.4) + 흰 몸(같은 색 테로 살을 찌움)
const _CANDY := '<g transform="translate(0 1.4)" fill="%s" stroke="%s" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round">%s</g><g fill="#fffdf8" stroke="#fffdf8" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round">%s</g><g fill="none" stroke="%s" stroke-width="1.5" stroke-linejoin="round" stroke-linecap="round" opacity="0.8">%s</g>'

const _E_MEADOW := '<path d="M24 24.4 L24 15 C28.8 15 30.6 19.6 24 24.4 Z M24 24.4 L33.4 24.4 C33.4 29.2 28.8 31 24 24.4 Z M24 24.4 L24 33.8 C19.2 33.8 17.4 29.2 24 24.4 Z M24 24.4 L14.6 24.4 C14.6 19.6 19.2 17.8 24 24.4 Z"/>'
const _E_DESERT := '<circle cx="24" cy="21.4" r="5"/><path fill="none" stroke-width="2.4" d="M24 12.6 V13.8 M16 15.8 L16.8 16.6 M32 15.8 L31.2 16.6 M13.6 22 H14.8 M34.4 22 H33.2"/><path d="M13 33.6 C16.4 29.6 20.8 29.2 24.4 31.4 C27.6 29.6 31.8 30 35 33.6 Z"/>'
const _E_FOREST := '<path d="M16.4 20.4 V29.2 C16.4 32.6 31.6 32.6 31.6 29.2 V20.4 Z"/><ellipse cx="24" cy="18.6" rx="7.8" ry="2.6"/><path fill="none" stroke-width="2.4" d="M17.6 12.6 L21 16.2 M30.4 12.6 L27 16.2"/>'
const _E_CAVE := '<path d="M24 12.6 L27 16.8 V30 L24 33 L21 30 V16.8 Z"/><path d="M15.4 21 L17.4 23.6 V30.6 L15.4 32.2 L13.4 30.6 V23.6 Z M32.6 21 L34.6 23.6 V30.6 L32.6 32.2 L30.6 30.6 V23.6 Z"/>'
const _E_SWAMP := '<path d="M24 13.4 C27.8 17.4 27.8 25.6 24 30.8 C20.2 25.6 20.2 17.4 24 13.4 Z"/><path d="M22.4 31.2 C17.4 30.8 14.2 27 14.4 21.8 C18.6 22.4 21.4 25.4 22.4 31.2 Z M25.6 31.2 C30.6 30.8 33.8 27 33.6 21.8 C29.4 22.4 26.6 25.4 25.6 31.2 Z"/><path fill="none" stroke-width="2" d="M15.4 34.6 C19.6 33.2 28.4 33.2 32.6 34.6"/>'
const _E_LAVA := '<path d="M13.4 20 H31.4 Q35 20 35.6 22.8 Q32.6 24.2 29.4 24.2 L28.2 26.8 H20 L18.8 24.2 H15.2 Q13.4 22.4 13.4 20 Z"/><path d="M19.6 27.6 H28.6 V30 H31.2 V33.4 H17 V30 H19.6 Z"/><path d="M30.4 12.4 L31.1 14.6 L33.2 15.3 L31.1 16 L30.4 18.2 L29.7 16 L27.6 15.3 L29.7 14.6 Z"/>'
const _E_JOKER := '<path d="M16 30.4 C16 25.4 15.2 22 14.2 19.4 C17.8 20.2 20.4 22.8 21.8 26.4 C21.6 21.8 22.2 18.2 24 15.2 C25.8 18.2 26.4 21.8 26.2 26.4 C27.6 22.8 30.2 20.2 33.8 19.4 C32.8 22 32 25.4 32 30.4 Z"/><rect x="15.4" y="30.4" width="17.2" height="3.4" rx="1.6"/><circle cx="14.2" cy="17.6" r="1.7"/><circle cx="24" cy="13.4" r="1.7"/><circle cx="33.8" cy="17.6" r="1.7"/>'
const _D_MEADOW := ''
const _D_DESERT := ''
const _D_FOREST := '<ellipse cx="24" cy="18.6" rx="7.8" ry="2.6"/><path d="M17.2 22.8 L19.8 28.6 L22.4 23 L25.6 29 L28.2 23 L30.8 28.6"/>'
const _D_CAVE := '<path d="M24 18 V28.6"/>'
const _D_SWAMP := '<path d="M24 18 V27"/>'
const _D_LAVA := '<path d="M19.4 26.8 H28.8"/>'
const _D_JOKER := '<path d="M15.4 30.6 H32.6"/>'
const _D_LEGEND := '<circle cx="24" cy="24.2" r="1.6"/>'
const _E_LEGEND := '<path d="M24 13 C25 20 26.2 22.4 34.6 24.2 C26.2 26 25 28.4 24 35.4 C23 28.4 21.8 26 13.4 24.2 C21.8 22.4 23 20 24 13 Z"/>'

# [밝은 빛, 몸, 가장자리, 그림자]
const BODY := {
	"meadow": _JELLY % ["#c8f4a8", "#74c852", "#4c9a30"] + _CANDY % ["#3c7a24", "#3c7a24", _E_MEADOW, _E_MEADOW, "#3c7a24", _D_MEADOW],
	"desert": _JELLY % ["#ffe6a8", "#efae42", "#c08422"] + _CANDY % ["#8c5a12", "#8c5a12", _E_DESERT, _E_DESERT, "#8c5a12", _D_DESERT],
	"forest": _JELLY % ["#d6e8a8", "#86a652", "#5c7a32"] + _CANDY % ["#435c20", "#435c20", _E_FOREST, _E_FOREST, "#435c20", _D_FOREST],
	"cave": _JELLY % ["#dcd6ff", "#9688ec", "#6656c4"] + _CANDY % ["#4636a0", "#4636a0", _E_CAVE, _E_CAVE, "#4636a0", _D_CAVE],
	"swamp": _JELLY % ["#b0eee6", "#46b0ae", "#277c7a"] + _CANDY % ["#185c5c", "#185c5c", _E_SWAMP, _E_SWAMP, "#185c5c", _D_SWAMP],
	"lava": _JELLY % ["#ffd0b0", "#ff7646", "#d04a20"] + _CANDY % ["#a22e12", "#a22e12", _E_LAVA, _E_LAVA, "#a22e12", _D_LAVA],
	"joker": _JELLY % ["#ead6ff", "#ae6aff", "#8040dc"] + _CANDY % ["#5e22b4", "#5e22b4", _E_JOKER, _E_JOKER, "#5e22b4", _D_JOKER],
	"legend": _JELLY % ["#fff0b0", "#eeb230", "#bc8210"] + _CANDY % ["#8e600a", "#8e600a", _E_LEGEND, _E_LEGEND, "#8e600a", _D_LEGEND],
}
