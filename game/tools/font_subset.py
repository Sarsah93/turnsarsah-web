"""게임에 쓰는 기호·이모지 글꼴 서브셋 다시 만들기.
본 글꼴(Jua·Fredoka)에 없는 글자를 스크립트·번역 파일에서 모아,
이모지는 Noto Color Emoji 에서, 나머지 기호는 DejaVu Sans 에서 뽑아 작은 글꼴로 저장한다.
(웹에는 시스템 글꼴이 없어서, 여기 없는 글자는 네모(□)로 나온다.)
사용: python3 tools/font_subset.py [--check]
      python3 tools/font_subset.py --verify   (지금 들어 있는 글꼴로 화면 글자가 다 그려지는지만 확인, 빠지면 실패)
"""
import glob, os, subprocess, sys
from fontTools.ttLib import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
F = lambda p: os.path.join(ROOT, p)
EMOJI_SRC = "/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf"
SYM_SRC = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

def cmap(path):
    return set(TTFont(path, lazy=True).getBestCmap().keys())

def used_chars():
    chars = set()
    files = glob.glob(F("scripts/**/*.gd"), recursive=True) + glob.glob(F("i18n/*.csv"))
    for fn in files:
        if "/dev/" in fn:
            continue
        with open(fn, encoding="utf-8") as f:
            for line in f:
                # 주석은 화면에 안 나옴
                code = line.split("#")[0] if fn.endswith(".gd") and not line.lstrip().startswith('"') else line
                chars.update(ord(c) for c in code if ord(c) > 0x7e)
    return chars

def main():
    base = cmap(F("assets/fonts/Jua-Regular.ttf")) | cmap(F("assets/fonts/Fredoka.ttf"))
    emo_src, sym_src = cmap(EMOJI_SRC), cmap(SYM_SRC)
    need = {c for c in used_chars() if c not in base and not (0xAC00 <= c <= 0xD7A3)}
    need -= {0x2060}
    emo = {c for c in need if c in emo_src and c >= 0x2190}
    sym = {c for c in need - emo if c in sym_src}
    # 이모지로 그리면 더 예쁜 일반 기호(♠♥ 등)는 기호 글꼴 우선
    for c in list(emo):
        if c in sym_src and c < 0x1F000 and c not in (0x2B50, 0x26A1, 0x2728, 0x26A0, 0x2694, 0x23F8, 0x2600, 0x2744):
            emo.discard(c); sym.add(c)
    missing = need - emo - sym
    cjk = [c for c in missing if 0x3000 <= c <= 0x9FFF or 0xFF00 <= c <= 0xFFEF]
    other = sorted(missing - set(cjk))
    print(f"emoji {len(emo)}, symbols {len(sym)}, CJK (system/other font) {len(cjk)}, unresolved {len(other)}")
    if other:
        print("unresolved:", " ".join(f"{chr(c)}(U+{c:04X})" for c in other))
    if "--check" in sys.argv:
        return
    def sub(src, out, cps, extra=""):
        uni = ",".join(f"U+{c:04X}" for c in sorted(cps))
        subprocess.check_call(["pyftsubset", src, f"--unicodes={uni},U+FE0F,U+200D", f"--output-file={out}", "--layout-features=*", "--no-hinting"] + ([extra] if extra else []))
    sub(EMOJI_SRC, F("assets/fonts/NotoColorEmoji-Subset.ttf"), emo)
    sub(SYM_SRC, F("assets/fonts/Symbols-DejaVuSubset.ttf"), sym)
    print("written")

def cjk_subsets(ttc):
    """일본어·중국어(간체·번체) 글꼴: 번역 파일의 해당 언어 열에 쓰인 한자·가나만 Noto Sans CJK Bold 에서 뽑는다.
    ttc = NotoSansCJK-Bold.ttc (데비안 fonts-noto-cjk 패키지, SIL OFL)"""
    import csv
    cols = {"JP": 3, "SC": 4, "TC": 5}
    idx = {"JP": 0, "SC": 2, "TC": 3}
    for tag, col in cols.items():
        chars = set()
        for fn in glob.glob(F("i18n/*.csv")):
            with open(fn, encoding="utf-8") as f:
                for row in csv.reader(f):
                    if len(row) > col:
                        chars.update(ord(c) for c in row[col] if ord(c) >= 0x2E80)
        # 스크립트에 직접 쓴 한자·가나(언어 이름 日本語·简体·繁體 등)는 세 글꼴 모두에 — 어느 언어에서나 보이도록
        for fn in glob.glob(F("scripts/**/*.gd"), recursive=True):
            if "/dev/" in fn:
                continue
            with open(fn, encoding="utf-8") as f:
                for line in f:
                    if not line.lstrip().startswith("#"):
                        chars.update(ord(c) for c in line.split("#")[0] if 0x2E80 <= ord(c) <= 0x9FFF or 0xFF00 <= ord(c) <= 0xFFEF)
        chars.update(range(0x3000, 0x3040))  # 문장 부호
        uni = ",".join(f"U+{c:04X}" for c in sorted(chars))
        out = F(f"assets/fonts/NotoSansCJK{tag}-Subset.otf")
        subprocess.check_call(["pyftsubset", ttc, f"--font-number={idx[tag]}", f"--unicodes={uni}", f"--output-file={out}", "--layout-features=*", "--no-hinting", "--desubroutinize"])
        print(tag, len(chars), os.path.getsize(out) // 1024, "KB")

def verify():
    """배포되는 글꼴(assets/fonts)만으로 스크립트·번역의 모든 글자가 그려지는지 확인.
    데스크톱은 시스템 글꼴이 대신 그려 줘서 놓치기 쉽다 → 웹에서는 네모(□)로 나온다."""
    have = set()
    for fn in glob.glob(F("assets/fonts/*.ttf")) + glob.glob(F("assets/fonts/*.otf")):
        have |= cmap(fn)
    skip = {0x2060, 0xFE0F, 0x200D}
    miss = sorted(c for c in used_chars() if c not in have and c not in skip and not (0xAC00 <= c <= 0xD7A3))
    if miss:
        print("missing glyphs:", " ".join(f"{chr(c)}(U+{c:04X})" for c in miss))
        print("→ python3 tools/font_subset.py (기호·이모지) / --cjk <ttc> (한자·가나) 로 다시 만든 뒤 import")
        sys.exit(1)
    print("glyphs OK")

if __name__ != "__main__":
    pass
elif "--verify" in sys.argv:
    verify()
elif "--cjk" in sys.argv:
    cjk_subsets(sys.argv[sys.argv.index("--cjk") + 1])
else:
    main()
