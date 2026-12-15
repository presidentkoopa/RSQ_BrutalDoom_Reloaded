"""make_icon.py <bd22_reloaded_icon_sprite.png> -- writes tools/rsmenu/bd22vr_icon.png, the tooltip panel's icon.

The source is the RSQ UBQ Series' BD22 VR Reloaded icon (design/readme_art/mods/bd22_reloaded_icon_sprite.png: the marine
with his gun on the weapon-set gold panel, 104 x 84). The panel's fill (52,38,12) and edge (176,128,40) are taken out, so
it is a transparent sprite like the series' other mod icons (design/readme_art/mods/<mod>_icon.png), cropped to the sprite.
rstips.py copies it into the pk3 as graphics/rstip/RSQ_Options.png.
"""
import os, sys
from PIL import Image

PANEL = {(52, 38, 12), (176, 128, 40)}

def main():
    src = sys.argv[1]
    im = Image.open(src).convert('RGBA')
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if (r, g, b) in PANEL:
                px[x, y] = (0, 0, 0, 0)
    im = im.crop(im.getbbox())
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bd22vr_icon.png')
    im.save(out)
    print('wrote %s %dx%d' % (out, im.width, im.height))

if __name__ == '__main__':
    main()
