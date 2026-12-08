# 사용: python3 tactics/tools/mural/gen_gemini.py all   (GEMINI 키는 환경/프록시에서 주입)
import base64, io, json, os, sys, time, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
ASSETS = os.path.join(ROOT, 'public', 'assets')  # classic 브랜치의 기존 일러스트
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'docs', 'art', 'mural_ai')
RAW = os.path.join(OUT, '_raw')
LOG = os.path.join(OUT, '_log.jsonl')
API = 'https://generativelanguage.googleapis.com/v1beta/models/{}:generateContent'
MODELS = ['gemini-3-pro-image', 'gemini-3.1-flash-image']

BOSSES = {
    'goblin_lord': ('boss_goblin/10_goblin lord.png',
        'a green-skinned goblin king with big pointy ears, a spiky golden crown, shiny golden armor and a red cape, '
        'sitting proudly on a stone throne and holding up a sword; give him a cheeky, friendly grin; '
        'replace any skull ornaments with a round gem buckle', 'spade'),
    'sphinx': ('boss_desert/10_sphinx.png',
        'a sphinx with a pharaoh face and striped royal nemes headdress, crouching lion body with big paws and a curled tail, '
        'gentle glowing blue eyes and soft blue magical lines on its body; calm, wise and kind expression', 'diamond'),
    'orc_lord': ('boss_orc/10_high orc lord.png',
        'a big, burly red-skinned orc lord with a horned helmet, spiky shoulder armor and a loincloth, '
        'holding two axes - one wreathed in friendly orange flame, the other in sparkling blue ice; '
        'a confident, good-natured grin; replace all skull decorations with round bronze medallions', 'diamond'),
    'hydra': ('boss_cave/10_HYDRA.png',
        'a five-headed hydra with dark grey-green scales, spiky crests on each head, glowing green eyes, '
        'sturdy clawed legs and a long tail; the heads look curious and playful, little puffs of green mist instead of venom', 'diamond'),
    'lizard_king': ('boss_swamp/10_LIZARD KING.png',
        'a crocodile-like lizard king warrior with knobbly green scales, ornate bronze armor, a round blue gem medallion, '
        'a tribal belt with dangling charms, a huge crescent-bladed battle axe and a long spiky tail; '
        'warm amber eyes and a proud but friendly look', 'spade'),
}

STYLES = {
    'stone_relief': 'a carved bas-relief on weathered sandstone/limestone, like an ancient temple wall panel: raised carved forms with chisel marks, '
        'soft shadows, mostly monochrome warm stone with only faint traces of old ochre, red and green pigment remaining',
    'fresco': 'a faded painted wall fresco on cracked old plaster, like an ancient villa or chapel mural: soft pastel pigments '
        '(dusty terracotta, sage, faded blue), visible plaster cracks and flaking patches, gentle brushwork, soft painted border band',
    'stained_glass': 'a cathedral stained-glass window panel: bold dark lead lines outlining every shape, luminous jewel-toned glass pieces '
        'glowing with backlight, simple decorative glass border, flat stylized forms like medieval glass art',
    'papyrus_ink': 'an ink-and-wash drawing on aged papyrus / old scroll paper: confident hand-drawn brush and pen line art, '
        'light transparent watercolor washes, visible papyrus fibers, slightly torn edges, like a page from an ancient bestiary codex',
    'tarot_engraving': 'a vintage engraved card illustration like an antique tarot or playing card: fine copperplate hatching and cross-hatching line work, '
        'muted hand-tinted colors on cream card stock, ornate symmetrical decorative frame around the card; '
        'the creature carries a {suit} playing-card suit emblem (a simple {suit} symbol shape, no letters or numbers) in the frame corners',
    'mosaic': 'an ancient Roman/Byzantine floor or wall tile mosaic: built entirely from small square stone and glass tesserae with visible grout lines, '
        'warm palette of terracotta, ochre, cream, olive and a little gold, simple decorative tile border',
}

