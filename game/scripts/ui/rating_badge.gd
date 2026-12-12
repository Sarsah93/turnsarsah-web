# 연령 등급 표시(타이틀 오른쪽 아래, 버전 옆). 등급은 스토어 심의(IARC, 한국은 게임물관리위원회 자체등급분류)를 받은 뒤 AGE 에 적는다.
# AGE = 0: 아직 심의 전 → 출시 빌드에서는 숨기고, 개발 빌드(BUILD == "dev")에서만 '심의 전' 자리를 보여 준다.
class_name RatingBadge
extends RefCounted

const AGE := 0                    # 0(심의 전) | 3(전체) | 7 | 12 | 15 | 18
const DESCRIPTORS := ["violence"] # 내용 정보: violence(판타지 폭력) …
## 한국 등급 표시 색(전체 초록 · 12 파랑 · 15 주황 · 18 빨강)
const AGE_COLOR := {0: "#9aa5b8", 3: "#2f9e44", 7: "#2f9e44", 12: "#1c7ed6", 15: "#f08c00", 18: "#e03131"}

static func visible_now() -> bool:
	return AGE > 0 or BuildInfo.BUILD == "dev"

static func make(size := 14) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := Style.hex(AGE_COLOR.get(AGE, "#9aa5b8"))
	var txt: String
	if AGE == 0:
		txt = TranslationServer.translate("RATING_PENDING")
	elif AGE <= 3:
		txt = TranslationServer.translate("RATING_ALL")
	else:
		txt = TranslationServer.translate("RATING_AGE") % AGE
	h.add_child(Style.chip(txt, col, size))
	if AGE > 0:
		for d in DESCRIPTORS:
			h.add_child(Style.chip(TranslationServer.translate("RATING_D_" + d), Color(1, 1, 1, 0.85), size - 2, Style.INK))
	return h
