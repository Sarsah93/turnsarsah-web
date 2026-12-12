# 얼굴 시안 5 — 꼬마 피규어 (python3 tools/faction_gen/face_05.py)
# 진영색 받침대 위에 선 대표 캐릭터 전신(2등신)이 그 땅 물건을 하나 들고 있다:
# 고블린 바람개비 / 스핑크스 해 지팡이 / 오크 북 / 박쥐 결정 / 악어 연꽃 / 숯뭉치 망치 / 와일디 조커 카드 / 쉬쉬 별 지팡이
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

SKIN = {"meadow": "#9be35a", "desert": "#ffe066", "forest": "#5fcf62", "cave": "#6a4aa8",
        "swamp": "#4aa040", "lava": "#2e2a3a", "joker": "#f4f1ff", "legend": "#fbfbff"}
BELLY = {"meadow": "#ffffff", "desert": "#fff6c8", "forest": "#ffffff", "cave": "#9a7ad8",
         "swamp": "#a8e07a", "lava": "#2e2a3a", "joker": "#ffd0e8", "legend": "#ffffff"}
PANTS = {"meadow": "#a0603a", "desert": "#2d6cf0", "forest": "#7a4a2a", "cave": "#4a3488",
         "swamp": "#2e7a2a", "lava": "#2e2a3a", "joker": "#ff5fa2", "legend": "#3b4a6b"}
S = st(1.8)

def prop(land):
    if land == "meadow":
        return ('<path d="M35.4 36 L36.4 18.6" stroke="%s" stroke-width="3.4" stroke-linecap="round"/><path d="M35.4 36 L36.4 18.6" stroke="#c98e5c" stroke-width="1.4" stroke-linecap="round"/>' % INK
                + '<path d="M36.4 18.6 L36.4 12.4 C39.8 12.4 41 15.4 36.4 18.6 Z M36.4 18.6 L42.6 18.6 C42.6 22 39.6 23.2 36.4 18.6 Z M36.4 18.6 L36.4 24.8 C33 24.8 31.8 21.8 36.4 18.6 Z M36.4 18.6 L30.2 18.6 C30.2 15.2 33.2 14 36.4 18.6 Z" fill="#ff9fc4" %s/>' % S)
    if land == "desert":
        return ('<path d="M35.4 37 L36 20" stroke="%s" stroke-width="3.4" stroke-linecap="round"/><path d="M35.4 37 L36 20" stroke="#ffd35c" stroke-width="1.4" stroke-linecap="round"/>' % INK
                + '<circle cx="36" cy="17.2" r="3.6" fill="#ff8a4a" %s/><path d="M36 11 V12 M41.4 13.2 L40.6 14 M30.6 13.2 L31.4 14 M42.4 17.2 H41.6 M29.6 17.2 H30.4" %s/>' % (S, st(1.4)))
    if land == "forest":
        return ('<path d="M17.4 31.4 V36.6 C17.4 39.4 30.6 39.4 30.6 36.6 V31.4 Z" fill="#ef6f5e" %s/><ellipse cx="24" cy="31.4" rx="6.6" ry="2.2" fill="#fff6e0" %s/>' % (S, S)
                + '<path d="M18.4 33.6 L20.6 37.4 L22.8 34 L25.2 37.6 L27.4 34 L29.6 37.4" fill="none" stroke="#ffd35c" stroke-width="1.2" stroke-linejoin="round"/>')
    if land == "cave":
        return '<path d="M36.6 18.4 L39.4 22 V29.4 L36.6 32 L33.8 29.4 V22 Z" fill="#a8f0ff" %s/><path d="M35.6 22.4 V27.6" stroke="#ffffff" stroke-width="1.2" stroke-linecap="round"/>' % S
    if land == "swamp":
        return ('<path d="M35.6 37 L36 27" stroke="#2e7a2a" stroke-width="1.6" stroke-linecap="round"/>'
                + '<path d="M36 27 C31.8 26.6 29.6 23.8 29.8 20.4 C33 20.8 35 23.2 36 27 Z M36 27 C40.2 26.6 42.4 23.8 42.2 20.4 C39 20.8 37 23.2 36 27 Z" fill="#ff9fc4" %s/><path d="M36 17 C38.4 19.6 38.4 24 36 27 C33.6 24 33.6 19.6 36 17 Z" fill="#ffd0e3" %s/>' % (S, S))
    if land == "lava":
        return ('<path d="M36.6 36 L38.4 23" stroke="%s" stroke-width="3.4" stroke-linecap="round"/><path d="M36.6 36 L38.4 23" stroke="#c98e5c" stroke-width="1.4" stroke-linecap="round"/>' % INK
                + '<rect x="33.4" y="18.4" width="10.4" height="5.6" rx="1.4" fill="#9aa8c0" %s transform="rotate(8 38.6 21.2)"/>' % S)
    if land == "joker":
        return ('<g transform="rotate(14 37 24)"><rect x="32" y="16.6" width="10" height="14" rx="2" fill="#fffdf8" %s/>' % S
                + '<path d="M37 19.8 L38.6 23.6 L37 27.4 L35.4 23.6 Z" fill="#a35cff"/><circle cx="34.2" cy="18.8" r="0.9" fill="#ff5fa2"/></g>')
    if land == "legend":
        return ('<path d="M35.6 37 L36.6 22" stroke="%s" stroke-width="3.4" stroke-linecap="round"/><path d="M35.6 37 L36.6 22" stroke="#ffd35c" stroke-width="1.4" stroke-linecap="round"/>' % INK
                + '<path d="M36.8 13.2 L38.4 17 L42.4 17.4 L39.4 20 L40.4 24 L36.8 21.8 L33.2 24 L34.2 20 L31.2 17.4 L35.2 17 Z" fill="#ffe36a" %s/>' % S)
    return ''

