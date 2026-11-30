#!/usr/bin/env python3
"""Tutorial image + HTML generator (Awad Alsudani style).
Usage: python3 make_tutorial.py steps.json [--out OUT_DIR] [--urls urls.json]
steps.json is described in README.md. Coordinates are in the OUTPUT image
(after crop and scale), so you can read them straight off the result."""
import json, math, os, sys, argparse
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, 'assets'); ST = os.path.join(A, 'stamps')
BLUE = (20, 40, 200)

def pos(v, size):          # 123 | "R-30" | "B-150" -> int
    if isinstance(v, (int, float)): return int(v)
    return int(size + int(v[1:]))   # "R-30" -> size-30

def load(src, crop=None, scale=1.7, base=''):
    im = Image.open(os.path.join(base, src)).convert('RGBA')
    if crop: im = im.crop(tuple(crop))
    return im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)

def put_seal(im, size, p, alpha=1.0):
    s = Image.open(os.path.join(A, 'seal.png')).convert('LA').convert('RGBA').resize((size, size), Image.LANCZOS)
    if alpha < 1: s.putalpha(s.split()[3].point(lambda v: int(v * alpha)))
    if isinstance(p, dict):   # {"center": [dx, dy]} offset from the image centre
        p = ((im.width - size) // 2 + p['center'][0], (im.height - size) // 2 + p['center'][1])
    im.alpha_composite(s, (int(p[0]), int(p[1])))

def label(im, x, y, lines, size):
    d = ImageDraw.Draw(im); f = ImageFont.truetype(os.path.join(A, 'Cairo.ttf'), size); f.set_variation_by_name('Black')
    x = pos(x, im.width); y = pos(y, im.height)
    for i, t in enumerate(lines):
        ar, lat = (t if isinstance(t, list) else (t, ''))
        txt = (ar + ' ' + lat).strip()
        w = d.textlength(txt, font=f, direction='rtl', language='ar')
        d.text((x - w, y + i * int(size * 1.5)), txt, font=f, fill=BLUE, direction='rtl', language='ar')

def box(im, b, width=4):
    ImageDraw.Draw(im).rounded_rectangle(tuple(b), radius=8, outline=(220, 20, 20, 255), width=width)

TIPS = {  # which opaque pixel is the fingertip
    'hand_256': lambda h: lambda q: q[0] + (h.height - q[1]),   # tip bottom-left
    'hand_point': lambda h: lambda q: q[1],                      # tip top
    'hand_point2': lambda h: lambda q: q[1],
    'hand_point3': lambda h: lambda q: -(q[0] - q[1]),           # tip top-right
    'hand_point4': lambda h: lambda q: q[0] + q[1],              # tip top-left
}
def hand(im, tip, width=120, kind='hand_256'):
    h = Image.open(os.path.join(ST, kind + '.png')).convert('RGBA'); h = h.crop(h.getbbox())
    op = [(x, y) for y in range(h.height) for x in range(h.width) if h.getpixel((x, y))[3] > 200]
    tx, ty = min(op, key=TIPS[kind](h)); k = width / h.width
    h = h.resize((width, int(h.height * k)), Image.LANCZOS)
    im.alpha_composite(h, (int(tip[0] - tx * k), int(tip[1] - ty * k)))

DIRS = {(0, 1): 'down', (0, -1): 'up', (1, 0): 'right', (-1, 0): 'left', (-1, -1): 'up_left',
        (1, -1): 'up_right', (1, 1): 'down_right', (-1, 1): 'down_left'}
def arrow(im, tail, head, width=90, color='green'):
    dx, dy = head[0] - tail[0], head[1] - tail[1]
    sx = 0 if abs(dx) < abs(dy) * .4 else (1 if dx > 0 else -1)
    sy = 0 if abs(dy) < abs(dx) * .4 else (1 if dy > 0 else -1)
    a = Image.open(os.path.join(ST, 'arrow2_%s_%s.png' % (DIRS[(sx, sy)], color))).convert('RGBA')
    a = a.crop(a.getbbox()); k = width / max(a.size)
    a = a.resize((int(a.width * k), int(a.height * k)), Image.LANCZOS)
    cx = head[0] - sx * a.width / 2; cy = head[1] - sy * a.height / 2
    im.alpha_composite(a, (int(cx - a.width / 2), int(cy - a.height / 2)))

def badge(im, c, n, r=30):   # his hand-drawn circled number n (1..11)
    b = Image.open(os.path.join(ST, 'Hand-Drawn-English_%d.png' % (75 + n))).convert('RGBA')
    px = b.load()
    for y in range(b.height):
        for x in range(b.width):
            r_, g, bl, a = px[x, y]
            if a > 0 and min(r_, g, bl) > 245: px[x, y] = (255, 255, 255, 0)
    b = b.resize((2 * r, 2 * r), Image.LANCZOS)
    disc = Image.new('RGBA', b.size, (0, 0, 0, 0))
    ImageDraw.Draw(disc).ellipse((3, 3, 2 * r - 3, 2 * r - 3), fill=(255, 255, 255, 235)); disc.alpha_composite(b)
    im.alpha_composite(disc, (int(c[0] - r), int(c[1] - r)))

def render(step, n, base):
    im = load(step['src'], step.get('crop'), step.get('scale', 1.7), base)
    if 'seal' in step: put_seal(im, step['seal']['size'], step['seal']['pos'], step['seal'].get('alpha', 1.0))
    if 'label' in step:
        L = step['label']; label(im, L['x'], L['y'], L['lines'], L.get('size', 34))
    for b in step.get('boxes', []): box(im, b[:4], b[4] if len(b) > 4 else 4)
    if 'hand' in step:
        H = step['hand']; hand(im, H['tip'], H.get('width', 120), H.get('kind', 'hand_256'))
    if 'arrow' in step:
        R = step['arrow']; arrow(im, R['tail'], R['head'], R.get('width', 90), R.get('color', 'green'))
    if 'badge' in step:
        B = step['badge']; badge(im, B[:2], step.get('number', n), B[2] if len(B) > 2 else 30)
    ImageDraw.Draw(im).rectangle((0, 0, im.width - 1, im.height - 1), outline=(80, 80, 200), width=2)
    return im.convert('RGB')

def html(cfg, urls):
    o = ['<h2>%s</h2>' % cfg.get('title', 'الشرح المصور خطوة بخطوة')]
    if cfg.get('intro'): o.append('<p>%s</p>' % cfg['intro'])
    for i, s in enumerate(cfg['steps'], 1):
        name = 's%02d.png' % i
        h = s.get('heading', 'الخطوة %d: %s' % (i, s.get('title', '')))
        if h: o.append('<h3>%s</h3>' % h)
        if s.get('text'): o.append('<p>%s</p>' % s['text'])
        o.append('<div class="separator" style="clear: both; text-align: center; margin-bottom: 18px;"><img src="%s" alt="%s" style="max-width: 100%%; height: auto;" /></div>'
                 % (urls.get(name, 'IMAGE_URL_' + name), s.get('alt', s.get('title', name))))
    return '\n'.join(o) + '\n'

if __name__ == '__main__':
    ap = argparse.ArgumentParser(); ap.add_argument('steps'); ap.add_argument('--out', default='out'); ap.add_argument('--urls')
    a = ap.parse_args(); cfg = json.load(open(a.steps, encoding='utf-8')); base = os.path.join(os.path.dirname(os.path.abspath(a.steps)), cfg.get('shots_dir', 'shots'))
    os.makedirs(a.out, exist_ok=True); urls = json.load(open(a.urls)) if a.urls else {}
    for i, s in enumerate(cfg['steps'], 1):
        render(s, i, base).save(os.path.join(a.out, 's%02d.png' % i)); print('s%02d.png' % i)
    open(os.path.join(a.out, 'section.html'), 'w', encoding='utf-8').write(html(cfg, urls)); print('section.html')
