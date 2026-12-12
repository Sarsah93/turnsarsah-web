# 얼굴 시안 1 — 동전 초상 (python3 tools/faction_gen/face_01.py)
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

def coin(land):
    c = LAND_COL[land]
    s = '<circle cx="24" cy="24" r="21.4" fill="%s" stroke="%s" stroke-width="2.6"/>' % (c, INK)
    s += '<circle cx="24" cy="24" r="18" fill="none" stroke="#ffffff" stroke-width="1.4" opacity="0.45"/>'
    s += '<path d="M9.6 17 C11.6 11.6 16 7.8 21.4 6.8" fill="none" stroke="#ffffff" stroke-width="2.2" stroke-linecap="round" opacity="0.5"/>'
    # 머리를 동전 안에 맞춰 살짝 줄이고 아래로
    s += '<g transform="translate(24 25) scale(0.86) translate(-24 -25)">%s</g>' % head(land)
    return s

write("face_01", ["진영 아이콘 얼굴 시안 1 — 동전 초상 (Portrait coin)",
                  "진영색 동전 안에 그 땅 대표 캐릭터의 머리: 고블린 아이 / 스핑크스 / 오크 아이 / 꼬마 박쥐 / 아기 악어 / 숯뭉치 / 와일디 / 쉬쉬",
                  "가장 기본형. 게임 속 아바타(점수판 얼굴 칩)와 같은 문법이라 익히기 쉽다. (tools/faction_gen/face_01.py 로 생성)"],
      {k: coin(k) for k in LANDS})
