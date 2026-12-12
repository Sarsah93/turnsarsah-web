# 얼굴 시안 3 — 그림자 실루엣 (python3 tools/faction_gen/face_03.py)
# 밝은 진영색 원(무대 조명) 앞에 캐릭터 머리를 진한 진영색 한 덩어리 그림자로, 눈만 빛나게.
# "누구일까?" 하는 수수께끼 느낌. 귀·두건·불꽃 같은 머리 윤곽만으로 땅을 알아보게 한다.
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

DEEP = {"meadow": "#2f6a1e", "desert": "#7a4c10", "forest": "#3a5018", "cave": "#3a2c86",
        "swamp": "#145250", "lava": "#8a2a10", "joker": "#4a1a96", "legend": "#7a5008"}
GLOW = {"meadow": "#d8ffa8", "desert": "#fff2a8", "forest": "#e6f6b0", "cave": "#e0dcff",
        "swamp": "#c0fff4", "lava": "#ffe0a0", "joker": "#f0e0ff", "legend": "#fff6c0"}
# 빛나는 눈 위치 (머리 그림 좌표)
EYES = {"meadow": [(19.4, 27.4), (28.6, 27.4)], "desert": [(20.2, 24.6), (27.8, 24.6)], "forest": [(19.6, 27.2), (28.4, 27.2)],
        "cave": [(19.4, 25.4), (28.6, 25.4)], "swamp": [(17.4, 15.4), (30.6, 15.4)], "lava": [(19, 26.4), (29, 26.4)],
        "joker": [(19.6, 26.2), (28.4, 26.2)], "legend": [(19.6, 25), (28.4, 25)]}

def shadow(land):
    c = LAND_COL[land]
    dk = DEEP[land]
    s = '<defs><radialGradient id="l" cx="0.5" cy="0.42" r="0.6"><stop offset="0" stop-color="%s"/><stop offset="0.7" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient><clipPath id="c"><circle cx="24" cy="24" r="21.4"/></clipPath></defs>' % (GLOW[land], c, c)
    s += '<circle cx="24" cy="24" r="21.4" fill="url(#l)"/>'
    sil = head(land, 2.2, dk, face=False)
    sil = re.sub(r'fill="#[0-9a-fA-F]{6}"', 'fill="%s"' % dk, sil)
    sil = re.sub(r'stroke="#[0-9a-fA-F]{6}"', 'stroke="%s"' % dk, sil)
    sil = re.sub(r' opacity="[0-9.]+"', '', sil)
    if land == "desert":
        sil += '<rect x="17" y="30" width="14" height="12" fill="%s"/><circle cx="24" cy="8.4" r="2.6" fill="%s"/>' % (dk, dk)
        sil += '<path d="M12.2 28 L16 28 M11.8 33 L16.6 33 M11.4 38 L17 38 M35.8 28 L32 28 M36.2 33 L31.4 33 M36.6 38 L31 38 M15 14.4 C20 11.4 28 11.4 33 14.4" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round" opacity="0.55"/>' % c
    eyes = ''
    for (x, y) in EYES[land]:
        eyes += '<ellipse cx="%.1f" cy="%.1f" rx="2.6" ry="3" fill="#ffffff" opacity="0.35"/><ellipse cx="%.1f" cy="%.1f" rx="1.6" ry="2.1" fill="#ffffff"/>' % (x, y, x, y)
    # 바닥에서 올라오는 몸통 그림자 (어깨)
    body = '<path d="M8 48 C8 39 15 35.4 24 35.4 C33 35.4 40 39 40 48 Z" fill="%s"/>' % dk
    s += '<g clip-path="url(#c)">%s<g transform="translate(24 23) scale(0.9) translate(-24 -24)">%s%s</g></g>' % (body, sil, eyes)
    s += '<circle cx="24" cy="24" r="21.4" fill="none" stroke="%s" stroke-width="2.6"/>' % INK
    return s

write("face_03", ["진영 아이콘 얼굴 시안 3 — 그림자 실루엣 (Shadow silhouette)",
                  "조명 받은 진영색 원 앞에 대표 캐릭터를 진한 그림자 한 덩어리로, 눈만 하얗게 빛나게. 귀·두건·불꽃 같은 윤곽으로만 알아본다.",
                  "이목구비 대신 실루엣이라 작은 크기에서도 모양이 뭉개지지 않는다. (tools/faction_gen/face_03.py 로 생성)"],
      {k: shadow(k) for k in LANDS})
