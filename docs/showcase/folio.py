#!/usr/bin/env python3
"""Compose the GitHub folio from captured screens and exported book pages."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

MEDIA = Path(__file__).resolve().parent / "media"
LANCZOS = Image.Resampling.LANCZOS


def read(locale, name):
    with Image.open(MEDIA / locale / f"{name}.webp") as image:
        return image.convert("RGB")


def backdrop(size, edge, center, focus):
    """Add fine paper grain to the two-tone field behind the originals."""
    width, height = size
    columns, rows = np.meshgrid(np.linspace(0, 1, width), np.linspace(0, 1, height))
    fx, fy = focus
    light = np.exp(-(((columns - fx) / .74) ** 2 + ((rows - fy) / .8) ** 2))
    grain = np.random.default_rng(25).normal(0, .6, size=(height, width, 1))
    edge = np.array(edge)
    pixels = edge + light[..., None] * (np.array(center) - edge) + grain
    return Image.fromarray(np.rint(pixels).clip(0, 255).astype("uint8")).convert("RGBA")


def mount(canvas, subject, x, y, opacity=90):
    shadow = Image.new("L", canvas.size)
    shadow.paste(subject.getchannel("A"), (x + 2, y + 12))
    shadow = shadow.filter(ImageFilter.GaussianBlur(19))
    ink = Image.new("RGBA", canvas.size, "#100d13")
    ink.putalpha(shadow.point(lambda alpha: alpha * opacity // 255))
    canvas.alpha_composite(ink)
    canvas.alpha_composite(subject, (x, y))


def screen(canvas, screenshot, x, y, height):
    """Resize and mount the full capture in a thin frame."""
    width = round(height * screenshot.width / screenshot.height)
    screenshot = screenshot.resize((width, height), LANCZOS).convert("RGBA")
    margin = 5
    frame = Image.new("RGBA", (width + margin * 2, height + margin * 2))
    draw = ImageDraw.Draw(frame)
    draw.rounded_rectangle((0, 0, frame.width - 1, frame.height - 1),
                           radius=19, fill="#151218", outline="#746871")
    mask = Image.new("L", screenshot.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, width - 1, height - 1),
                                          radius=14, fill=255)
    frame.paste(screenshot, (margin, margin), mask)
    mount(canvas, frame, x, y, opacity=124)


def print_page(canvas, exported_page, x, y, width, *, tilt=0):
    height = round(width * exported_page.height / exported_page.width)
    page = exported_page.resize((width, height), LANCZOS)
    edge = ImageOps.expand(page, border=1, fill="#b5a59c").convert("RGBA")
    if tilt:
        edge = edge.rotate(tilt, resample=Image.Resampling.BICUBIC, expand=True)
    mount(canvas, edge, x, y)


def opening(locale, book_photo, compact):
    size = (900, 680) if compact else (1560, 752)
    canvas = backdrop(size, (28, 21, 35), (105, 78, 94), (.74, .49))

    # A restrained projection motif gives the bench depth behind the capture.
    arcs = Image.new("RGBA", size)
    draw = ImageDraw.Draw(arcs)
    cx, cy, radius = (185, 340, 323) if compact else (324, 375, 392)
    line = (232, 211, 190, 29)
    for fraction in (.35, .71, 1):
        ry = round(radius * fraction)
        draw.ellipse((cx - radius, cy - ry, cx + radius, cy + ry), outline=line)
    for fraction in (.4, .77):
        rx = round(radius * fraction)
        draw.ellipse((cx - rx, cy - radius, cx + rx, cy + radius), outline=line)
    canvas.alpha_composite(arcs)

    photo_page = read(locale, book_photo)
    globe_capture = read(locale, "globe")
    if compact:
        print_page(canvas, photo_page, 292, 156, 563, tilt=-2)
        screen(canvas, globe_capture, 38, 41, 587)
    else:
        print_page(canvas, photo_page, 485, 57, 920, tilt=-2)
        screen(canvas, globe_capture, 187, 41, 659)
    return canvas


def editorial_plate(locale):
    size = (1560, 870)
    canvas = ImageOps.fit(read("shared", "paper-grain").convert("RGBA"), size, LANCZOS)
    print_page(canvas, read(locale, "editor-export"), 56, 84, 968)
    screen(canvas, read(locale, "editor"), 1119, 66, 723)
    return canvas


def atlas_walkthrough(compact):
    size = (900, 790) if compact else (1560, 875)
    canvas = backdrop(size, (24, 21, 33), (62, 55, 77), (.43, .36))
    # These indices show the globe, Rome with place markers loaded, and the Pantheon.
    placements = [(83, 51, 0), (493, 51, 29)] if compact else [
        (156, 75, 0), (608, 75, 29), (1060, 75, 60)
    ]
    with Image.open(MEDIA / "shared/atlas-motion.webp") as clip:
        for x, y, index in placements:
            clip.seek(index)
            screen(canvas, clip.convert("RGB"), x, y, 676 if compact else 716)
    draw = ImageDraw.Draw(canvas)
    for x in ((451,) if compact else (541, 993)):
        y = size[1] // 2
        draw.line((x - 16, y, x + 16, y), fill="#c4acb9", width=2)
        draw.line((x + 8, y - 8, x + 16, y, x + 8, y + 8), fill="#c4acb9", width=2)
    return canvas


def goreme_memory(compact):
    size = (900, 1260) if compact else (1560, 780)
    canvas = backdrop(size, (127, 126, 104), (197, 193, 160), (.58, .46))
    positions = (108, 496) if compact else (52, 411)
    for name, x in zip(("goreme-map", "goreme-memory"), positions, strict=True):
        screen(canvas, read("shared", name), x, 43, 620 if compact else 688)
    page = read("tr", "editor-export")
    if compact:
        print_page(canvas, page, 77, 704, 746)
    else:
        print_page(canvas, page, 790, 134, 722)
    return canvas


def write(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.convert("RGB").save(path, format="WEBP", quality=89, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=MEDIA)
    parser.add_argument("--locale", action="append", nargs=2, metavar=("CODE", "BOOK_PHOTO"),
                        help="locale and filename stem of its exported hero page (repeatable)")
    args = parser.parse_args()
    editions = args.locale or [("en", "chapter-photos"), ("tr", "book-photos")]
    for locale, book_photo in editions:
        target = args.output / locale
        write(opening(locale, book_photo, compact=False), target / "folio.webp")
        write(opening(locale, book_photo, compact=True), target / "folio-compact.webp")
        write(editorial_plate(locale), target / "editor-to-pdf.webp")
    write(atlas_walkthrough(compact=False), args.output / "shared/atlas-walkthrough.webp")
    write(atlas_walkthrough(compact=True), args.output / "shared/atlas-walkthrough-compact.webp")
    write(goreme_memory(compact=False), args.output / "shared/goreme-journey.webp")
    write(goreme_memory(compact=True), args.output / "shared/goreme-journey-compact.webp")


if __name__ == "__main__":
    main()
