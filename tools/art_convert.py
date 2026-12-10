#!/usr/bin/env python3
"""Turns the pictures in art/source/ into ROM files in mem/.

    python3 tools/art_convert.py            write mem/*.mem
    python3 tools/art_convert.py --preview  also write build/preview_*.png

Every pixel is stored as a 6-bit palette index. Index 0 means transparent;
palettes hold 12-bit RGB (4 bits per channel, what the board's VGA can show).
The layout of each ROM is described next to the module that reads it
(rtl/*_art.sv) - change both together. Only the standard library is used.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from png_io import read_png, write_png  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art" / "source"
MEM = ROOT / "mem"

MAPS = ["basic", "gaps", "layers"]                 # map_id 0, 1, 2
CLASSES = ["agile", "heavy", "high-jumper"]        # class_id 0, 1, 2
WEAPONS = ["pulse", "rapid", "heavy-gun", "rail", "launcher", "machine-gun", "shotgun"]
# pose number -> (file name, frames). Order must match sprite_art.sv.
POSES = [("idle", 4), ("run", 6), ("jump", 2), ("fall", 2),
         ("slide", 3), ("dash", 3), ("double_jump", 4), ("hurt", 3)]
COLOURS = 63                                       # index 0 is "transparent"
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


# ---------------------------------------------------------------- pictures
def load(name):
    return read_png(SOURCE / name)


def crop(rows, x, y, width, height):
    return [row[x:x + width] for row in rows[y:y + height]]


def halve(rows):
    """Averages 2 x 2 blocks."""
    out = []
    for y in range(0, len(rows) - 1, 2):
        line = []
        for x in range(0, len(rows[0]) - 1, 2):
            block = (rows[y][x], rows[y][x + 1], rows[y + 1][x], rows[y + 1][x + 1])
            line.append(tuple((sum(p[c] for p in block) + 2) // 4 for c in range(4)))
        out.append(line)
    return out


def to_12bit(rows, dither=False):
    """Rows of (r, g, b) in 0..15, or None where transparent."""
    out = []
    for y, row in enumerate(rows):
        line = []
        for x, (r, g, b, a) in enumerate(row):
            if a < 128:
                line.append(None)
                continue
            bias = (BAYER[y & 3][x & 3] - 7.5) / 16 if dither else 0.0
            line.append(tuple(min(15, max(0, int(v * 15 / 255 + 0.5 + bias))) for v in (r, g, b)))
        out.append(line)
    return out


# ---------------------------------------------------------------- palettes
def median_cut(histogram, size):
    boxes = [sorted(histogram.items())]

    def spread(box):
        ranges = [max(c[i] for c, _ in box) - min(c[i] for c, _ in box) for i in range(3)]
        widest = max(range(3), key=lambda i: ranges[i])
        return ranges[widest] * sum(n for _, n in box) ** 0.5, widest

    while len(boxes) < size:
        candidates = [i for i, box in enumerate(boxes) if len(box) > 1]
        if not candidates:
            break
        index = max(candidates, key=lambda i: spread(boxes[i])[0])
        channel = spread(boxes[index])[1]
        box = sorted(boxes.pop(index), key=lambda item: (item[0][channel], item[0]))
        half, running, cut = sum(n for _, n in box) / 2, 0, 1
        for position, (_, count) in enumerate(box[:-1]):
            running += count
            cut = position + 1
            if running >= half:
                break
        boxes += [box[:cut], box[cut:]]
    palette = []
    for box in boxes:
        total = sum(n for _, n in box)
        palette.append(tuple(int(sum(c[i] * n for c, n in box) / total + 0.5) for i in range(3)))
    return palette


def index_images(images):
    """One shared palette for a list of 12-bit images.

    Returns (palette of 64 entries, list of flat index lists)."""
    histogram = {}
    for image in images:
        for row in image:
            for colour in row:
                if colour is not None:
                    histogram[colour] = histogram.get(colour, 0) + 1
    chosen = sorted(histogram) if len(histogram) <= COLOURS else median_cut(histogram, COLOURS)
    nearest = {c: 1 + min(range(len(chosen)),
                          key=lambda i: sum((c[k] - chosen[i][k]) ** 2 for k in range(3)))
               for c in histogram}
    palette = [(0, 0, 0)] + chosen
    palette += [(0, 0, 0)] * (64 - len(palette))
    flats = [[0 if c is None else nearest[c] for row in image for c in row] for image in images]
    return palette, flats


def write_mem(name, values, digits):
    with (MEM / name).open("w", encoding="ascii", newline="\n") as output:
        output.write("".join(f"{v:0{digits}x}\n" for v in values))
    return len(values)


def write_palette(name, palettes, size):
    """size = entries the ROM array has (unused ones are written as 0)."""
    flat = [(r << 8) | (g << 4) | b for palette in palettes for r, g, b in palette]
    write_mem(name, flat + [0] * (size - len(flat)), 3)


# ---------------------------------------------------------------- ROM sets
def backgrounds():
    """bg.mem: map * 57750 + y * 330 + x.   bg_pal.mem: map * 64 + index."""
    palettes, data = [], []
    for name in MAPS:
        width, height, rows = load(f"stages/{name}.png")
        assert (width, height) == (660, 350)
        palette, (flat,) = index_images([to_12bit(halve(rows), dither=True)])
        palettes.append(palette)
        data += flat
    write_palette("bg_pal.mem", palettes, 256)
    return {"bg.mem": write_mem("bg.mem", data, 2)}


def penguins():
    """sprite.mem: (set * 27 + first[pose] + frame) * 1024 + v * 32 + u,
    set = class * 2 + player."""
    images = []
    for class_name in CLASSES:
        for player in ("p1", "p2"):
            for pose, frames in POSES:
                width, height, rows = load(f"sprites/{class_name}-{player}-{pose}.png")
                assert (width, height) == (32 * frames, 32), (class_name, pose, width, height)
                images += [to_12bit(crop(rows, 32 * f, 0, 32, 32)) for f in range(frames)]
    palette, flats = index_images(images)
    write_palette("sprite_pal.mem", [palette], 64)
    return {"sprite.mem": write_mem("sprite.mem", [v for f in flats for v in f], 2)}


def podium():
    """One 32 x 32 win frame per class and player for the Result podium."""
    images = []
    for class_name in CLASSES:
        for player in ("p1", "p2"):
            width, height, rows = load(f"sprites/{class_name}-{player}-win.png")
            assert width >= 32 and height == 32
            images.append(to_12bit(crop(rows, 0, 0, 32, 32)))
    palette, flats = index_images(images)
    write_palette("podium_pal.mem", [palette], 64)
    return {"podium.mem": write_mem("podium.mem", [value for frame in flats for value in frame], 2)}


def hud():
    """hud.mem: portraits (class * 2 + player) * 784 + y * 28 + x,
    then at 4704: weapon * 264 + y * 22 + x."""
    images = []
    for class_name in CLASSES:
        for player in ("p1", "p2"):
            width, height, rows = load(f"sprites/portrait-{class_name}-{player}.png")
            assert (width, height) == (28, 28)
            images.append(to_12bit(rows))
    for weapon in WEAPONS:
        images.append(to_12bit(crop(load(f"weapons/{weapon}.png")[2], 0, 0, 22, 12)))
    palette, flats = index_images(images)
    write_palette("hud_pal.mem", [palette], 64)
    return {"hud.mem": write_mem("hud.mem", [v for f in flats for v in f], 2)}


def guns():
    """gun.mem: (weapon * 2 + recoil) * 264 + v * 22 + u."""
    images = []
    for weapon in WEAPONS:
        width, height, rows = load(f"weapons/{weapon}.png")
        assert (width, height) == (44, 12)
        images += [to_12bit(crop(rows, 22 * f, 0, 22, 12)) for f in range(2)]
    palette, flats = index_images(images)
    write_palette("gun_pal.mem", [palette], 64)
    return {"gun.mem": write_mem("gun.mem", [v for f in flats for v in f], 2)}


def props():
    """prop.mem: crate v * 16 + u, then at 240: frame * 1008 + v * 28 + u."""
    images = [to_12bit(load("vfx/crate_idle.png")[2])]
    width, height, rows = load("vfx/crate_parachute.png")
    assert (width, height) == (112, 36)
    images += [to_12bit(crop(rows, 28 * f, 0, 28, 36)) for f in range(4)]
    palette, flats = index_images(images)
    write_palette("prop_pal.mem", [palette], 64)
    return {"prop.mem": write_mem("prop.mem", [v for f in flats for v in f], 2)}


def orca():
    """orca.mem: frame * 1792 + v * 56 + u (2 frames, 56 x 32, facing right)."""
    width, height, rows = load("vfx/orca.png")
    assert (width, height) == (112, 32)
    images = [to_12bit(crop(rows, 56 * f, 0, 56, 32)) for f in range(2)]
    palette, flats = index_images(images)
    write_palette("orca_pal.mem", [palette], 64)
    return {"orca.mem": write_mem("orca.mem", [v for f in flats for v in f], 2)}


def menus():
    """menu.mem: 3 thumbnails 80 x 60 at 0, 3 portraits 64 x 64 at 14400,
    logo 188 x 132 at 26688, title 160 x 120 at 51504.
    menu_pal.mem: picture number (0..7, same order) * 64 + index."""
    pictures = [to_12bit(halve(load(f"stages/thumb-{m}.png")[2]), dither=True) for m in MAPS]
    pictures += [to_12bit(load(f"ui/portrait-big-{c}.png")[2]) for c in CLASSES]
    pictures += [to_12bit(load("stages/logo.png")[2])]
    pictures += [to_12bit(halve(load("stages/title-bg.png")[2]), dither=True)]
    palettes, data = [], []
    for picture in pictures:
        palette, (flat,) = index_images([picture])
        palettes.append(palette)
        data += flat
    write_palette("menu_pal.mem", palettes, 512)
    return {"menu.mem": write_mem("menu.mem", data, 2)}


# ---------------------------------------------------------------- preview
def preview():
    """Rebuilds pictures from the ROM files so a human can check them."""
    def words(name):
        return [int(line, 16) for line in (MEM / name).read_text().split()]

    def sheet(path, data, palette, tiles, columns, tile_w, tile_h):
        rows_needed = (len(tiles) + columns - 1) // columns
        width, height = columns * tile_w, rows_needed * tile_h
        rgb = bytearray([255, 0, 255] * (width * height))     # magenta = clear
        for number, (offset, w, h, base) in enumerate(tiles):
            left, top = (number % columns) * tile_w, (number // columns) * tile_h
            for y in range(h):
                for x in range(w):
                    index = data[offset + y * w + x]
                    if index:
                        colour = palette[base + index]
                        at = ((top + y) * width + left + x) * 3
                        rgb[at:at + 3] = bytes(((colour >> s) & 15) * 17 for s in (8, 4, 0))
        write_png(path, width, height, rgb)
        print(f"wrote {path}")

    out = ROOT / "build"
    out.mkdir(exist_ok=True)
    sheet(out / "preview_bg.png", words("bg.mem"), words("bg_pal.mem"),
          [(m * 57750, 330, 175, m * 64) for m in range(3)], 3, 330, 175)
    sheet(out / "preview_sprites.png", words("sprite.mem"), words("sprite_pal.mem"),
          [(n * 1024, 32, 32, 0) for n in range(162)], 27, 32, 32)
    hud_tiles = [(i * 784, 28, 28, 0) for i in range(6)]
    hud_tiles += [(4704 + i * 264, 22, 12, 0) for i in range(7)]
    sheet(out / "preview_hud.png", words("hud.mem"), words("hud_pal.mem"), hud_tiles, 7, 28, 28)
    menu_tiles = [(i * 4800, 80, 60, i * 64) for i in range(3)]
    menu_tiles += [(14400 + i * 4096, 64, 64, (3 + i) * 64) for i in range(3)]
    menu_tiles += [(26688, 188, 132, 6 * 64), (51504, 160, 120, 7 * 64)]
    sheet(out / "preview_menu.png", words("menu.mem"), words("menu_pal.mem"),
          menu_tiles, 4, 188, 132)


def main():
    total = 0
    for build in (backgrounds, penguins, podium, hud, guns, props, orca, menus):
        for name, count in build().items():
            total += count * 6
            print(f"{name:12s} {count:7d} pixels  {count * 6 / 1024:7.0f} Kb")
    print(f"total {total / 1024:.0f} Kb of image data (the FPGA has about 4860 Kb)")
    if "--preview" in sys.argv:
        preview()


if __name__ == "__main__":
    main()
