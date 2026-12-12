# 진영 아이콘 시안 9 생성기 — 리본 로제트 (python3 tools/faction_gen/crest_09.py)
import math, os
INK = "#3a2d4f"
C = {"meadow": ("#6cc04a", "#3c7a24", "#b6ec9a"), "desert": ("#e8a83c", "#8c5a12", "#ffe2a0"),
     "forest": ("#7f9f4c", "#435c20", "#c4dc98"), "cave": ("#8f80e6", "#4636a0", "#d4ccff"),
     "swamp": ("#3fa8a6", "#185c5c", "#9ae4dc"), "lava": ("#ff6e3e", "#a22e12", "#ffc0a0"),
     "joker": ("#a862ff", "#5e22b4", "#e0c4ff"), "legend": ("#e8ac26", "#8e600a", "#fff0a8")}
CX, CY = 24, 19.6

def rosette(base, dark, light):
    s = ''
    # 리본 꼬리 (뒤)
    for sx in (-1, 1):
        x0 = CX + sx * 3
        d = "M%.1f %.1f L%.1f 44.6 L%.1f 41.6 L%.1f 45.4 L%.1f %.1f Z" % (x0, CY, CX + sx * 6.4, CX + sx * 9.6, CX + sx * 13.4, CX + sx * 10.4, CY + 4)
        s += '<path d="%s" fill="%s" stroke="%s" stroke-width="2.2" stroke-linejoin="round"/>' % (d, dark if sx < 0 else base, INK)
    # 주름 테 (16꽃잎): 잉크 먼저 모두, 그다음 색
    pts = [(CX + 14.2 * math.cos(2 * math.pi * i / 16), CY + 14.2 * math.sin(2 * math.pi * i / 16)) for i in range(16)]
    s += ''.join('<circle cx="%.1f" cy="%.1f" r="4.4" fill="%s" stroke="%s" stroke-width="2.6"/>' % (x, y, INK, INK) for x, y in pts)
    s += '<circle cx="%d" cy="%.1f" r="14" fill="%s"/>' % (CX, CY, base)
    s += ''.join('<circle cx="%.1f" cy="%.1f" r="4.4" fill="%s"/>' % (x, y, base) for x, y in pts)
    s += ''.join('<path d="M%.1f %.1f L%.1f %.1f" stroke="%s" stroke-width="1.2" stroke-linecap="round" opacity="0.8"/>' % (CX + 11.6 * math.cos(a), CY + 11.6 * math.sin(a), CX + 16.6 * math.cos(a), CY + 16.6 * math.sin(a), light) for a in [2 * math.pi * (i + .5) / 16 for i in range(16)])
    s += '<circle cx="%d" cy="%.1f" r="11" fill="#fffdf8" stroke="%s" stroke-width="2.2"/>' % (CX, CY, INK)
    s += '<circle cx="%d" cy="%.1f" r="8.9" fill="none" stroke="%s" stroke-width="1" stroke-dasharray="1.6 1.4"/>' % (CX, CY, base)
    return s

