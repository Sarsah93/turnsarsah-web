# 얼굴 시안 7 — 플랫 앱 아이콘 (python3 tools/faction_gen/face_07.py)
# 잉크 테두리 없이 면으로만: 진한 진영색 둥근 네모 위에 캐릭터 머리, 오른쪽 아래로 길게 떨어지는 긴 그림자.
# 앱 스토어 아이콘처럼 깔끔하고 현대적. 다른 시안들의 '잉크 선 스티커' 문법에서 가장 멀다.
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

DEEP = {"meadow": "#3f8a2a", "desert": "#b97a1e", "forest": "#556f2a", "cave": "#5a48c0",
        "swamp": "#23807e", "lava": "#d84a20", "joker": "#7a36d8", "legend": "#c08a10"}
SHADOW = {"meadow": "#2f6a1e", "desert": "#8c5a12", "forest": "#3e5420", "cave": "#43349a",
          "swamp": "#176260", "lava": "#a83614", "joker": "#5c22ae", "legend": "#94680a"}

def flat(land):
    s = '<defs><clipPath id="q"><rect x="3.6" y="3.6" width="40.8" height="40.8" rx="11"/></clipPath></defs>'
    s += '<rect x="3.6" y="3.6" width="40.8" height="40.8" rx="11" fill="%s"/>' % DEEP[land]
    h = head(land, 0.01)
    h = h.replace('stroke="%s" stroke-width="0.01"' % INK, 'stroke="none"')
    sil = re.sub(r'fill="#[0-9a-fA-F]{6}"', 'fill="%s"' % SHADOW[land], head(land, 0.01, face=False))
    sil = re.sub(r'stroke="#[0-9a-fA-F]{6}"', 'stroke="none"', sil)
    sil = re.sub(r' opacity="[0-9.]+"', '', sil)
    long_sh = ''.join('<g transform="translate(%.1f %.1f)">%s</g>' % (i * 0.9, i * 0.9, sil) for i in range(1, 22))
    s += '<g clip-path="url(#q)"><g transform="translate(24 25) scale(0.86) translate(-24 -25)">%s%s</g>' % (long_sh, h)
    s += '<path d="M3.6 14.6 C3.6 8.6 8.6 3.6 14.6 3.6 H33.4 C39.4 3.6 44.4 8.6 44.4 14.6 V17 C32 13 16 13 3.6 17 Z" fill="#ffffff" opacity="0.12"/></g>'
    return s

write("face_07", ["진영 아이콘 얼굴 시안 7 — 플랫 앱 아이콘 (Flat long-shadow)",
                  "잉크 테두리 없이 면으로만 그린 대표 캐릭터 머리, 진한 진영색 둥근 네모 바탕, 오른쪽 아래로 긴 그림자.",
                  "앱 아이콘처럼 깔끔하고 현대적이다. 게임의 다른 UI(잉크 선)와는 결이 달라 홈 화면·외부 홍보용에 어울린다. (tools/faction_gen/face_07.py 로 생성)"],
      {k: flat(k) for k in LANDS})
