"""Build the small, product-owned POI vector font (requires fonttools)."""
from pathlib import Path
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.svgLib.path import parse_path

# Filled 24-unit silhouettes. Wide negative spaces survive small map sizes.
GLYPHS = {
    'historic': 'M3 21V10C3 5 7 2 12 2S21 5 21 10V21H16V11C16 8 14 6 12 6S8 8 8 11V21Z M2 21H22V23H2Z',
    'archaeology': 'M3 3H16V6H3Z M5 7H8V17H5Z M11 7H14V12L12 14H11Z M3 18H16V21H3Z M17 14L20 12L23 16L21 18Z M17 20L19 17L22 19V21H17Z',
    'monument': 'M10 2H14L16 17H8Z M6 18H18V20H6Z M3 21H21V23H3Z',
    'castle': 'M2 3H5V6H7V3H10V10H14V3H17V6H19V3H22V22H15V17C15 13 9 13 9 17V22H2Z',
    'heritage': 'M12 2L22 7V9H2V7Z M4 11H7V18H4Z M10.5 11H13.5V18H10.5Z M17 11H20V18H17Z M2 20H22V23H2Z',
    'museum': 'M12 2L22 7V9H2V7Z M4 11H7V19H4Z M17 11H20V19H17Z M9 11H15V19H13V15H11V19H9Z M2 21H22V23H2Z',
    'arts': 'M12 2C6 2 2 6 2 12C2 18 6 22 12 22C15 22 16 20 14 18C12 16 14 14 17 14H19C24 14 23 7 19 4C17 2.5 15 2 12 2Z M5 11C5 8.5 8 8.5 8 11C8 13.5 5 13.5 5 11Z M8 6C8 3.5 11 3.5 11 6C11 8.5 8 8.5 8 6Z M14 6C14 3.5 17 3.5 17 6C17 8.5 14 8.5 14 6Z M18 10C18 8 21 8 21 10C21 12 18 12 18 10Z',
    'theatre': 'M2 3Q7 5 12 3V11C12 16 9 19 7 20C4 18 2 15 2 11Z M4 7V9H6V7Z M8 7V9H10V7Z M4 12Q7 18 10 12Z M14 5Q18 7 22 5V14C22 18 19 21 17 22L14 19V15Q17 12 20 16V13Q17 10 14 12Z M16 8V10H18V8Z M19 8V10H21V8Z',
    'religious': 'M11 2H13V5C17 5.5 20 9 20 12H4C4 9 7 5.5 11 5Z M4 14H20V22H14V18C14 15.5 10 15.5 10 18V22H4Z',
    'nature': 'M1 21L9 4Q10 2 11 4L16 14L18 10Q19 8 20 10L24 21Z M7 12L10 10L13 12L10 6Z',
    'park': 'M12 2C8 2 6 5 6 8C1 9 1 16 6 17H10.5V20H7V23H17V20H13.5V17H18C23 16 23 9 18 8C18 5 16 2 12 2Z',
    'viewpoint': 'M5 3H9V6H5Z M15 3H19V6H15Z M4 7H10V10H14V7H20L23 16C25 23 13 25 13 18V13H11V18C11 25 -1 23 1 16Z M3.5 17.5C3.5 21 8.5 21 8.5 17.5C8.5 14 3.5 14 3.5 17.5Z M15.5 17.5C15.5 21 20.5 21 20.5 17.5C20.5 14 15.5 14 15.5 17.5Z',
    'square': 'M2 3H9V6H5V10H2Z M15 3H22V10H19V6H15Z M2 16H5V20H9V23H2Z M19 16H22V23H15V20H19Z M12 8L17 13L12 18L7 13Z',
    'landmark': 'M11 1H13V4H16L18 8H15V17H18V20H20V23H4V20H6V17H9V8H6L8 4H11Z M11 9V13H13V9Z',
    'market': 'M4 2H20L23 9C23 12 19 13 17 10C15 13 12 13 10 10C8 13 5 13 3 11C1 10 1 9 2 7Z M3 13H6V20H14V14H21V23H3Z M17 16V20H19V16Z',
    'food': 'M3 2H5V8H7V2H9V8H11V2H13V9C13 12 11 13 9.5 13V22H6.5V13C4 13 3 11 3 9Z M21 2V22H18V15H15V10C15 6 17 3 21 2Z',
    'activity': 'M12 5C8 5 8 0 12 0C16 0 16 5 12 5Z M10 6H14L17 10H21V13H16L13 10V15L17 21L14.5 23L10.5 17L8 23H4.5L8.5 14V10L6 13H2V10H4.5Z',
    'other': 'M12 1C6 1 3 5 3 10C3 15 9 21 12 24C15 21 21 15 21 10C21 5 18 1 12 1Z M8.5 10C8.5 5.5 15.5 5.5 15.5 10C15.5 14.5 8.5 14.5 8.5 10Z',
}

def main():
    root = Path(__file__).resolve().parents[1]
    out = root / 'assets/fonts/poi-categories.ttf'
    builder = FontBuilder(1000, isTTF=True)
    order = ['.notdef', *GLYPHS]
    builder.setupGlyphOrder(order)
    glyphs = {'.notdef': TTGlyphPen(None).glyph()}
    for name, path in GLYPHS.items():
        pen = TTGlyphPen(None)
        parse_path(path, TransformPen(Cu2QuPen(pen, 0.5, reverse_direction=True), (38, 0, 0, -38, 44, 956)))
        glyphs[name] = pen.glyph()
    builder.setupCharacterMap({0xE900 + i: name for i, name in enumerate(GLYPHS)})
    builder.setupGlyf(glyphs)
    builder.setupHorizontalMetrics({name: (1000, getattr(glyphs[name], 'xMin', 0)) for name in order})
    builder.setupHorizontalHeader(ascent=1000, descent=0)
    builder.setupNameTable({'familyName': 'PoiCategories', 'styleName': 'Regular',
                           'uniqueFontIdentifier': 'MemoryMap-PoiCategories-1',
                           'fullName': 'PoiCategories Regular', 'psName': 'PoiCategories-Regular'})
    builder.setupOS2(sTypoAscender=1000, sTypoDescender=0, usWinAscent=1000, usWinDescent=0)
    builder.setupPost()
    builder.save(out)
    vectors = root / 'assets/poi_icons'
    vectors.mkdir(exist_ok=True)
    for name, path in GLYPHS.items():
        (vectors / f'{name}.svg').write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="currentColor" d="{path}"/></svg>\n')
    print(f'{out}: {out.stat().st_size} bytes')

if __name__ == '__main__':
    main()
