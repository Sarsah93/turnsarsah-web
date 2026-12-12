# 얼굴 시안 8 — 16비트 도트 (python3 tools/faction_gen/face_08.py)
# 대표 캐릭터 머리를 16×16 도트로 찍고, 진영색 둥근 네모 판 위에 올린 레트로 게임 아이콘.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from faces import *

COMMON = {"K": INK, "W": "#ffffff", "P": "#ff9fc4", "Y": "#ffd35c", "O": "#ff8a3d", "C": "#7ef0ff"}
GRID = {
 "meadow": ({"G": "#9be35a", "g": "#6cc04a"}, [
  "................",
  "......KKKK......",
  "....KKGGGGKK....",
  "...KGGGGGGGGK...",
  "K.KGGGGGGGGGGK.K",
  "KPKGGGGGGGGGGKPK",
  ".KPGGGGGGGGGGPK.",
  ".KPGKWGGGGKWGPK.",
  "..KGKKGGGGKKGK..",
  "..KPGGGGGGGGPK..",
  "..KGGGKGGKGGGK..",
  "...KGGGKKWGGK...",
  "....KKGGGGKK....",
  "......KKKK......",
  "................",
  "................"]),
 "desert": ({"B": "#2d6cf0", "S": "#ffe066"}, [
  ".......YY.......",
  ".....KKKKKK.....",
  "....KBBBBBBK....",
  "...KBYYYYYYBK...",
  "...KBBBBBBBBK...",
  "..KBKSSSSSSKBK..",
  "..KBSKWSSKWSBK..",
  "..KYSKKSSKKSYK..",
  "..KBSPSSSSPSBK..",
  "..KBKSSKKSSKBK..",
  ".KYBBKSSSSKBBYK.",
  ".KBBBBKKKKBBBBK.",
  ".KYYBBBBBBBBYYK.",
  ".KBBBBBBBBBBBBK.",
  ".KKKKKKKKKKKKKK.",
  "................"]),
 "forest": ({"G": "#5fcf62", "g": "#3fa04a"}, [
  "................",
  "..KKK......KKK..",
  ".KGgGK....KGgGK.",
  ".KGgGKKKKKKGgGK.",
  "..KKGGGGGGGGKK..",
  "..KGGGGGGGGGGK..",
  ".KGKKGGGGGGKKGK.",
  ".KGGGKWGGKWGGGK.",
  ".KGGGKKGGKKGGGK.",
  ".KGPGGGGGGGGPGK.",
  ".KGGKWGGGGWKGGK.",
  "..KGGKKKKKKGGK..",
  "..KGGGGGGGGGGK..",
  "...KKGGGGGGKK...",
  ".....KKKKKK.....",
  "................"]),
 "cave": ({"V": "#6a4aa8", "v": "#9a7ad8"}, [
  ".K............K.",
  ".KK..........KK.",
  ".KPK........KPK.",
  ".KPVK......KVPK.",
  ".KVVVKKKKKKVVVK.",
  "..KVVVVVVVVVVK..",
  "..KVWWVVVVWWVK..",
  ".KVWKWVVVVWKWVK.",
  ".KVWKKVVVVKKWVK.",
  ".KVVVVvOOvVVVVK.",
  ".KVVvvvvvvvvVVK.",
  "..KVvKKKKKKvVK..",
  "..KVvWvvvvWvVK..",
  "...KKvvvvvvKK...",
  ".....KKKKKK.....",
  "................"]),
 "swamp": ({"G": "#4aa040", "L": "#a8e07a", "d": "#2e7a2a"}, [
  "................",
  "...KKKK..KKKK...",
  "..KGWKGKKGKWGK..",
  "..KGKKGKKGKKGK..",
  "...KGGGGGGGGK...",
  "..KGGGdGGdGGGK..",
  ".KGGGGGGGGGGGGK.",
  ".KGGGGGGGGGGGGK.",
  ".KGGGdGGGGdGGGK.",
  "KGGLLLLLLLLLLGGK",
  "KGKWKKKKKKKKWKGK",
  "KGLLLLLLLLLLLLGK",
  ".KLLLLLLLLLLLLK.",
  "..KKLLLLLLLLKK..",
  "....KKKKKKKK....",
  "................"]),
 "lava": ({"D": "#2e2a3a", "d": "#4a4458"}, [
  ".......OK.......",
  "......KOOK......",
  "......KOYK......",
  "...K.KKKKKK.K...",
  "..KDKDDDDDDKDK..",
  ".KDDDDDDDDDDDDK.",
  "KDDdDDDDDDDDdDDK",
  ".KDDYYDDDDYYDDK.",
  "KDDDYWDDDDYWDDDK",
  ".KDDYYDDDDYYDDK.",
  "KDDODDDDDDDDODDK",
  ".KDDDDODDODDDDK.",
  "KDdDDDDOODDDDdDK",
  ".KDDKDDDDDDKDDK.",
  "..KK.KKKKKK.KK..",
  "................"]),
 "joker": ({"F": "#f4f1ff", "M": "#ff5fa2", "N": "#3a2d4f"}, [
  "..K..........K..",
  "..KK........KK..",
  "..KPK......KPK..",
  "..KFFKKKKKKFFK..",
  "..KFFFFFFFFFFK..",
  ".KFFFFFFFFFFFFK.",
  "KMKFFFFFFFFFFKMK",
  "KMKFNNNNNNNNFKMK",
  "KMKFNCWNNCWNFKMK",
  "KMKFNCCNNCCNFKMK",
  ".KKFNNNNNNNNFKK.",
  "..KFPFFFFFFPFK..",
  "..KFFFFMMFFFFK..",
  "...KFFFFFFFFK...",
  "....KKKKKKKK....",
  "................"]),
 "legend": ({"F": "#fbfbff", "N": "#3b4a6b"}, [
  "................",
  "..KKK......KKK..",
  ".KFPFK....KFPFK.",
  ".KFPFKKKKKKFPFK.",
  "..KKFFFFFFFFKK..",
  "..KFFFFFFFFFFK..",
  ".KFFFFFFFFFFFFK.",
  ".KFFKWFFFFKWFFK.",
  ".KFFKKFFFFKKFFK.",
  "KFPFFFFPPFFFFPFK",
  ".KFFFFFKKFFFFFK.",
  "..KFFFFFFFFFFK..",
  ".KNNNNNNNNNNNNK.",
  ".KNNNNNNNNNNNKNK",
  "..KKKKKKKKKKKNNK",
  ".............KK."]),
}