L = 'fill="none" stroke="%s" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"' % INK
def F(c): return 'fill="%s" stroke="%s" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"' % (c, INK)
# 선 그림 상징 (원 안 r≈7.5, 중심 24,19.6) — 진영색 한 군데만 채움
E = {
 "meadow": lambda b, d, l: '<path d="M24 19.6 L24 12.8 C27.6 12.8 28.8 16 24 19.6 Z M24 19.6 L30.8 19.6 C30.8 23.2 27.6 24.4 24 19.6 Z" %s/><path d="M24 19.6 L24 26.4 C20.4 26.4 19.2 23.2 24 19.6 Z M24 19.6 L17.2 19.6 C17.2 16 20.4 14.8 24 19.6 Z" %s/>' % (F(b), L),
 "desert": lambda b, d, l: '<circle cx="24" cy="17.4" r="3.4" %s/><path d="M24 11.6 V12.4 M18.6 17.4 H19.4 M28.6 17.4 H29.4 M20.2 13.6 L20.8 14.2 M27.8 13.6 L27.2 14.2" %s/><path d="M16.8 25 C19 22.6 21.6 22.4 24 23.8 C26.4 22.4 29 22.6 31.2 25" %s/>' % (F(b), L, L),
 "forest": lambda b, d, l: '<path d="M17.6 18.6 V23.6 C17.6 26.6 30.4 26.6 30.4 23.6 V18.6" %s/><path d="M18.4 20.6 L20.6 24.8 L24 21 L27.4 24.8 L29.6 20.6" fill="none" stroke="%s" stroke-width="1.4" stroke-linejoin="round" stroke-linecap="round"/><ellipse cx="24" cy="18.6" rx="6.4" ry="2.2" %s/><path d="M18.2 12 L23.4 17.4 M29.8 12 L24.6 17.4" %s/><circle cx="18" cy="11.8" r="1.5" %s/><circle cx="30" cy="11.8" r="1.5" %s/>' % (F(b), "#fff6e0", F("#fff6e0"), L, F("#fff6e0"), F("#fff6e0")),
 "cave": lambda b, d, l: '<path d="M24 11.4 L26.8 14.8 V24.4 L24 27.2 L21.2 24.4 V14.8 Z" %s/><path d="M18.4 17.4 L20 19.4 V24.6 L18.4 26 L16.8 24.6 V19.4 Z M29.6 17.4 L31.2 19.4 V24.6 L29.6 26 L28 24.6 V19.4 Z" %s/>' % (F(b), L),
 "swamp": lambda b, d, l: '<path d="M24 12.2 C26.6 15 26.6 20.6 24 24.2 C21.4 20.6 21.4 15 24 12.2 Z" %s/><path d="M23 24.4 C19.4 24 17.2 21.4 17.4 17.8 M25 24.4 C28.6 24 30.8 21.4 30.6 17.8 M17.8 27 C21 26 27 26 30.2 27" %s/>' % (F(b), L),
 "lava": lambda b, d, l: '<path d="M16.6 16.2 H28.4 Q31 16.2 31.6 18.2 Q29.4 19.2 27.2 19.2 L26.4 21 H21.6 L20.8 19.2 H17.8 Q16.6 18 16.6 16.2 Z" %s/><path d="M21.2 21 H26.8 V22.8 H28.6 V25.4 H19.4 V22.8 H21.2 Z" %s/><path d="M28.8 11.4 V13.8 M27.6 12.6 H30" %s/>' % (F(b), L, L),
 "joker": lambda b, d, l: '<path d="M18.4 23.4 C18.4 20.2 17.8 18 17.2 16.4 C19.4 16.8 21 18.4 21.8 20.8 C21.8 17.8 22.4 15.4 24 13.4 C25.6 15.4 26.2 17.8 26.2 20.8 C27 18.4 28.6 16.8 30.8 16.4 C30.2 18 29.6 20.2 29.6 23.4 Z" %s/><path d="M18.2 23.4 H29.8 V26 H18.2 Z" %s/><circle cx="17.2" cy="15.2" r="1.1" %s/><circle cx="24" cy="12.2" r="1.1" %s/><circle cx="30.8" cy="15.2" r="1.1" %s/>' % (F(b), L, L, L, L),
 "legend": lambda b, d, l: '<path d="M24 11.4 L26 16.6 L31.4 17.2 L27.4 20.8 L28.6 26.2 L24 23.4 L19.4 26.2 L20.6 20.8 L16.6 17.2 L22 16.6 Z" %s/>' % F(b),
}
out = '''# 진영 아이콘 시안 9 — 리본 로제트 (Prize rosette)
# 대회 상장 리본처럼 주름진 진영색 테 + 두 갈래 리본 꼬리, 가운데 크림 원판에 잉크 선 그림 상징(진영색은 한 군데만).
# 다른 시안이 면(채움)으로 상징을 그렸다면, 이 시안은 선 그림이라 가장 "손그림 스티커" 같다. (tools/faction_gen/crest_09.py 로 생성)
extends RefCounted

const BODY := {
'''
for k, (b, d, l) in C.items():
    out += '\t"%s": \'%s\',\n' % (k, rosette(b, d, l) + E[k](b, d, l))
out += '}\n'
open(os.path.dirname(os.path.abspath(__file__)) + '/../../scripts/ui/faction_drafts/crest_09.gd', 'w').write(out)
