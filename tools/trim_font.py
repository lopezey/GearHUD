"""Cuts the Strive font down to what is drawn from it: capitals, digits, punctuation, "Beat".

    python tools/trim_font.py <the full strive.otf>

Writes GearHUD/art/strive.otf. Small text uses the strive_<size>.ttf cuts instead, and
anything missing falls back to the game's own font.
"""
import os, sys
from fontTools import subset

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "GearHUD", "art", "strive.otf")
subset.main([sys.argv[1], "--unicodes=U+0020-0060,U+007B-007E,U+0061,U+0065,U+0074,U+00A1,U+00BF-00DE,U+2019", "--drop-tables+=FFTM,feat,morx", "--no-hinting", "--desubroutinize",
             "--name-IDs=1,2", "--output-file=" + OUT])
