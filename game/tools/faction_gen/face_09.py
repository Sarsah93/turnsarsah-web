# 얼굴 시안 9 — 펠트 인형 (python3 tools/faction_gen/face_09.py)
# 진영색 펠트 원판(가장자리 담요 바느질) 위에 대표 캐릭터를 천 인형 머리로: 부드러운 갈색 실 테두리,
# 안쪽 점선 홈질, 단추 눈(구멍 넷), X자 실 입. 손으로 만든 굿즈 같은 따뜻함.
import os, re, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

THREAD = "#5a4660"
EYES = {"meadow": [(19.4, 27.4), (28.6, 27.4)], "desert": [(20.2, 24.6), (27.8, 24.6)], "forest": [(19.6, 27.2), (28.4, 27.2)],
        "cave": [(19.4, 25.4), (28.6, 25.4)], "swamp": [(17.4, 15.4), (30.6, 15.4)], "lava": [(19, 26.4), (29, 26.4)],
        "joker": [(19.6, 26.2), (28.4, 26.2)], "legend": [(19.6, 25), (28.4, 25)]}
MOUTH = {"meadow": (24, 32.6), "desert": (24, 29.6), "forest": (24, 33.4), "cave": (24, 31.8), "swamp": (24, 32.4),
         "lava": (24, 32.4), "joker": (24, 35.2), "legend": (24, 31)}
BTN = {"meadow": "#3a2d4f", "desert": "#2d4a9c", "forest": "#3a2d4f", "cave": "#ffffff", "swamp": "#3a2d4f",
       "lava": "#ffc94d", "joker": "#7ef0ff", "legend": "#3b4a6b"}

def button(x, y, col):
    s = '<circle cx="%.1f" cy="%.1f" r="2.5" fill="%s" stroke="%s" stroke-width="0.9"/>' % (x, y, col, THREAD)
    hole = "#fffdf8" if col in ("#3a2d4f", "#2d4a9c", "#3b4a6b") else THREAD
    for dx, dy in ((-0.7, -0.7), (0.7, -0.7), (-0.7, 0.7), (0.7, 0.7)):
        s += '<circle cx="%.1f" cy="%.1f" r="0.38" fill="%s"/>' % (x + dx, y + dy, hole)
    return s

def plush(land):
    c = LAND_COL[land]
    s = '<circle cx="24" cy="24" r="21.6" fill="%s" stroke="%s" stroke-width="2"/>' % (c, THREAD)
    # 담요 바느질 테
    for i in range(28):
        a = 2 * math.pi * i / 28
        s += '<path d="M%.1f %.1f L%.1f %.1f" stroke="#fffdf8" stroke-width="1" stroke-linecap="round" opacity="0.75"/>' % (24 + 21.2 * math.cos(a), 24 + 21.4 * math.sin(a), 24 + 19.4 * math.cos(a), 24 + 19.4 * math.sin(a))
    s += '<circle cx="24" cy="24" r="19.4" fill="none" stroke="#fffdf8" stroke-width="0.9" opacity="0.75"/>'
    h = head(land, 1.8, THREAD, face=False)
    stitch = re.sub(r'fill="#[0-9a-fA-F]{6}"', 'fill="none"', h)
    stitch = re.sub(r'stroke="#[0-9a-fA-F]{6}" stroke-width="[0-9.]+"', 'stroke="#fffdf8" stroke-width="0.8" stroke-dasharray="1.3 1.1"', stitch)
    stitch = re.sub(r' opacity="[0-9.]+"', '', stitch)
    g = h + '<g transform="translate(24 26) scale(0.9) translate(-24 -26)" opacity="0.85">%s</g>' % stitch
    for (x, y) in EYES[land]:
        g += button(x, y, BTN[land])
    mx, my = MOUTH[land]
    g += '<path d="M%.1f %.1f Q%.1f %.1f %.1f %.1f" fill="none" stroke="%s" stroke-width="1.2" stroke-linecap="round"/>' % (mx - 2, my - 0.6, mx, my + 1.8, mx + 2, my - 0.6, THREAD)
    g += '<path d="M%.1f %.1f V%.1f M%.1f %.1f V%.1f" stroke="%s" stroke-width="0.8" stroke-linecap="round"/>' % (mx - 1, my - 0.4, my + 1.4, mx + 1, my - 0.4, my + 1.4, THREAD)
    g += blush(EYES[land][0][0] - 2.6, EYES[land][0][1] + 4, 2, 0.55) + blush(EYES[land][1][0] + 2.6, EYES[land][1][1] + 4, 2, 0.55)
    s += '<g transform="translate(24 24.6) scale(0.8) translate(-24 -24.6)">%s</g>' % g
    return s

write("face_09", ["진영 아이콘 얼굴 시안 9 — 펠트 인형 (Felt plush)",
                  "진영색 펠트 원판(가장자리 담요 바느질) 위에 대표 캐릭터를 천 인형 머리로: 부드러운 실 테두리, 안쪽 점선 홈질, 단추 눈, X자 실 입.",
                  "잉크 대신 실 색을 써서 가장 포근하다. 굿즈(인형·키링) 디자인과 이어 쓰기 좋다. (tools/faction_gen/face_09.py 로 생성)"],
      {k: plush(k) for k in LANDS})