PROMPT = ('Redraw the creature in this reference image as {style}. The creature is {desc}. '
    'Make it gentle, whimsical and friendly, with a storybook tone - slightly cute, rounder and softer features, kind eyes. '
    'Absolutely no blood, wounds, gore, skulls or bones, nothing scary. No text, no letters, no writing, no numbers anywhere. '
    'Keep the creature clearly recognizable: same silhouette, pose, key features and roughly the same colors. '
    'Square composition, the creature centered as the main subject of an ancient mural panel.')
STRONG = (' IMPORTANT: a previous attempt had problems ({issue}). This must be a completely wholesome, child-friendly illustration; '
    'zero red liquid, zero injuries, zero skulls; absolutely no lettering or glyph-like characters; the creature must clearly be {short}.')


def ref_b64(path):
    im = Image.open(os.path.join(ASSETS, path)).convert('RGBA')
    bg = Image.new('RGBA', im.size, (0, 0, 0, 255))
    bg.alpha_composite(im)
    im = bg.convert('RGB')
    im.thumbnail((1024, 1024))
    buf = io.BytesIO(); im.save(buf, 'PNG')
    return base64.b64encode(buf.getvalue()).decode()


def call(model, prompt, b64):
    body = {
        'contents': [{'parts': [{'inline_data': {'mime_type': 'image/png', 'data': b64}}, {'text': prompt}]}],
        'generationConfig': {'responseModalities': ['TEXT', 'IMAGE'], 'imageConfig': {'aspectRatio': '1:1'}},
    }
    req = urllib.request.Request(API.format(model), data=json.dumps(body).encode(),
        headers={'Content-Type': 'application/json', 'x-goog-api-key': 'dummy'})
    with urllib.request.urlopen(req, timeout=300) as r:
        d = json.load(r)
    for c in d.get('candidates', []):
        for p in c.get('content', {}).get('parts', []):
            idata = p.get('inline_data') or p.get('inlineData')
            if idata and idata.get('data'):
                return base64.b64decode(idata['data'])
    raise RuntimeError('no image: ' + json.dumps(d)[:400])


def job(style, boss, issue=None):
    path, desc, suit = BOSSES[boss]
    prompt = PROMPT.format(style=STYLES[style].format(suit=suit), desc=desc)
    if issue:
        prompt += STRONG.format(issue=issue, short=boss.replace('_', ' '))
    b64 = ref_b64(path)
    errs = []
    for model in MODELS:
        for attempt in range(2):
            try:
                data = call(model, prompt, b64)
                os.makedirs(f'{RAW}/{style}', exist_ok=True)
                open(f'{RAW}/{style}/{boss}.bin', 'wb').write(data)
                im = Image.open(io.BytesIO(data)).convert('RGB')
                im.thumbnail((768, 768), Image.LANCZOS)
                os.makedirs(f'{OUT}/{style}', exist_ok=True)
                im.save(f'{OUT}/{style}/{boss}.jpg', 'JPEG', quality=82, optimize=True)
                rec = {'style': style, 'boss': boss, 'model': model, 'ok': True, 'regen': bool(issue), 'errs': errs}
                open(LOG, 'a').write(json.dumps(rec) + '\n')
                return rec
            except urllib.error.HTTPError as e:
                errs.append(f'{model} HTTP {e.code}: {e.read()[:200]!r}')
            except Exception as e:
                errs.append(f'{model} {type(e).__name__}: {str(e)[:200]}')
            time.sleep(3)
    rec = {'style': style, 'boss': boss, 'ok': False, 'errs': errs}
    open(LOG, 'a').write(json.dumps(rec) + '\n')
    return rec


if __name__ == '__main__':
    # usage: gen.py all | gen.py style boss ["issue"]
    if sys.argv[1] == 'all':
        styles = sys.argv[2].split(',') if len(sys.argv) > 2 else list(STYLES)
        jobs = [(s, b) for s in styles for b in BOSSES if not os.path.exists(f'{OUT}/{s}/{b}.jpg')]
        with ThreadPoolExecutor(5) as ex:
            for r in ex.map(lambda a: job(*a), jobs):
                print(r, flush=True)
    else:
        print(job(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None))
