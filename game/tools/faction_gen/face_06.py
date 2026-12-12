# 얼굴 시안 6 — 폴라로이드 (python3 tools/faction_gen/face_06.py)
# 살짝 기운 즉석 사진 한 장: 흰 테두리(아래가 두꺼움) 안에 진영색 배경과 대표 캐릭터 얼굴, 위에 반투명 마스킹 테이프.
# 아래 여백에는 진영색 작은 하트/별 낙서. 카드 게임 '수집' 느낌.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

LIGHT = {"meadow": "#c8f4a8", "desert": "#ffe6a8", "forest": "#d6e8a8", "cave": "#dcd6ff",
         "swamp": "#b0eee6", "lava": "#ffd0b0", "joker": "#ead6ff", "legend": "#fff0b0"}
TILT = {"meadow": -6, "desert": 5, "forest": -4, "cave": 6, "swamp": -5, "lava": 4, "joker": -7, "legend": 5}

def photo(land):
    c = LAND_COL[land]
    a = TILT[land]
    s = '<g transform="rotate(%d 24 25)">' % a
    s += '<rect x="7.4" y="5.4" width="33.2" height="39.6" rx="2.4" fill="%s" opacity="0.25" transform="translate(1 1.4)"/>' % INK
    s += '<rect x="7.4" y="5.4" width="33.2" height="39.6" rx="2.4" fill="#fffdf8" stroke="%s" stroke-width="2.2"/>' % INK
    s += '<defs><clipPath id="p"><rect x="10.4" y="8.4" width="27.2" height="26.4" rx="1"/></clipPath><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>' % (LIGHT[land], c)
    s += '<rect x="10.4" y="8.4" width="27.2" height="26.4" rx="1" fill="url(#g)"/>'
    s += '<g clip-path="url(#p)"><g transform="translate(24 24.4) scale(0.8) translate(-24 -24)">%s</g></g>' % head(land, 2.4)
    s += '<rect x="10.4" y="8.4" width="27.2" height="26.4" rx="1" fill="none" stroke="%s" stroke-width="1.2" opacity="0.5"/>' % INK
    # 아래 여백 낙서
    s += '<path d="M28.6 38.2 C28.6 36.8 30.6 36.6 31 38 C31.4 36.6 33.4 36.8 33.4 38.2 C33.4 39.8 31 41.2 31 41.2 C31 41.2 28.6 39.8 28.6 38.2 Z" fill="%s" stroke="%s" stroke-width="1"/>' % (c, INK)
    s += '<path d="M13.4 39.4 C15.4 38.2 17.6 40.4 19.6 39.2 C21.2 38.2 22.6 39.6 24 39" fill="none" stroke="%s" stroke-width="1.2" stroke-linecap="round" opacity="0.55"/>' % INK
    s += '</g>'
    # 테이프 (기울기와 반대로)
    s += '<rect x="17" y="1.6" width="14" height="6" rx="0.8" fill="#fff2b8" opacity="0.85" stroke="%s" stroke-width="0.9" transform="rotate(%d 24 4.6)"/>' % (INK, -a - 4)
    return s

write("face_06", ["진영 아이콘 얼굴 시안 6 — 폴라로이드 (Instant photo)",
                  "살짝 기운 즉석 사진: 흰 테두리 안 진영색 그라데이션 배경에 대표 캐릭터 얼굴, 위에 마스킹 테이프, 아래 여백에 하트 낙서.",
                  "캐릭터를 '모으는' 느낌이라 도감·컬렉션 화면과 잘 어울린다. (tools/faction_gen/face_06.py 로 생성)"],
      {k: photo(k) for k in LANDS})
