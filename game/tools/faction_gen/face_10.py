# 얼굴 시안 10 — 리소 인쇄 (python3 tools/faction_gen/face_10.py)
# 크림 종이 위 두 도 인쇄: 진영색 면 판(살짝 어긋남) + 진영 진한색 선 판, 뒤에 형광 분홍 망점 원.
# 인쇄물·포스터 같은 질감. 다른 시안의 '스티커/장난감' 느낌과 달리 그래픽 디자인 쪽.
import os, re, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

INKC = {"meadow": "#2f6a1e", "desert": "#8a5410", "forest": "#3a5018", "cave": "#3a2c86",
        "swamp": "#145250", "lava": "#9a2e10", "joker": "#4a1a96", "legend": "#7a5008"}
RISO = "#ff6aa8"

def halftone(c):
    s = ''
    for y in range(0, 13):
        for x in range(0, 13):
            px, py = 6 + x * 3 + (1.5 if y % 2 else 0), 6 + y * 3
            d = math.hypot(px - 24, py - 24)
            r = max(0, 1.25 - d / 16)
            if r > 0.15 and px < 43:
                s += '<circle cx="%.1f" cy="%.1f" r="%.2f" fill="%s"/>' % (px, py, r, c)
    return s

def riso(land):
    c = LAND_COL[land]
    ink = INKC[land]
    s = '<rect x="3.4" y="3.4" width="41.2" height="41.2" rx="6" fill="#fff8ec" stroke="%s" stroke-width="2.2"/>' % INK
    s += halftone(RISO)
    pink = re.sub(r'fill="#[0-9a-fA-F]{6}"', 'fill="%s"' % c, head(land, 1.6, c, face=False))
    pink = re.sub(r'stroke="#[0-9a-fA-F]{6}"', 'stroke="%s"' % c, pink)
    pink = re.sub(r' opacity="[0-9.]+"', '', pink)
    line = head(land, 1.6, ink)
    line = re.sub(r'fill="#(?!3a2d4f|ffffff|ff9fc4|7ef0ff|ffc94d)[0-9a-fA-F]{6}"', 'fill="none"', line)
    line = line.replace('fill="#3a2d4f"', 'fill="%s"' % ink).replace('fill="#ff9fc4"', 'fill="%s"' % ink).replace('fill="#7ef0ff"', 'fill="#fff8ec"').replace('fill="#ffc94d"', 'fill="#fff8ec"')
    line = re.sub(r'stroke="#(?!ffffff)[0-9a-fA-F]{6}"', 'stroke="%s"' % ink, line)
    line = re.sub(r'<(circle|ellipse)([^>]*)fill="#ffffff"([^>]*)/>', '', line)  # 눈 하이라이트 빼기(인쇄 느낌)
    s += '<g transform="translate(24 24.4) scale(0.84) translate(-24 -24)"><g transform="translate(1.4 1.2)" opacity="0.8">%s</g>%s</g>' % (pink, line)
    return s

write("face_10", ["진영 아이콘 얼굴 시안 10 — 리소 인쇄 (Risograph print)",
                  "크림 종이 위 인쇄 느낌: 진영색 면 판을 살짝 어긋나게 깔고, 진영 진한색 선 판으로 대표 캐릭터를 찍은 모습. 뒤에 형광 분홍 망점 원.",
                  "인쇄물·포스터 같은 그래픽 질감. 화면 아이콘보다는 굿즈·홍보물·로딩 화면에 어울린다. (tools/faction_gen/face_10.py 로 생성)"],
      {k: riso(k) for k in LANDS})