def figure(land):
    c = LAND_COL[land]
    s = '<ellipse cx="24" cy="42.4" rx="16.4" ry="4.4" fill="%s" stroke="%s" stroke-width="2.2"/><ellipse cx="24" cy="41.6" rx="12" ry="2.4" fill="#ffffff" opacity="0.3"/>' % (c, INK)
    sk = SKIN[land]
    if land == "lava":
        # 숯뭉치는 몸이 곧 머리: 크게 + 작은 발
        s += '<ellipse cx="19.6" cy="41" rx="3" ry="1.8" fill="#2e2a3a" %s/><ellipse cx="28.4" cy="41" rx="3" ry="1.8" fill="#2e2a3a" %s/>' % (S, S)
        s += '<g transform="translate(23 26.6) scale(0.86) translate(-24 -27)">%s</g>' % head(land)
        s += prop(land)
        s += '<circle cx="34.6" cy="33.4" r="2.6" fill="#2e2a3a" %s/>' % S
        return s
    # 발
    s += '<ellipse cx="19.6" cy="40.8" rx="3.2" ry="2" fill="%s" %s/><ellipse cx="28.4" cy="40.8" rx="3.2" ry="2" fill="%s" %s/>' % (sk, S, sk, S)
    # 몸통 + 바지
    s += '<path d="M16.4 27.6 C16.4 24.4 31.6 24.4 31.6 27.6 L32.4 36.6 C32.4 40.4 15.6 40.4 15.6 36.6 Z" fill="%s" %s/>' % (sk, S)
    s += '<path d="M15.8 34.4 H32.2 L32.4 36.6 C32.4 40.4 15.6 40.4 15.6 36.6 Z" fill="%s" %s/>' % (PANTS[land], S)
    s += '<ellipse cx="24" cy="30.6" rx="4.4" ry="3.2" fill="%s"/>' % BELLY[land]
    if land == "joker":
        s += '<circle cx="24" cy="30.6" r="2.6" fill="#a8f0ff" %s/><path d="M22.6 29.6 L25.4 31.6" stroke="#ff9fc4" stroke-width="1"/>' % st(1.2)
    if land == "legend":
        s += '<path d="M16.8 26.6 C20 28.4 28 28.4 31.2 26.6 L31.6 29.2 C28 31 20 31 16.4 29.2 Z" fill="#3b4a6b" %s/>' % S
    # 왼팔
    if land == "cave":
        s += '<path d="M16.8 28.4 L8.4 25 L10.6 30 L8 33 L15.8 33.4 Z" fill="#6a4aa8" %s/>' % S
    else:
        s += '<ellipse cx="14.8" cy="31.4" rx="2.4" ry="3.4" fill="%s" %s transform="rotate(18 14.8 31.4)"/>' % (sk, S)
    # 머리
    s += '<g transform="translate(24 15.6) scale(0.66) translate(-24 -26)">%s</g>' % head(land, 2.6)
    if land == "forest":
        # 오크는 북을 배 앞에 안고 북채를 듦
        s += prop(land)
        s += '<path d="M33 30.4 L37.6 25.4" stroke="%s" stroke-width="3.2" stroke-linecap="round"/><path d="M33 30.4 L37.6 25.4" stroke="#e8c49a" stroke-width="1.2" stroke-linecap="round"/>' % INK
        s += '<ellipse cx="33.2" cy="31.4" rx="2.4" ry="3" fill="%s" %s/>' % (sk, S)
        return s
    s += prop(land)
    # 오른손 (물건 잡은 손)
    if land == "cave":
        s += '<path d="M31.2 28.4 L39.6 25 L37.4 30 L40 33 L32.2 33.4 Z" fill="#6a4aa8" %s/>' % S
    else:
        s += '<circle cx="35.4" cy="31" r="2.6" fill="%s" %s/>' % (sk, S)
    return s

write("face_05", ["진영 아이콘 얼굴 시안 5 — 꼬마 피규어 (Mini figure)",
                  "진영색 받침대에 선 대표 캐릭터 전신(2등신)이 그 땅 물건을 들고 있다: 바람개비 / 해 지팡이 / 북 / 결정 / 연꽃 / 망치 / 조커 카드 / 별 지팡이.",
                  "머리만이 아니라 몸·소품까지 있어 '이 땅 사람'이 가장 잘 드러난다. 대신 작은 크기에서는 얼굴이 작다. (tools/faction_gen/face_05.py 로 생성)"],
      {k: figure(k) for k in LANDS})
