"""앱 아이콘 합성: 3D 와일디 렌더(투명 배경) + 분홍 원형 배경 + 부채꼴 카드 테두리.
사용: python3 tools/make_icon.py <bot.png>
출력: icon.png(1024 불투명, iOS/프로젝트), assets/icon/icon_round.png(동그란 배지),
      assets/icon/android_192.png, assets/icon/adaptive_fg.png, assets/icon/adaptive_bg.png (432)
"""
import math, sys
from PIL import Image, ImageDraw, ImageFilter

INK = (58, 45, 79)
CARD_DOTS = [(255, 95, 162), (255, 178, 30), (63, 191, 127), (58, 155, 255)]

def background(n):
    """분홍 방사형 그라데이션 + 위쪽 부채꼴 카드들"""
    bg = Image.new("RGBA", (n, n))
    px = bg.load()
    c = n / 2
    for y in range(n):
        for x in range(n):
            d = min(1.0, math.hypot(x - c, y - c * 0.9) / (n * 0.62))
            a = (255, 236, 246)
            b = (255, 150, 200)
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * d ** 1.4) for i in range(3)) + (255,)
    # 카드 부채: 로고와 같은 모양을 뒤쪽 위에 옅게
    cards = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    k = n / 1024
    cw, ch = int(92 * k), int(128 * k)
    for i in range(9):
        ang = -64 + i * 16
        card = Image.new("RGBA", (cw + 8, ch + 8), (0, 0, 0, 0))
        d = ImageDraw.Draw(card)
        d.rounded_rectangle([4, 4, cw + 3, ch + 3], radius=int(14 * k), fill=(255, 255, 255, 235), outline=INK + (255,), width=max(2, int(6 * k)))
        col = CARD_DOTS[i % 4]
        r = int(14 * k)
        d.ellipse([cw / 2 + 4 - r, ch / 2 + 4 - r, cw / 2 + 4 + r, ch / 2 + 4 + r], fill=col + (255,))
        card = card.rotate(-ang, resample=Image.BICUBIC, expand=True)
        rad = n * 0.40
        cx = c + math.sin(math.radians(ang)) * rad
        cy = n * 0.56 - math.cos(math.radians(ang)) * rad
        cards.alpha_composite(card, (int(cx - card.width / 2), int(cy - card.height / 2)))
    faded = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    faded = Image.blend(faded, cards, 0.55)
    bg.alpha_composite(faded)
    return bg

def place_bot(canvas, bot, height_frac, cy_frac):
    n = canvas.width
    b = bot.crop(bot.getbbox())
    s = n * height_frac / b.height
    b = b.resize((int(b.width * s), int(b.height * s)), Image.LANCZOS)
    # 바닥 그림자
    sh = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    w = b.width * 0.55
    y = n * cy_frac + b.height / 2 - n * 0.02
    d.ellipse([n / 2 - w / 2, y - n * 0.035, n / 2 + w / 2, y + n * 0.035], fill=INK + (70,))
    sh = sh.filter(ImageFilter.GaussianBlur(n * 0.012))
    canvas.alpha_composite(sh)
    canvas.alpha_composite(b, (int(n / 2 - b.width / 2), int(n * cy_frac - b.height / 2)))
    return canvas

def round_badge(img, border_frac=0.028):
    n = img.width
    ss = 4
    mask = Image.new("L", (n * ss, n * ss), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, n * ss - 1, n * ss - 1], fill=255)
    mask = mask.resize((n, n), Image.LANCZOS)
    out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    ring = Image.new("RGBA", (n * ss, n * ss), (0, 0, 0, 0))
    bw = int(n * border_frac * ss)
    ImageDraw.Draw(ring).ellipse([0, 0, n * ss - 1, n * ss - 1], outline=INK + (255,), width=bw)
    out.alpha_composite(ring.resize((n, n), Image.LANCZOS))
    return out

def main():
    bot = Image.open(sys.argv[1]).convert("RGBA")
    full = place_bot(background(1024), bot, 0.66, 0.57)
    full.convert("RGB").save("icon.png")
    badge = round_badge(full.copy())
    badge.save("assets/icon/icon_round.png")
    badge.resize((192, 192), Image.LANCZOS).save("assets/icon/android_192.png")
    # 안드로이드 적응형: 가운데 66% 안전 영역 안에 봇
    fg = place_bot(Image.new("RGBA", (432, 432), (0, 0, 0, 0)), bot, 0.5, 0.52)
    fg.save("assets/icon/adaptive_fg.png")
    background(432).convert("RGB").save("assets/icon/adaptive_bg.png")

main()
