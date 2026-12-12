# 진영 얼굴 시안 공용: 땅별 대표 캐릭터의 머리 그림 (viewBox 48, 게임 모델 색·특징 기준)
# 그린펠트 고블린 아이 / 선다이얼 스핑크스 / 드럼우드 오크 아이 / 에코 할로우 꼬마 박쥐
# 머클 늪 아기 악어 / 용암 지대 숯뭉치 / 조커 와일디 / 전설 쉬쉬
import os
INK = "#3a2d4f"
LANDS = ["meadow", "desert", "forest", "cave", "swamp", "lava", "joker", "legend"]
LAND_COL = {"meadow": "#6cc04a", "desert": "#e0a03a", "forest": "#7a9a4a", "cave": "#8a7ae0",
            "swamp": "#3aa0a0", "lava": "#ff6a3a", "joker": "#a35cff", "legend": "#e0a020"}
PINK = "#ff9fc4"

def st(w=2.2, ink=INK):
    return 'stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"' % (ink, w)

def eye(x, y, r=2.1, col=INK, hi=True):
    s = '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (x, y, r, col)
    if hi:
        s += '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#ffffff"/>' % (x + r * 0.35, y - r * 0.4, r * 0.38)
    return s

def blush(x, y, rx=2.4, op=0.7):
    return '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" opacity="%s"/>' % (x, y, rx, rx * 0.55, PINK, op)

