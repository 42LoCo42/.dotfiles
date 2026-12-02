#!/usr/bin/env python3
import xml.etree.ElementTree as XML
from sys import argv

from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.subset import Subsetter
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont

MATRIX = 0xF386
MATRIX_NAME = "uniF386"

REPL = 0xFFFD  # unicode replacement character "�"

svg = XML.parse("matrix.svg").getroot()
path = svg.find(".//{http://www.w3.org/2000/svg}path")

scale = 2.0
hoff = 600
voff = 800

glyph_pen = TTGlyphPen(None)
quadratic_pen = Cu2QuPen(glyph_pen, max_err=1.0)
transform_pen = TransformPen(quadratic_pen, (scale, 0, 0, -scale, 0, voff))
parse_path(path.attrib["d"], transform_pen)
matrix_glyph = glyph_pen.glyph()

font = TTFont(argv[1])

subsetter = Subsetter()
subsetter.populate(
    unicodes=(
        list(range(32, 128))
        + [
            0x02190,  # ←
            0x02192,  # →
            0x02500,  # ─
            0x02502,  # │
            0x02514,  # └
            0x0251C,  # ├
            0x0EE73,  # 
            0xF01EE,  # 󰇮
            0xF066F,  # 󰙯
            REPL,
        ]
    )
)
subsetter.subset(font)

order = font.getGlyphOrder()
if MATRIX_NAME in order:
    raise ValueError(f"{MATRIX_NAME} already in glpyh order!")

order = order + [MATRIX_NAME]
font.setGlyphOrder(order)
font["glyf"][MATRIX_NAME] = matrix_glyph
font["hmtx"][MATRIX_NAME] = (hoff, 0)

glyphs = font["glyf"].glyphs
for table in font["cmap"].tables:
    if table.isUnicode():
        table.cmap[MATRIX] = MATRIX_NAME

        repl = table.cmap.get(REPL)
        if repl != None:
            glyphs[".notdef"] = glyphs[repl]

font.save(argv[2])
