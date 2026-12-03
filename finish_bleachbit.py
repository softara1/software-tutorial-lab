#!/usr/bin/env python3
"""BleachBit tutorial finisher: raw runner shots -> approved Awad-style images.
Layout reverse-engineered from the published Calibre/Ditto finals (gradient canvas,
framed shot + shadow, badge on top-left corner, Cairo caption band, seal over text areas)."""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
KIT = '/tmp/lab/kit/tutorial_kit'
sys.path.insert(0, KIT)
import make_tutorial as km
CF = os.path.join(KIT, 'assets', 'Cairo.ttf')
BLUE = (20, 40, 200)
CT = (194, 215, 237); CB = (105, 150, 214)
BORDER = (90, 90, 160)
ML, MT, BAND = 70, 58, 132          # canvas margins: left/right, top, caption band
CROP = (109, 30, 913, 697)  # full window incl. bottom border; watermark patched out in load_shot          # raw crop: window frame only; watermark line1 starts y703 x883+, line-block x914+, taskbar y720+ — all excluded
OUT = '/tmp/ann_out'
os.makedirs(OUT, exist_ok=True)

def canvas(w, h):
    im = Image.new('RGBA', (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / max(h - 1, 1)
        d.line([(0, y), (w, y)], fill=tuple(int(CT[i] + (CB[i] - CT[i]) * t) for i in range(3)) + (255,))
    return im

def caption(im, y, lines, size=36):
    d = ImageDraw.Draw(im, 'RGBA')
    f = ImageFont.truetype(CF, size); f.set_variation_by_name('Black')
    lh = int(size * 1.5)
    for i, t in enumerate(lines):
        w = d.textlength(t, font=f, direction='rtl', language='ar')
        d.text(((im.width - w) / 2, y + i * lh), t, font=f, fill=BLUE, direction='rtl', language='ar')

def T(x, y):  # raw -> canvas coords
    return (int(x - CROP[0]) + ML, int(y - CROP[1]) + MT)

# (raw, number, boxes_raw, hand_tip_raw, seal_center_raw, seal_size, caption_lines)
STEPS = [
 ('bbK-a0-main.png', 1, [(116, 80, 365, 106)], (150, 93), (240, 420), 240,
  ['من القائمة اليسرى افتح قسم', 'Deep scan لعرض خياراته']),
 ('bbK-a1-checked.png', 2, [(122, 218, 362, 244)], (343, 230), (620, 360), 280,
  ['ضع علامة أمام العناصر التي تريد', 'حذفها، مثل Thumbs.db هنا']),
 ('bbK-a2-preview.png', 3, [(126, 38, 186, 72), (388, 592, 536, 630)], (155, 54), (640, 350), 280,
  ['زر Preview يعرض الملفات التي ستُحذف', 'وأحجامها دون حذف أي شيء فعلياً']),
 ('bbK-a3-menu.png', 4, [(742, 36, 782, 72), (669, 96, 856, 396)], (760, 54), (520, 300), 260,
  ['من زر القائمة: تمزيق الملفات والمجلدات', 'ومسح المساحة الفارغة والتفضيلات']),
 ('bbK-a4-prefs.png', 5, [(270, 376, 462, 404), (270, 526, 468, 554)], (285, 388), (560, 280), 260,
  ['في التفضيلات: فعّل الوضع الداكن', 'Dark mode ووضع الخبير Expert mode']),
]

def load_shot(raw):
    im = Image.open(os.path.join('/tmp', raw)).convert('RGBA')
    # paint out the Test Mode watermark (raw zone x815-913,y668-697) with the clean
    # desktop strip 200px to its left, blended over a 12px seam
    for y in range(668, 697):
        for x in range(815, 913):
            src = im.getpixel((x - 200, y))
            if x < 827:
                a = (x - 815) / 12.0
                dst = im.getpixel((x, y))
                src = tuple(int(dst[i] * (1 - a) + src[i] * a) for i in range(3)) + (255,)
            im.putpixel((x, y), src)
    return im.crop(CROP)

for raw, num, boxes, tip, sealpos, ssize, lines in STEPS:
    shot = load_shot(raw)
    W, H = shot.width + 2 * ML, shot.height + MT + BAND
    im = canvas(W, H)
    # soft shadow then the shot, then frame border
    sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rectangle((ML + 6, MT + 8, ML + shot.width + 6, MT + shot.height + 8), fill=(20, 30, 60, 90))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
    im.alpha_composite(shot, (ML, MT))
    ImageDraw.Draw(im).rectangle((ML - 2, MT - 2, ML + shot.width + 1, MT + shot.height + 1), outline=BORDER, width=2)
    # seal first (under marks), then boxes, hand, badge, caption
    km.put_seal(im, ssize, T(*sealpos), 1.0)
    for b in boxes:
        km.box(im, [*T(b[0], b[1]), *T(b[2], b[3])], 4)
    if tip:
        km.hand(im, T(*tip), 120, 'hand_256')
    km.badge(im, (ML - 12, MT - 12), num, 35)
    caption(im, MT + shot.height + 18, lines)
    out = os.path.join(OUT, 's%02d.png' % num)
    im.convert('RGB').save(out)
    print(out, im.size)
print('done')
