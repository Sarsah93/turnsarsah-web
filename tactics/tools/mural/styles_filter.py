# 벽화풍 시안: 치비 보스 렌더 → 6가지 고대 양식 후처리 (방향 제시용)
import sys, os, numpy as np, random
from PIL import Image, ImageFilter, ImageOps, ImageDraw, ImageChops, ImageEnhance
SRC, OUT = sys.argv[1], sys.argv[2]
S = 720
def load(p):
    im = Image.open(p).convert('RGB')
    w, h = im.size
    im = im.crop((90, 40, w-90, h-140)).resize((S, S), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    mask = (255*3 - a.sum(2)) > 30
    m = Image.fromarray((mask*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1))
    return im, m
def noise(seed, scale=6, amp=1.0):
    rng = np.random.default_rng(seed)
    n = rng.random((S//scale+1, S//scale+1))
    im = Image.fromarray((n*255).astype(np.uint8)).resize((S, S), Image.BICUBIC)
    return np.asarray(im).astype(np.float32)/255*amp
def tint(gray, dark, light):
    g = np.asarray(gray).astype(np.float32)[..., None]/255
    d, l = np.array(dark, np.float32), np.array(light, np.float32)
    return Image.fromarray((d + (l-d)*g).clip(0, 255).astype(np.uint8))
def edges(im, t=40, thick=3):
    e = im.convert('L').filter(ImageFilter.FIND_EDGES)
    e = e.point(lambda v: 255 if v > t else 0).filter(ImageFilter.MaxFilter(thick))
    return e
def frame(img, color, w=18, inner=None):
    d = ImageDraw.Draw(img)
    d.rectangle([w//2, w//2, S-w//2, S-w//2], outline=color, width=w)
    if inner: d.rectangle([w*2, w*2, S-w*2, S-w*2], outline=inner, width=4)
    return img

def stone_relief(im, m, seed):
    g = ImageOps.grayscale(im).filter(ImageFilter.GaussianBlur(1.2))
    emb = g.filter(ImageFilter.EMBOSS)
    emb = ImageEnhance.Contrast(emb).enhance(1.6)
    fig = tint(emb, (92, 74, 54), (238, 214, 176))
    n = noise(seed, 3, 40)
    bg = tint(Image.fromarray((150 + n + noise(seed+1, 24, 40)).clip(0, 255).astype(np.uint8)), (120, 98, 72), (226, 204, 168))
    out = Image.composite(fig, bg, m)
    sh = Image.composite(Image.new('RGB', (S, S), (90, 70, 50)), out, m.filter(ImageFilter.GaussianBlur(6)).point(lambda v: v//3))
    out = Image.composite(out, sh, m)
    return frame(out, (110, 88, 64), 26, (180, 156, 120))

def fresco(im, m, seed):
    p = ImageOps.posterize(im, 3)
    p = ImageEnhance.Color(p).enhance(0.55)
    p = Image.blend(p, Image.new('RGB', (S, S), (232, 200, 160)), 0.28)
    plaster = tint(Image.fromarray((180 + noise(seed, 4, 50) + noise(seed+3, 40, 30)).clip(0, 255).astype(np.uint8)), (196, 150, 110), (244, 226, 196))
    band = Image.new('RGB', (S, S), (166, 70, 52))
    out = Image.composite(p, plaster, m)
    d = ImageDraw.Draw(out)
    d.rectangle([0, S-70, S, S], fill=(166, 70, 52)); d.rectangle([0, 0, S, 40], fill=(60, 110, 120))
    rng = random.Random(seed)
    for _ in range(9):   # 균열
        x, y = rng.randrange(S), rng.randrange(S)
        for _ in range(14):
            nx, ny = x + rng.randint(-30, 30), y + rng.randint(-30, 30)
            d.line([x, y, nx, ny], fill=(140, 110, 84), width=1); x, y = nx, ny
    flake = Image.fromarray(((noise(seed+9, 30, 1) > 0.8)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))
    out = Image.composite(plaster, out, flake.point(lambda v: v*2//3))
    return out

def stained_glass(im, m, seed):
    q = im.quantize(10, method=Image.Quantize.MEDIANCUT).convert('RGB')
    q = ImageEnhance.Color(q).enhance(1.5)
    rng = np.random.default_rng(seed)
    pts = rng.random((60, 2))*S
    yy, xx = np.mgrid[0:S, 0:S]
    d = np.full((S, S), 1e9); idx = np.zeros((S, S), int)
    for i, (px, py) in enumerate(pts):
        dd = (xx-px)**2 + (yy-py)**2
        sel = dd < d; d[sel] = dd[sel]; idx[sel] = i
    pal = np.array([(70, 110, 200), (90, 160, 220), (60, 90, 170), (120, 170, 230), (250, 210, 90)])
    bgarr = pal[rng.integers(0, 4, 60)][idx].astype(np.uint8)
    bg = Image.fromarray(bgarr)
    cell_e = Image.fromarray(((np.abs(np.diff(idx, axis=0, prepend=0)) + np.abs(np.diff(idx, axis=1, prepend=0)) > 0)*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
    out = Image.composite(q, bg, m)
    lead = ImageChops.lighter(edges(q, 30, 5), Image.composite(Image.new('L', (S, S), 0), cell_e, m))
    lead = ImageChops.lighter(lead, m.filter(ImageFilter.FIND_EDGES).point(lambda v: 255 if v > 20 else 0).filter(ImageFilter.MaxFilter(7)))
    glow = Image.fromarray((np.asarray(out).astype(np.float32)*(0.85+0.3*noise(seed, 40, 1)[..., None])).clip(0, 255).astype(np.uint8))
    out = Image.composite(Image.new('RGB', (S, S), (30, 26, 40)), glow, lead)
    return frame(out, (30, 26, 40), 30)

def papyrus_ink(im, m, seed):
    pap = tint(Image.fromarray((170 + noise(seed, 2, 40) + noise(seed+5, 50, 40)).clip(0, 255).astype(np.uint8)), (196, 160, 100), (240, 220, 170))
    arr = np.asarray(pap).copy()
    for x in range(0, S, 9): arr[:, x:x+1] = (arr[:, x:x+1]*0.93).astype(np.uint8)  # 섬유결
    pap = Image.fromarray(arr)
    flat = im.quantize(5).convert('RGB')
    flat = ImageEnhance.Color(flat).enhance(0.7)
    flat = Image.blend(flat, Image.new('RGB', (S, S), (200, 140, 70)), 0.35)
    out = Image.composite(Image.blend(flat, pap, 0.25), pap, m)
    ink = edges(im, 35, 3)
    out = Image.composite(Image.new('RGB', (S, S), (50, 34, 24)), out, ink)
    d = ImageDraw.Draw(out)
    for y in (24, S-40):
        d.rectangle([20, y, S-20, y+16], fill=(40, 120, 130)); d.rectangle([20, y+16, S-20, y+20], fill=(180, 60, 40))
    rng = random.Random(seed)
    for k in range(6):   # 상형문자 느낌 칸
        x = 30; y = 70 + k*95
        d.rectangle([x, y, x+40, y+80], outline=(50, 34, 24), width=2)
        d.ellipse([x+8, y+8, x+32, y+30], outline=(50, 34, 24), width=2)
        d.line([x+20, y+36, x+20, y+70], fill=(50, 34, 24), width=3)
    return out

def tarot_engraving(im, m, seed):
    g = np.asarray(ImageOps.grayscale(im).filter(ImageFilter.GaussianBlur(1))).astype(np.float32)/255
    yy, xx = np.mgrid[0:S, 0:S]
    h1 = (np.sin((xx+yy)*0.55) > (g*2-1)*1.1)
    h2 = (np.sin((xx-yy)*0.55) > (g*2-0.2)*1.2)
    ink = (h1 | h2) & (g < 0.92)
    lines = Image.fromarray((ink*255).astype(np.uint8))
    lines = ImageChops.lighter(lines, edges(im, 30, 3))
    paper = tint(Image.fromarray((200 + noise(seed, 3, 30)).clip(0, 255).astype(np.uint8)), (226, 210, 178), (250, 240, 218))
    color = Image.blend(ImageEnhance.Color(im).enhance(0.6), paper, 0.55)
    base = Image.composite(color, paper, m)
    lines = Image.composite(lines, Image.new('L', (S, S), 0), m)
    out = Image.composite(Image.new('RGB', (S, S), (60, 40, 30)), base, lines)
    d = ImageDraw.Draw(out)
    d.rectangle([14, 14, S-14, S-14], outline=(60, 40, 30), width=6)
    d.rectangle([30, 30, S-30, S-30], outline=(180, 140, 60), width=3)
    d.rectangle([30, S-110, S-30, S-30], fill=(244, 232, 205), outline=(60, 40, 30), width=3)
    for cx in (60, S-60):
        for cy in (60, S-140):
            d.regular_polygon((cx, cy, 14), 4, rotation=45, fill=(180, 140, 60))
    return out

def mosaic(im, m, seed):
    T = 16
    rng = np.random.default_rng(seed)
    small = im.resize((S//T, S//T), Image.BILINEAR)
    sa = np.asarray(small).astype(np.float32)
    ms = np.asarray(m.resize((S//T, S//T))) > 100
    bgc = np.array([(232, 220, 196), (214, 200, 172), (240, 230, 210)], np.float32)
    bg = bgc[rng.integers(0, 3, ms.shape)]
    sa = np.where(ms[..., None], sa, bg)
    sa = (sa * (0.9 + 0.2*rng.random(sa.shape[:2])[..., None])).clip(0, 255)
    big = Image.fromarray(sa.astype(np.uint8)).resize((S, S), Image.NEAREST)
    a = np.asarray(big).copy()
    for k in range(0, S, T):
        a[k:k+2, :] = (90, 80, 70); a[:, k:k+2] = (90, 80, 70)
    out = Image.fromarray(a)
    d = ImageDraw.Draw(out)
    d.rectangle([0, 0, S-1, S-1], outline=(150, 60, 50), width=T)
    return out

STYLES = {'stone_relief': stone_relief, 'fresco': fresco, 'stained_glass': stained_glass,
          'papyrus_ink': papyrus_ink, 'tarot_engraving': tarot_engraving, 'mosaic': mosaic}
bosses = ['goblin_lord', 'sphinx', 'orc_lord', 'hydra', 'lizard_king']
os.makedirs(OUT, exist_ok=True)
tiles = {}
for bi, b in enumerate(bosses):
    im, m = load(os.path.join(SRC, b + '.png'))
    for st, fn in STYLES.items():
        o = fn(im, m, 7 + bi)
        os.makedirs(os.path.join(OUT, st), exist_ok=True)
        o.save(os.path.join(OUT, st, b + '.jpg'), quality=86)
        tiles[(st, b)] = o
# 비교 시트: 행=양식, 열=보스
cw = 240
sheet = Image.new('RGB', (cw*5 + 200, cw*6), (255, 253, 248))
d = ImageDraw.Draw(sheet)
for r, st in enumerate(STYLES):
    d.text((12, r*cw + cw//2 - 8), st.replace('_', ' '), fill=(58, 45, 79))
    for c, b in enumerate(bosses):
        sheet.paste(tiles[(st, b)].resize((cw-8, cw-8)), (200 + c*cw + 4, r*cw + 4))
sheet.save(os.path.join(OUT, 'contact_sheet.jpg'), quality=88)
print('ok')