def pixel(land):
    pal, rows = GRID[land]
    pal = dict(COMMON, **pal)
    c = LAND_COL[land]
    s = '<rect x="3" y="3" width="42" height="42" rx="7" fill="%s" stroke="%s" stroke-width="2.4"/>' % (c, INK)
    s += '<rect x="6" y="6" width="36" height="36" rx="4" fill="#ffffff" opacity="0.18"/>'
    px = 2.25
    ox, oy = 24 - 8 * px, 24 - 8 * px
    for y, row in enumerate(rows):
        x = 0
        while x < 16:
            ch = row[x]
            if ch == '.':
                x += 1
                continue
            n = 1
            while x + n < 16 and row[x + n] == ch:
                n += 1
            s += '<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="%s"/>' % (ox + x * px, oy + y * px, n * px + 0.05, px + 0.05, pal[ch])
            x += n
    return s

write("face_08", ["진영 아이콘 얼굴 시안 8 — 16비트 도트 (Pixel art)",
                  "대표 캐릭터 머리를 16×16 도트로 찍어 진영색 판 위에 올린 레트로 아이콘. 칸이 커서 작은 크기에서도 또렷하다.",
                  "게임 본편(둥근 3D)과는 결이 달라, 업적·이벤트·한정 꾸미기용으로 어울린다. (tools/faction_gen/face_08.py 로 생성)"],
      {k: pixel(k) for k in LANDS})