def head(land, w=2.2, ink=INK, face=True):
    """캐릭터 머리 한 개 (중심 대략 24,26 · 폭 ~34). w=잉크 두께, face=False 면 이목구비 없이 실루엣 부분만."""
    S = st(w, ink)
    f = ''
    if land == "meadow":  # 고블린 아이: 연두 피부, 옆으로 길쭉한 뾰족 귀
        g = '<path d="M14 25 C10 22.6 6 20 2.6 18.4 C4.4 23.8 8.6 28.6 14.4 30.4 Z" fill="#9be35a" %s/>' % S
        g += '<path d="M34 25 C38 22.6 42 20 45.4 18.4 C43.6 23.8 39.4 28.6 33.6 30.4 Z" fill="#9be35a" %s/>' % S
        g += '<path d="M12.6 25.6 C10 24 7.6 22.6 5.8 21.8 C7 24.6 9.4 27 12.6 28.2 Z M35.4 25.6 C38 24 40.4 22.6 42.2 21.8 C41 24.6 38.6 27 35.4 28.2 Z" fill="%s" opacity="0.8"/>' % PINK
        g += '<ellipse cx="24" cy="27" rx="12.4" ry="11.4" fill="#9be35a" %s/>' % S
        g += '<path d="M19 16.6 C21 14.2 23 13.8 24.6 15.8 C25.4 13.6 27.6 13.6 28.6 15.6" fill="none" %s/>' % st(w * 0.8, ink)
        if face:
            f = eye(19.4, 27.4) + eye(28.6, 27.4) + blush(16.6, 31.2) + blush(31.4, 31.2)
            f += '<path d="M21.4 32.2 C23 33.8 25 33.8 26.6 32.2" fill="none" %s/><path d="M25.2 33 L25.8 34.6 L26.4 32.6" fill="#ffffff" %s/>' % (st(1.5, ink), st(0.9, ink))
    elif land == "desert":  # 스핑크스: 노란 얼굴 + 파란 줄무늬 두건(네메스)
        g = '<path d="M9.4 40.6 L11 22 C11 12.4 16.6 7.6 24 7.6 C31.4 7.6 37 12.4 37 22 L38.6 40.6 L30.6 40.6 L29.6 32 H18.4 L17.4 40.6 Z" fill="#2d6cf0" %s/>' % S
        g += '<path d="M12.2 28 L16 28 M11.8 33 L16.6 33 M11.4 38 L17 38 M35.8 28 L32 28 M36.2 33 L31.4 33 M36.6 38 L31 38 M15 14.4 C20 11.4 28 11.4 33 14.4" fill="none" stroke="#ffd35c" stroke-width="2" stroke-linecap="round"/>'
        g += '<ellipse cx="24" cy="24.6" rx="9.4" ry="10" fill="#ffe066" %s/>' % S
        g += '<path d="M14.6 18.6 C18.4 16 29.6 16 33.4 18.6" fill="none" stroke="#2d6cf0" stroke-width="3.4" stroke-linecap="round"/>'
        if face:
            f = eye(20.2, 24.6, 1.9) + eye(27.8, 24.6, 1.9)
            f += '<path d="M17 23.2 L18.4 23.8 M31 23.2 L29.6 23.8" %s/>' % st(1.2, ink)
            f += blush(17.8, 28.4, 1.9) + blush(30.2, 28.4, 1.9)
            f += '<path d="M22.6 29.4 C23.4 30.2 24.6 30.2 25.4 29.4" fill="none" %s/>' % st(1.4, ink)
            f += '<circle cx="24" cy="10.4" r="1.9" fill="#ffd35c" %s/>' % st(1.1, ink)
    elif land == "forest":  # 오크 아이: 짙은 연두, 동그란 귀, 아래 송곳니, 굵은 눈썹
        g = '<circle cx="12.4" cy="17.4" r="4.4" fill="#5fcf62" %s/><circle cx="35.6" cy="17.4" r="4.4" fill="#5fcf62" %s/>' % (S, S)
        g += '<circle cx="12.6" cy="17.6" r="2" fill="#3fa04a"/><circle cx="35.4" cy="17.6" r="2" fill="#3fa04a"/>'
        g += '<path d="M24 13.4 C33 13.4 37.8 19 37.8 26.6 C37.8 34.8 32 39.6 24 39.6 C16 39.6 10.2 34.8 10.2 26.6 C10.2 19 15 13.4 24 13.4 Z" fill="#5fcf62" %s/>' % S
        if face:
            f = '<path d="M16.6 22.8 L21.4 24 M31.4 22.8 L26.6 24" %s/>' % st(1.9, ink)
            f += eye(19.6, 27.2) + eye(28.4, 27.2) + blush(16.2, 31.4) + blush(31.8, 31.4)
            f += '<path d="M19.6 33.2 C22.4 35 25.6 35 28.4 33.2" fill="none" %s/>' % st(1.6, ink)
            f += '<path d="M20.4 34 L20.8 31.4 L22 33.8 Z M27.6 34 L27.2 31.4 L26 33.8 Z" fill="#fffdf8" %s/>' % st(1, ink)
    elif land == "cave":  # 꼬마 박쥐: 보라 털뭉치, 크게 솟은 귀, 작은 송곳니
        g = '<path d="M13.4 22 L9.6 5.6 L20.4 15.4 Z" fill="#6a4aa8" %s/><path d="M34.6 22 L38.4 5.6 L27.6 15.4 Z" fill="#6a4aa8" %s/>' % (S, S)
        g += '<path d="M13.6 18.6 L11.6 9.6 L17.8 15.4 Z M34.4 18.6 L36.4 9.6 L30.2 15.4 Z" fill="%s" opacity="0.85"/>' % PINK
        g += '<circle cx="24" cy="27" r="12.6" fill="#6a4aa8" %s/>' % S
        g += '<ellipse cx="24" cy="31.4" rx="7.4" ry="5.4" fill="#9a7ad8"/>'
        if face:
            f = '<circle cx="19.4" cy="25.4" r="3.4" fill="#ffffff" %s/><circle cx="28.6" cy="25.4" r="3.4" fill="#ffffff" %s/>' % (st(1.2, ink), st(1.2, ink))
            f += eye(19.8, 25.8, 1.8) + eye(28.2, 25.8, 1.8)
            f += '<path d="M22.6 29.4 L24 30.6 L25.4 29.4 Z" fill="#ffb347" %s/>' % st(1, ink)
            f += '<path d="M21.2 32.4 C22.8 33.6 25.2 33.6 26.8 32.4" fill="none" %s/><path d="M22 32.8 L22.6 34.6 L23.2 33.1 M24.8 33.1 L25.4 34.6 L26 32.8" fill="#ffffff" %s/>' % (st(1.3, ink), st(0.9, ink))
    elif land == "swamp":  # 아기 악어: 짙은 초록, 위로 솟은 눈 혹, 넓은 주둥이
        g = '<circle cx="17.4" cy="15.4" r="5" fill="#4aa040" %s/><circle cx="30.6" cy="15.4" r="5" fill="#4aa040" %s/>' % (S, S)
        g += '<path d="M24 14.6 C34 14.6 38.6 19.6 38.6 25 C38.6 26.8 38 28.2 37 29.4 C39 31 39.6 33.4 38.4 35.8 C36.6 39.4 30.8 41 24 41 C17.2 41 11.4 39.4 9.6 35.8 C8.4 33.4 9 31 11 29.4 C10 28.2 9.4 26.8 9.4 25 C9.4 19.6 14 14.6 24 14.6 Z" fill="#4aa040" %s/>' % S
        g += '<path d="M12 31 C16 29.4 32 29.4 36 31 C37.6 33.6 36 37.6 24 38.6 C12 37.6 10.4 33.6 12 31 Z" fill="#a8e07a"/>'
        g += '<circle cx="16" cy="25" r="1.1" fill="#2e7a2a"/><circle cx="32" cy="25" r="1.1" fill="#2e7a2a"/><circle cx="24" cy="21.6" r="1.1" fill="#2e7a2a"/>'
        if face:
            f = eye(17.4, 15.4, 2.2) + eye(30.6, 15.4, 2.2)
            f += '<circle cx="21" cy="28.4" r="0.9" fill="%s"/><circle cx="27" cy="28.4" r="0.9" fill="%s"/>' % (ink, ink)
            f += '<path d="M13 31.6 C18 33.6 30 33.6 35 31.6" fill="none" %s/>' % st(1.5, ink)
            f += '<path d="M16.4 32.4 L17.4 34.4 L18.4 32.8 M29.6 32.8 L30.6 34.4 L31.6 32.4" fill="#ffffff" %s/>' % st(0.9, ink)
            f += blush(12.8, 27, 1.8, 0.6) + blush(35.2, 27, 1.8, 0.6)
    elif land == "lava":  # 숯뭉치: 까만 복슬 공, 머리 위 불꽃 한 가닥, 노랗게 빛나는 눈
        g = '<path d="M24 9 C27 9 29.2 14 24 16.4 C18.8 14 21 9 24 9 Z" fill="#ff8a3d" %s/><path d="M24 11.4 C25.4 12 25.6 14 24 15 C22.4 14 22.6 12 24 11.4 Z" fill="#ffd35c"/>' % S
        import math
        pts = []
        for i in range(14):
            a = 2 * math.pi * i / 14 - math.pi / 2
            pts.append((24 + 14 * math.cos(a), 27 + 13.4 * math.sin(a)))
        d = 'M%.1f %.1f ' % pts[0]
        for i in range(14):
            p1 = pts[(i + 1) % 14]
            a = 2 * math.pi * (i + 0.5) / 14 - math.pi / 2
            c = (24 + 17.4 * math.cos(a), 27 + 16.6 * math.sin(a))
            d += 'Q%.1f %.1f %.1f %.1f ' % (c + p1)
        g += '<path d="%sZ" fill="#2e2a3a" %s/>' % (d, S)
        if face:
            f = '<ellipse cx="19" cy="26.4" rx="2.6" ry="3.4" fill="#ffc94d"/><ellipse cx="29" cy="26.4" rx="2.6" ry="3.4" fill="#ffc94d"/>'
            f += '<ellipse cx="19.6" cy="25.2" rx="0.9" ry="1.2" fill="#ffffff"/><ellipse cx="29.6" cy="25.2" rx="0.9" ry="1.2" fill="#ffffff"/>'
            f += '<path d="M20.4 32 C22.4 34 25.6 34 27.6 32" fill="none" stroke="#ff8a3d" stroke-width="1.8" stroke-linecap="round"/>'
            f += '<circle cx="14.6" cy="31" r="1.6" fill="#ff6a3a" opacity="0.7"/><circle cx="33.4" cy="31" r="1.6" fill="#ff6a3a" opacity="0.7"/>'
    elif land == "joker":  # 와일디: 하얀 양철 머리, 분홍 귀구슬, 사막여우 귀 안테나, 까만 화면에 하늘색 눈
        g = '<path d="M15 16 L12.6 6.4 L20.4 13.4 Z M33 16 L35.4 6.4 L27.6 13.4 Z" fill="#f4f1ff" %s/>' % S
        g += '<path d="M15.2 13.6 L14.2 9.4 L17.8 12.6 Z M32.8 13.6 L33.8 9.4 L30.2 12.6 Z" fill="%s"/>' % PINK
        g += '<circle cx="8.6" cy="27" r="4.4" fill="#ff5fa2" %s/><circle cx="39.4" cy="27" r="4.4" fill="#ff5fa2" %s/>' % (S, S)
        g += '<rect x="10.6" y="13" width="26.8" height="26" rx="10" fill="#f4f1ff" %s/>' % S
        g += '<rect x="14" y="21" width="20" height="10.6" rx="5.3" fill="#3a2d4f"/>'
        g += '<circle cx="7.6" cy="25.6" r="1.2" fill="#ffffff" opacity="0.8"/><circle cx="38.4" cy="25.6" r="1.2" fill="#ffffff" opacity="0.8"/>'
        if face:
            f = '<ellipse cx="19.6" cy="26.2" rx="2.4" ry="2.8" fill="#7ef0ff"/><ellipse cx="28.4" cy="26.2" rx="2.4" ry="2.8" fill="#7ef0ff"/>'
            f += '<circle cx="20.4" cy="25.2" r="0.8" fill="#ffffff"/><circle cx="29.2" cy="25.2" r="0.8" fill="#ffffff"/>'
            f += '<path d="M21.8 35 C23.2 36.2 24.8 36.2 26.2 35" fill="none" stroke="#ff5fa2" stroke-width="1.6" stroke-linecap="round"/>'
            f += blush(15.4, 34.4, 1.8) + blush(32.6, 34.4, 1.8)
    elif land == "legend":  # 쉬쉬: 하얀 족제비, 동그란 귀, 남색 목도리, 분홍 코, 수염
        g = '<circle cx="15.4" cy="16.4" r="3.8" fill="#fbfbff" %s/><circle cx="32.6" cy="16.4" r="3.8" fill="#fbfbff" %s/>' % (S, S)
        g += '<circle cx="15.6" cy="16.6" r="1.8" fill="%s"/><circle cx="32.4" cy="16.6" r="1.8" fill="%s"/>' % (PINK, PINK)
        g += '<ellipse cx="24" cy="25.6" rx="12.2" ry="11.2" fill="#fbfbff" %s/>' % S
        g += '<path d="M11 35.4 C16 39 32 39 37 35.4 L38.4 40.6 C31 43.6 17 43.6 9.6 40.6 Z" fill="#3b4a6b" %s/>' % S
        g += '<path d="M30 39.4 L33 45.4 L36.4 44 L34.6 38.6" fill="#3b4a6b" %s/>' % S
        if face:
            f = eye(19.6, 25, 2) + eye(28.4, 25, 2) + blush(16.4, 29.6, 2) + blush(31.6, 29.6, 2)
            f += '<path d="M22.8 28.4 H25.2 L24 29.8 Z" fill="%s" %s/>' % (PINK, st(1, ink))
            f += '<path d="M24 29.8 V31 M22.2 31.8 C23 32.4 25 32.4 25.8 31.8" fill="none" %s/>' % st(1.2, ink)
            f += '<path d="M14.4 28 L9.6 27 M14.6 30 L10 30.6 M33.6 28 L38.4 27 M33.4 30 L38 30.6" %s/>' % st(0.9, ink)
    return g + f

def write(draft, title_lines, bodies):
    out = ''.join('# %s\n' % t for t in title_lines) + 'extends RefCounted\n\nconst BODY := {\n'
    for k in LANDS:
        out += '\t"%s": \'%s\',\n' % (k, bodies[k])
    out += '}\n'
    open(os.path.dirname(os.path.abspath(__file__)) + '/../../scripts/ui/faction_drafts/%s.gd' % draft, 'w').write(out)
