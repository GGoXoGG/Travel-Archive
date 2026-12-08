#!/usr/bin/env python3
"""Render the repository showcase from its approved screenshots and PDF pages."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

HERE = Path(__file__).resolve().parent
MEDIA = HERE / 'media'
ROOT = HERE.parents[1]
RESAMPLE = Image.Resampling.LANCZOS


def load(locale, name):
    with Image.open(MEDIA / locale / f'{name}.webp') as image:
        return image.convert('RGB')


def backdrop(size, stops, *, lines=True):
    width, height = size
    x = np.arange(width, dtype=np.float32)[None, :] / width
    y = np.arange(height, dtype=np.float32)[:, None] / height
    glow = 0.75 * np.exp(-(((x - 0.73) / 0.63) ** 2 + ((y - 0.39) / 0.70) ** 2))
    glow += 0.19 * np.exp(-(((x - 0.13) / 0.28) ** 2 + ((y - 0.85) / 0.36) ** 2))
    glow = np.clip(glow, 0, 1)
    base, tint = (np.array(rgb, dtype=np.float32) for rgb in stops)
    pixels = base + (tint - base) * glow[:, :, None]
    grain = np.random.default_rng(41).normal(0, 0.8, (height, width, 1))
    image = Image.fromarray(np.clip(pixels + grain, 0, 255).astype(np.uint8)).convert('RGBA')
    if lines:
        linework = Image.new('RGBA', size)
        pen = ImageDraw.Draw(linework)
        # Sparse projected parallels and meridians behind the product imagery.
        cx, cy, r = width * 0.24, height * 0.53, height * 0.51
        color = (211, 224, 180, 37) if stops[0][0] < 120 else (75, 71, 59, 27)
        pen.ellipse((cx-r, cy-r, cx+r, cy+r), outline=color, width=2)
        for ratio in (0.25, 0.48, 0.73):
            pen.ellipse((cx-r*ratio, cy-r, cx+r*ratio, cy+r), outline=color, width=1)
            pen.ellipse((cx-r, cy-r*ratio, cx+r, cy+r*ratio), outline=color, width=1)
        for dx, dy in ((-.86,-.56),(.76,-.83),(.98,.62),(-.74,.79)):
            ox, oy = cx+dx*r, cy+dy*r
            pen.line((ox-5,oy,ox+5,oy), fill=color, width=1)
            pen.line((ox,oy-5,ox,oy+5), fill=color, width=1)
        image.alpha_composite(linework)
    return image


def project(surface, canvas_size, corners):
    width, height = surface.size
    source = [(0, 0), (width, 0), (width, height), (0, height)]
    equations, values = [], []
    for (x, y), (u, v) in zip(corners, source, strict=True):
        equations += [[x,y,1,0,0,0,-u*x,-u*y], [0,0,0,x,y,1,-v*x,-v*y]]
        values += [u, v]
    inverse = np.linalg.solve(equations, values)
    return surface.transform(canvas_size, Image.Transform.PERSPECTIVE, inverse, Image.Resampling.BICUBIC)


def soft_shadow(canvas, corners, offset=(0, 19), radius=29, opacity=130):
    mask = Image.new('L', canvas.size)
    ImageDraw.Draw(mask).polygon([(x + offset[0], y + offset[1]) for x,y in corners], 255)
    blend = Image.new('RGBA', canvas.size, (10, 8, 12, 0))
    blend.putalpha(mask.filter(ImageFilter.GaussianBlur(radius)).point(lambda x: x * opacity // 255))
    canvas.alpha_composite(blend)


def phone(canvas, screen, x, y, height, tilt=0):
    # Match the screenshot aspect ratio inside a restrained bezel.
    width = round((height-24) * screen.width / screen.height) + 24
    frame = Image.new('RGBA', (width, height))
    pen = ImageDraw.Draw(frame)
    pen.rounded_rectangle((0, 0, width-1, height-1), radius=43, fill='#58545d', outline='#8b8790', width=2)
    pen.rounded_rectangle((4, 4, width-5, height-5), radius=40, fill='#15131a')
    ratio = ImageOps.fit(screen, (width-24, height-24), method=RESAMPLE).convert('RGBA')
    mask = Image.new('L', ratio.size)
    ImageDraw.Draw(mask).rounded_rectangle((0,0,ratio.width-1,ratio.height-1), radius=31, fill=255)
    frame.paste(ratio, (12,12), mask)
    frame = frame.rotate(tilt, Image.Resampling.BICUBIC, expand=True)
    padding = 56
    drop = ImageOps.expand(frame.getchannel('A'), padding, fill=0)
    drop = drop.filter(ImageFilter.GaussianBlur(16))
    shadow = Image.new('RGBA', drop.size, (11, 8, 13, 0))
    shadow.putalpha(drop.point(lambda alpha: alpha * 145 // 255))
    canvas.alpha_composite(shadow, (x + 14 - padding, y + 21 - padding))
    canvas.alpha_composite(frame, (x, y))


def print_page(canvas, page, corners, *, depth=8):
    """Show an unchanged screenshot or PDF page on a paper plane."""
    soft_shadow(canvas, corners, offset=(5, 15), radius=25, opacity=125)
    if depth:
        pen = ImageDraw.Draw(canvas)
        for offset, color in ((depth, '#7f6a5d'), (depth // 2, '#ccbb9e')):
            pen.polygon([(x, y + offset) for x, y in corners], fill=color)
    surface = project(page.convert('RGBA'), canvas.size, corners)
    canvas.alpha_composite(surface)


def hero(locale, *, mobile=False, alternate=False):
    """Pair one real atlas screen with a print from the matching edition."""
    page, globe = (load(locale, name) for name in ('book-photos', 'globe'))
    colors = ((29, 23, 38), (70, 52, 68))
    if mobile:
        canvas = backdrop((880, 720), colors)
        print_page(canvas, page, ((52, 247), (600, 185), (648, 551), (101, 621)))
        phone(canvas, globe, 493, 53, 576, -8)
        return canvas
    if alternate:
        canvas = backdrop((1600, 700), ((206, 194, 174), (246, 238, 222)))
        phone(canvas, globe, 169, 56, 580, 8)
        print_page(canvas, page, ((573, 134), (1417, 168), (1444, 585), (554, 571)))
        return canvas
    canvas = backdrop((1600, 700), colors)
    print_page(canvas, page, ((185, 138), (979, 81), (1037, 556), (212, 621)))
    phone(canvas, globe, 977, 44, 605, -8)
    return canvas


def book_detail(locale):
    cover_name = 'cover' if locale == 'en' else 'book-editorial'
    cover = load(locale, cover_name)
    route, chapter, editor = (
        load(locale, name) for name in ('route', 'chapter-photos', 'editor')
    )
    canvas = backdrop((1600, 930), ((197, 180, 163), (245, 233, 216)), lines=False)
    print_page(canvas, chapter, ((608, 142), (1310, 109), (1338, 612), (627, 650)))
    print_page(canvas, cover, ((124, 129), (543, 92), (579, 411), (153, 451)), depth=14)
    print_page(canvas, route, ((101, 492), (550, 470), (593, 781), (144, 824)))
    phone(canvas, editor, 1190, 255, 584, -9)
    return canvas


def atlas_detail(locale):
    canvas = backdrop((1400, 780), ((54, 65, 60), (119, 128, 100)))
    phone(canvas, load(locale, 'city'), 319, 54, 631, 7)
    phone(canvas, load(locale, 'import'), 708, 67, 624, -7)
    return canvas


def app_icon():
    with Image.open(ROOT / 'assets/brand/memory_map_final_logo.png') as source:
        icon = source.convert('RGBA').resize((144, 144), RESAMPLE)
    mask = Image.new('L', icon.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 143, 143), radius=34, fill=255)
    icon.putalpha(mask)
    return icon


def social():
    canvas = backdrop((1280, 640), ((29, 23, 38), (70, 52, 68)))
    print_page(
        canvas, load('tr', 'book-photos'),
        ((661, 186), (1133, 137), (1181, 469), (698, 524)),
    )
    phone(canvas, load('en', 'globe'), 952, 79, 462, -9)
    icon = app_icon()
    icon.thumbnail((74, 74), RESAMPLE)
    canvas.alpha_composite(icon, (72, 66))
    pen = ImageDraw.Draw(canvas)
    title = ImageFont.truetype(str(ROOT / 'assets/fonts/noto-serif-display-regular.ttf'), 102)
    subtitle = ImageFont.truetype(str(ROOT / 'assets/fonts/inter-medium.ttf'), 30)
    pen.text((62, 151), 'Travel', font=title, fill='#f6f3ec')
    pen.text((62, 254), 'Archive', font=title, fill='#f6f3ec')
    pen.line((70, 425, 541, 425), fill='#9d8e9e', width=1)
    pen.text((70, 457), 'Your places, photos,', font=subtitle, fill='#d5dfb3')
    pen.text((70, 497), 'and PDF Travel Books.', font=subtitle, fill='#d5dfb3')
    return canvas


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--locales', nargs='+', default=['en', 'tr'])
    parser.add_argument('--study', type=Path, help='write two hero studies for visual review')
    args = parser.parse_args()
    if args.study:
        args.study.mkdir(parents=True, exist_ok=True)
        for name, alternative in (('plum', False), ('paper', True)):
            study = hero('en', alternate=alternative).convert('RGB')
            study.resize((1100, 481), RESAMPLE).save(args.study / f'{name}.jpg', quality=90)
        return
    for locale in args.locales:
        visuals = {
            'hero-showcase': hero(locale),
            'hero-compact': hero(locale, mobile=True),
            'travel-book-showcase': book_detail(locale),
            'atlas-showcase': atlas_detail(locale),
        }
        for name, image in visuals.items():
            image.convert('RGB').save(MEDIA / locale / f'{name}.webp', quality=90, method=6)
    app_icon().save(MEDIA / 'shared/app-icon.png', optimize=True)
    social().convert('RGB').save(
        MEDIA / 'shared/social-preview.jpg', quality=94, optimize=True, subsampling=0,
    )


if __name__ == '__main__':
    main()
