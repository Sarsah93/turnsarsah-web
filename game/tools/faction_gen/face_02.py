# 얼굴 시안 2 — 빼꼼 (python3 tools/faction_gen/face_02.py)
# 진영색 상자(둥근 네모) 뒤에서 캐릭터가 머리를 내밀고, 두 손으로 상자 앞턱을 붙잡고 있다.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

DARK = {"meadow": "#3f8a2a", "desert": "#a8701e", "forest": "#506a2a", "cave": "#5446ae",
        "swamp": "#20706e", "lava": "#b8401c", "joker": "#6a2ac0", "legend": "#9a6a0a"}
LIGHT = {"meadow": "#c8f4a8", "desert": "#ffe6a8", "forest": "#d6e8a8", "cave": "#dcd6ff",
         "swamp": "#b0eee6", "lava": "#ffd0b0", "joker": "#ead6ff", "legend": "#fff0b0"}
HAND = {"meadow": "#9be35a", "desert": "#ffe066", "forest": "#5fcf62", "cave": "#6a4aa8",
        "swamp": "#4aa040", "lava": "#2e2a3a", "joker": "#f4f1ff", "legend": "#fbfbff"}

def peek(land):
    c = LAND_COL[land]
    s = '<defs><clipPath id="b"><rect x="4.4" y="4.4" width="39.2" height="39.2" rx="9"/></clipPath></defs>'
    s += '<rect x="4.4" y="4.4" width="39.2" height="39.2" rx="9" fill="%s"/>' % LIGHT[land]
    # 배경 무늬: 진영색 물방울 점
    s += '<g clip-path="url(#b)"><circle cx="11" cy="11" r="2" fill="%s" opacity="0.35"/><circle cx="37" cy="10" r="1.6" fill="%s" opacity="0.35"/><circle cx="40" cy="22" r="2.4" fill="%s" opacity="0.3"/><circle cx="8" cy="24" r="1.4" fill="%s" opacity="0.35"/>' % (c, c, c, c)
    s += '<g transform="translate(24 23) scale(1.02) translate(-24 -24)">%s</g></g>' % head(land)
    # 앞턱(상자 앞면)
    s += '<path d="M4.4 33.4 H43.6 V34.6 C43.6 39.6 39.6 43.6 34.6 43.6 H13.4 C8.4 43.6 4.4 39.6 4.4 34.6 Z" fill="%s" stroke="%s" stroke-width="2.2" stroke-linejoin="round"/>' % (c, INK)
    s += '<path d="M8 36.6 H40" stroke="#ffffff" stroke-width="1.4" stroke-linecap="round" opacity="0.45"/>'
    # 두 손
    for x in (14.6, 33.4):
        s += '<ellipse cx="%.1f" cy="33.6" rx="3.8" ry="3" fill="%s" stroke="%s" stroke-width="1.8"/>' % (x, HAND[land], INK)
        s += '<path d="M%.1f 32.4 V35 M%.1f 32.4 V35" stroke="%s" stroke-width="1" stroke-linecap="round" opacity="0.7"/>' % (x - 1.2, x + 1.2, INK)
    s += '<rect x="4.4" y="4.4" width="39.2" height="39.2" rx="9" fill="none" stroke="%s" stroke-width="2.6"/>' % INK
    return s

write("face_02", ["진영 아이콘 얼굴 시안 2 — 빼꼼 (Peekaboo)",
                  "진영색 상자 뒤에서 대표 캐릭터가 머리를 내밀고 두 손으로 앞턱을 붙잡은 모습. 머리 윗부분이 상자 테에 걸려 잘려 보여 '숨어 있다가 나온' 느낌.",
                  "네모 틀이라 원형 칩들 사이에서 구별되고, 손이 있어 캐릭터성이 가장 강하다. (tools/faction_gen/face_02.py 로 생성)"],
      {k: peek(k) for k in LANDS})
