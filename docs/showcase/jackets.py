"""Make the README book jackets from photographs on the sample PDF pages.

Requires Pillow, Fontconfig and the URW Base 35 fonts.
Run python3 docs/showcase/jackets.py from the repository root.
"""

from pathlib import Path
from subprocess import check_output

from PIL import Image, ImageDraw, ImageFont, ImageOps

MEDIA = Path(__file__).resolve().parent / "media"
PAPER = "#f6eee0"
INK = "#24241f"
TYPE = {
    "roman": "P052:style=Roman",
    "italic": "P052:style=Italic",
    "mono": "Nimbus Mono PS:style=Bold",
}


def font(style, size):
    path = check_output(["fc-match", "-f", "%{file}", TYPE[style]], text=True)
    return ImageFont.truetype(path, size)


def jacket(locale, title, source, crop, color, location, folio):
    canvas = Image.new("RGB", (1500, 720), PAPER)
    draw = ImageDraw.Draw(canvas)
    draw.rectangle((0, 0, 32, 720), fill=color)
    draw.line((40, 0, 40, 720), fill="#b5a992", width=2)
    with Image.open(MEDIA / locale / source) as page:
        box = tuple(round(value * page.width / 600) for value in crop)
        photo = ImageOps.fit(page.crop(box), (676, 720), method=Image.Resampling.LANCZOS)
        canvas.paste(photo, (824, 0))
    draw.text((94, 65), "TRAVEL ARCHIVE", font=font("mono", 32), fill=INK)
    draw.line((94, 128, 752, 128), fill=INK, width=2)
    for n, line in enumerate(title):
        draw.text((86, 202 + 142*n), line, font=font("italic" if n else "roman", 117), fill=INK)
    draw.line((94, 576, 752, 576), fill=INK, width=2)
    draw.text((94, 603), location, font=font("mono", 34), fill=INK)
    draw.text((94, 657), folio, font=font("mono", 27), fill=INK)
    canvas.save(MEDIA / locale / "jacket.webp", quality=91, method=6)


if __name__ == "__main__":
    jacket("en", ("A Few Trips", "I Kept"), "book-editorial.webp",
           (46, 24, 297, 402), "#c24c25", "KYOTO  /  JAPAN", "08  /  29")
    jacket("tr", ("Vadiler", "Arasında"), "book-photos.webp",
           (304, 30, 576, 395), "#387087", "GÖREME  /  TÜRKİYE", "05  /  11")
