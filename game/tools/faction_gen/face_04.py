# 얼굴 시안 4 — 낙서장 (python3 tools/faction_gen/face_04.py)
# 크림색 종이 원 위에 진영색 물감 얼룩 하나, 그 위에 캐릭터를 진영 진한색 펜 선 하나로만 그린 낙서.
# 면 채움이 없고 선만 있어 가장 가볍고 손그림 같다.
import os, re, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

PEN = {"meadow": "#2f6a1e", "desert": "#8a5410", "forest": "#3a5018", "cave": "#3a2c86",
       "swamp": "#145250", "lava": "#9a2e10", "joker": "#4a1a96", "legend": "#7a5008"}

def splash(cx, cy, r, seed):
    pts = []
    n = 11
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1 + 0.16 * math.sin(i * 2.7 + seed) + 0.08 * math.cos(i * 4.1 + seed * 2)
        pts.append((cx + r * k * math.cos(a), cy + r * k * math.sin(a)))
    d = 'M%.1f %.1f ' % ((pts[0][0] + pts[-1][0]) / 2, (pts[0][1] + pts[-1][1]) / 2)
    for i in range(n):
        p = pts[i]; q = pts[(i + 1) % n]
        d += 'Q%.1f %.1f %.1f %.1f ' % (p[0], p[1], (p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
    return d + 'Z'

def doodle(land, seed):
    c = LAND_COL[land]
    pen = PEN[land]
    s = '<circle cx="24" cy="24" r="21.6" fill="#fffaf0" stroke="%s" stroke-width="2.2"/>' % INK
    s += '<path d="%s" fill="%s" opacity="0.55"/>' % (splash(25.4, 26, 13.4, seed), c)
    s += '<circle cx="11.4" cy="35.6" r="1.6" fill="%s" opacity="0.5"/><circle cx="37.4" cy="12" r="1.1" fill="%s" opacity="0.5"/>' % (c, c)
    h = head(land, 1.7, pen)
    # 면 채움을 모두 지우고(눈동자·볼 제외) 선만 남김
    h = re.sub(r'fill="#(?!3a2d4f|ffffff|ff9fc4|7ef0ff|ffc94d)[0-9a-fA-F]{6}"', 'fill="none"', h)
    h = h.replace('fill="#3a2d4f"', 'fill="%s"' % pen)
    s += '<g transform="translate(24 24.4) scale(0.88) translate(-24 -24)">%s</g>' % h
    return s

write("face_04", ["진영 아이콘 얼굴 시안 4 — 낙서장 (Sketchbook doodle)",
                  "크림 종이 원에 진영색 물감 얼룩, 그 위에 대표 캐릭터를 진영 진한색 펜 선으로만 그린 낙서. 채움 없이 선과 눈동자·볼만 남긴다.",
                  "가장 가볍고 손맛이 있다. 대신 작은 크기에서는 선이 가늘어 약하다. (tools/faction_gen/face_04.py 로 생성)"],
      {k: doodle(k, i * 1.3) for i, k in enumerate(LANDS)})
