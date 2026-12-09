#!/usr/bin/env python3
"""Turns a folder of raw generated art into the files the game loads from art/.

Usage (from the project folder):
    python3 tools/import_raw_art.py raw_gpt_assets           # writes into art/
    python3 tools/import_raw_art.py raw_gpt_assets --report  # also prints every file written

What it does (CLAUDE.md section 27):
- Room backgrounds and the title picture are copied as they are (480x270).
- Sprite sheets are cut into one figure each. The flat background around each figure is
  removed (only the colour connected to the picture's edge, so a white tunic stays white),
  the figure is shrunk to the character's in-game height with a filtered resize, and the
  edge is made fully opaque or fully clear, so it stays crisp with Nearest filtering.
- Portraits, item icons, close-ups, flashback panels and mini-game pictures are cut and
  resized to the sizes the game draws them at (CLAUDE.md sections 5 and 6), so nothing is
  ever scaled at run time.
- Itaios's and Melo's idle sprites are cut from the store capsule painting (the pack has no
  sprite sheet for them). This step needs OpenCV (pip install opencv-python-headless) and is
  skipped, with a note, without it.
- Stand-ins for a few things the pack has no picture of (some clue pictures, the escort
  guards, the Herma's portrait) are made from art it does have, and the painted props that
  change a room painting with the story are made from the paintings themselves.

Needs Pillow and NumPy (pip install pillow numpy). The game itself never runs this.
"""

from __future__ import annotations

import argparse
import json
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"
WHITE = (255, 255, 255)
OUTLINE = (42, 22, 12)

written: list[str] = []


# --------------------------------------------------------------------------- helpers

def load_rgb(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGB"))


def corner_colour(rgb: np.ndarray) -> tuple[int, int, int]:
    """The most common colour among the four corners and the edge midpoints."""
    h, w, _ = rgb.shape
    samples = [rgb[0, 0], rgb[0, w - 1], rgb[h - 1, 0], rgb[h - 1, w - 1], rgb[0, w // 2], rgb[h // 2, 0]]
    counts: dict[tuple, int] = {}
    for s in samples:
        key = tuple(int(v) for v in s)
        counts[key] = counts.get(key, 0) + 1
    return max(counts, key=counts.get)


def background_mask(rgb: np.ndarray, bg: tuple[int, int, int], tol: int = 16) -> np.ndarray:
    """True where the pixel is background: close to [bg] and connected to the edge."""
    dist = np.abs(rgb.astype(int) - np.array(bg)[None, None, :]).max(axis=2)
    near = dist <= tol
    h, w = near.shape
    seen = np.zeros_like(near)
    queue: deque = deque()
    for x in range(w):
        for y in (0, h - 1):
            if near[y, x] and not seen[y, x]:
                seen[y, x] = True
                queue.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if near[y, x] and not seen[y, x]:
                seen[y, x] = True
                queue.append((y, x))
    while queue:
        y, x = queue.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < h and 0 <= nx < w and near[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                queue.append((ny, nx))
    # Enclosed gaps (between an arm and a body, inside a lyre) that are exactly the
    # background colour and big enough to be a gap rather than a highlight.
    exact = (dist <= 3) & ~seen
    for comp in _components(exact, 8, connect8=False):
        ys, xs = comp
        if len(ys) >= 24:
            seen[ys, xs] = True
    return seen


def _components(mask: np.ndarray, min_size: int, connect8: bool = True) -> list[tuple[np.ndarray, np.ndarray]]:
    h, w = mask.shape
    label = np.zeros((h, w), dtype=np.int32)
    out = []
    steps = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)] if connect8 else [(-1, 0), (1, 0), (0, -1), (0, 1)]
    current = 0
    for sy, sx in zip(*np.nonzero(mask)):
        if label[sy, sx]:
            continue
        current += 1
        label[sy, sx] = current
        queue = deque([(sy, sx)])
        ys, xs = [], []
        while queue:
            y, x = queue.popleft()
            ys.append(y)
            xs.append(x)
            for dy, dx in steps:
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not label[ny, nx]:
                    label[ny, nx] = current
                    queue.append((ny, nx))
        if len(ys) >= min_size:
            out.append((np.array(ys), np.array(xs)))
    return out


def figures(rgb: np.ndarray, bg: tuple[int, int, int], min_size: int = 400, tol: int = 16) -> list[dict]:
    """Each separate figure on a sheet: its box and its own alpha mask (row-major order)."""
    back = background_mask(rgb, bg, tol)
    comps = _components(~back, min_size)
    found = []
    for ys, xs in comps:
        box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
        found.append({"box": box, "ys": ys, "xs": xs})
    # Row-major: group by rows whose boxes overlap vertically, then left to right.
    found.sort(key=lambda f: f["box"][1])
    rows: list[list[dict]] = []
    for f in found:
        if rows and f["box"][1] < max(g["box"][3] for g in rows[-1]) - 20:
            rows[-1].append(f)
        else:
            rows.append([f])
    ordered = []
    for row in rows:
        ordered += sorted(row, key=lambda f: f["box"][0])
    return ordered


def defringe(rgb: np.ndarray, solid: np.ndarray, bg: tuple[int, int, int], passes: int = 2, tol: int = 60) -> np.ndarray:
    """Peels the soft halo (pixels blended with the background) off a silhouette's edge."""
    solid = solid.copy()
    near = np.abs(rgb.astype(int) - np.array(bg)[None, None, :]).max(axis=2) <= tol
    h, w = solid.shape
    for _ in range(passes):
        edge = np.zeros_like(solid)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            shifted = np.ones_like(solid)
            shifted[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = solid[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
            edge |= ~shifted
        peel = solid & edge & near
        if not peel.any():
            break
        solid &= ~peel
    return solid


def cutout(rgb: np.ndarray, fig: dict, pad: int = 0, bg: tuple[int, int, int] | None = None) -> Image.Image:
    """The figure as RGBA, cropped to its box, with only its own pixels opaque."""
    x0, y0, x1, y1 = fig["box"]
    solid = np.zeros(rgb.shape[:2], dtype=bool)
    solid[fig["ys"], fig["xs"]] = True
    if bg is not None:
        solid = defringe(rgb, solid, bg)
    alpha = np.where(solid, 255, 0).astype(np.uint8)
    rgba = np.dstack([rgb, alpha])[y0:y1, x0:x1]
    image = Image.fromarray(rgba, "RGBA")
    if pad:
        canvas = Image.new("RGBA", (image.width + pad * 2, image.height + pad * 2), (0, 0, 0, 0))
        canvas.paste(image, (pad, pad))
        image = canvas
    return image


def keyed(rgb: np.ndarray, bg: tuple[int, int, int] | None = None, tol: int = 16) -> Image.Image:
    """The whole picture as RGBA with the edge-connected background made clear."""
    bg = bg or corner_colour(rgb)
    back = background_mask(rgb, bg, tol)
    alpha = np.where(back, 0, 255).astype(np.uint8)
    return Image.fromarray(np.dstack([rgb, alpha]), "RGBA")


def shrink(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Filtered resize (Pillow premultiplies alpha), then hard alpha for crisp edges."""
    small = image.resize(size, Image.LANCZOS, reducing_gap=3.0)
    return harden(small)


def harden(image: Image.Image, threshold: int = 110) -> Image.Image:
    arr = np.asarray(image.convert("RGBA")).copy()
    arr[..., 3] = np.where(arr[..., 3] >= threshold, 255, 0)
    arr[arr[..., 3] == 0, :3] = 0
    return Image.fromarray(arr, "RGBA")


def fit(image: Image.Image, max_w: int, max_h: int) -> tuple[int, int]:
    scale = min(max_w / image.width, max_h / image.height)
    return max(1, round(image.width * scale)), max(1, round(image.height * scale))


def to_height(image: Image.Image, height: int) -> Image.Image:
    scale = height / image.height
    return shrink(image, (max(1, round(image.width * scale)), height))


def outline(image: Image.Image, colour: tuple[int, int, int] = OUTLINE) -> Image.Image:
    """Adds a 1 px dark outline around the opaque shape (the canvas must have room)."""
    arr = np.asarray(image.convert("RGBA")).copy()
    solid = arr[..., 3] > 0
    grow = np.zeros_like(solid)
    h, w = solid.shape
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dx == 0 and dy == 0:
                continue
            shifted = np.zeros_like(solid)
            shifted[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = solid[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
            grow |= shifted
    ring = grow & ~solid
    arr[ring] = (*colour, 255)
    return Image.fromarray(arr, "RGBA")


def on_canvas(image: Image.Image, size: tuple[int, int], anchor: str = "center") -> Image.Image:
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    x = (size[0] - image.width) // 2
    y = (size[1] - image.height) // 2 if anchor == "center" else size[1] - image.height
    canvas.paste(image, (x, y), image)
    return canvas


def save(image: Image.Image, relative: str) -> None:
    path = ART / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    if image.mode == "RGBA" and int(np.asarray(image)[..., 3].min()) == 255:
        image = image.convert("RGB")
    image.save(path, optimize=True)
    written.append(f"art/{relative} {image.width}x{image.height}")


def sharpen(image: Image.Image, amount: int = 60) -> Image.Image:
    return image.filter(ImageFilter.UnsharpMask(radius=1.0, percent=amount, threshold=2))


# --------------------------------------------------------------------------- the map

ROOMS = [
    "ch1_house", "ch1_olive_lane", "ch1_workshop", "ch1_courtyard", "ch1_dipylon_gate", "ch1_pavilion",
    "ch1_pigment_alley", "ch2_agora_square", "ch2_mint", "ch2_stoa_poikile", "ch2_fountain_house",
    "ch2_bouleuterion", "ch3_sundial_courtyard", "ch3_scroll_library", "ch3_muses_garden",
    "ch3_astronomer_study", "ch3_observatory_dome", "ch3_starlight_overlook", "ch4_cloud_gates",
    "ch4_apollo_terrace", "ch4_sky_forge", "ch4_athena_sanctuary", "ch4_banquet_balcony", "ch5_propylaea",
    "ch5_erechtheion", "ch5_parthenon_vault", "ch5_panathenaea_sunrise",
]

# Sprite sheets: the figures in reading order, each with its height in game pixels at
# depth scale 1.0 (props such as spears included). Since Stage 13 adults are about 90 px,
# a third of the 480x270 room's height at mid-floor (where the depth scale is 1.0), and
# the partners' 70 px canvas is about 75-80% of that (CLAUDE.md section 28).
SPRITE_SHEETS = {
    "sprites_ch1_npcs_sheet": [("mother", 85), ("meidias", 90), ("hector", 99), ("exekias", 90), ("sarpedon", 87)],
    "sprites_ch2_npcs_sheet": [("eleni", 85), ("kallias", 90), ("philon", 90), ("kleon", 92), ("argos", 40)],
    "sprites_ch3_npcs_sheet": [("thales", 92), ("kleobulina", 87), ("zenon", 94), ("eudoxus", 72), ("pegasus", 118)],
    "sprites_ch4_olympians_a": [("hermes", 92), ("apollo", 97), ("hephaestus", 94), ("aphrodite", 94)],
    "sprites_ch4_olympians_b": [("athena", 99), ("zeus", 101), ("hera", 97), ("eris", 94)],
}

EXPRESSIONS = ["neutral", "happy", "surprised", "thinking", "worried", "suspicious"]

ITEM_SHEETS = {
    "items_ch1_sheet": ["honey_figs", "apron", "soft_clay", "kiln_stamp", "real_impression", "scroll_scrap", "shard_bag"],
    "items_ch2_sheet": ["olive_oil", "silver_coin", "scroll_weight", "pipe_blueprint"],
    "items_ch3_sheet": ["bronze_mirror", "gear_key", "muses_scroll"],
    "items_ch4_sheet": ["winged_pass", "tuning_key", "laurel_seal", "athena_seal"],
}

# Close-ups: (x offset of the 4:3 crop in the 480x270 source). The crop is 360x270,
# shrunk to the 256x192 Potter's Eye picture.
CLOSE_UPS = {
    "inspect_forged_shard": 30,
    "inspect_herma_base": 60,
    "inspect_sundial_base": 40,
    "inspect_chaos_trinkets": 78,
    "inspect_zenon_note": 20,
}


def import_backgrounds(raw: Path) -> None:
    for room in ROOMS:
        src = raw / f"{room}.png"
        if src.exists():
            save(Image.open(src).convert("RGB"), f"backgrounds/bg_{room}.png")
    if (raw / "title_bg.png").exists():
        save(Image.open(raw / "title_bg.png").convert("RGB"), "backgrounds/bg_title.png")


def import_sprites(raw: Path) -> dict[str, tuple[int, int]]:
    sizes = {}
    for sheet, cast in SPRITE_SHEETS.items():
        rgb = load_rgb(raw / f"{sheet}.png")
        bg = corner_colour(rgb)
        figs = figures(rgb, bg, min_size=1500)
        if len(figs) != len(cast):
            raise SystemExit(f"{sheet}: found {len(figs)} figures, expected {len(cast)}")
        for fig, (npc_id, height) in zip(figs, cast):
            sprite = to_height(cutout(rgb, fig, bg=bg), height)
            save(sprite, f"characters/{npc_id}/{npc_id}_idle.png")
            sizes[npc_id] = sprite.size
    return sizes


def _portrait(cell_rgb: np.ndarray, side: int | None = None) -> Image.Image:
    """Keys out the flat background, crops a square around the head and shrinks it to 64x64."""
    image = keyed(cell_rgb, corner_colour(cell_rgb), tol=14)
    alpha = np.asarray(image)[..., 3] > 0
    ys, xs = np.nonzero(alpha)
    top = int(ys.min())
    h, w = alpha.shape
    side = side or min(h, w)
    head_rows = alpha[top:top + max(8, side // 3)]
    hx = np.nonzero(head_rows.any(axis=0))[0]
    centre = (int(hx.min()) + int(hx.max())) // 2
    left = min(max(0, centre - side // 2), w - side)
    top = min(max(0, top - 3), h - side)
    square = image.crop((left, top, left + side, top + side))
    return shrink(square, (64, 64))


def import_portraits(raw: Path) -> None:
    for path in sorted(raw.glob("*_neutral.png")):
        speaker = path.stem[: -len("_neutral")]
        save(_portrait(load_rgb(path), side=168), f"portraits/{speaker}/{speaker}_neutral.png")
    for partner in ("itaios", "melo"):
        sheet = raw / f"{partner}_portraits_sheet.png"
        if not sheet.exists():
            continue
        rgb = load_rgb(sheet)
        cell_w, cell_h = rgb.shape[1] // 3, rgb.shape[0] // 2
        for index, expression in enumerate(EXPRESSIONS):
            col, row = index % 3, index // 3
            cell = rgb[row * cell_h:(row + 1) * cell_h, col * cell_w:(col + 1) * cell_w]
            save(_portrait(cell), f"portraits/{partner}/{partner}_{expression}.png")


def icon(image: Image.Image, size: int = 24) -> Image.Image:
    """An item or clue icon: fit inside size-2, a 1 px dark outline, on a size x size canvas."""
    inner = size - 2
    small = shrink(image, fit(image, inner, inner))
    return outline(on_canvas(small, (size, size)))


def import_items(raw: Path) -> None:
    for sheet, icons in ITEM_SHEETS.items():
        rgb = load_rgb(raw / f"{sheet}.png")
        bg = corner_colour(rgb)
        figs = figures(rgb, bg, min_size=800)
        if len(figs) != len(icons):
            raise SystemExit(f"{sheet}: found {len(figs)} items, expected {len(icons)}")
        for fig, name in zip(figs, icons):
            save(icon(cutout(rgb, fig, bg=bg)), f"items/{name}.png")


def import_close_ups(raw: Path) -> None:
    for name, left in CLOSE_UPS.items():
        src = raw / f"{name}.png"
        if not src.exists():
            continue
        image = Image.open(src).convert("RGB").crop((left, 0, left + 360, 270))
        save(sharpen(image.resize((256, 192), Image.LANCZOS)), f"backgrounds/insp_{name}.png")


def import_flashbacks(raw: Path) -> None:
    for n in (1, 2, 3):
        src = raw / f"flashback_ch1_p{n}.png"
        if src.exists():
            image = Image.open(src).convert("RGB").resize((320, 180), Image.LANCZOS)
            save(sharpen(image), f"backgrounds/fb_ch1_origin_memory_{n}.png")


# Clue pictures and the Chapter 5 chalk note have no art of their own, so they are cut
# from the picture that shows that very thing: (source, crop box in the source).
DERIVED_ICONS = {
    "clue_backwards_stamp": ("inspect_forged_shard", (172, 72, 318, 206)),
    "clue_hollow_herma": ("inspect_herma_base", (40, 60, 300, 250)),
    "clue_reflected_sunbeam": ("inspect_sundial_base", (0, 0, 330, 210)),
    "clue_echo_pebble": ("inspect_chaos_trinkets", (122, 88, 250, 180)),
    "clue_mirror_prism": ("inspect_chaos_trinkets", (252, 36, 370, 166)),
    "clue_eris_apple_crest": ("inspect_chaos_trinkets", (92, 12, 400, 262)),
    "clue_vault_latch": ("inspect_zenon_note", (100, 0, 330, 210)),
    "clue_decoy_vase": ("minigame_ch1_decoy_amphora", None),
    "clue_chalk_scroll": ("items_ch1_sheet#5", None),
    "clue_vault_of_wisdom": ("minigame_ch5_vault_lock#1", None),
    "clue_zenon_culprit": ("zenon_neutral", None),
    "zenon_slate_note": ("minigame_ch5_vault_lock#0", None),
}

# The UI kit, in reading order: the parchment panel, the satchel bar, the scroll, then
# the four HUD buttons (CLAUDE.md section 16 lists the HUD icon names).
UI_KIT = ["ui_panel_parchment", "ui_satchel_bar", "ui_scroll_parchment",
          "ui_hud_scroll", "ui_hud_map", "ui_hud_melo", "ui_hud_settings"]

# The Crest Lock's medallions in the sheet's reading order, by the symbol each stands for.
MEDALLIONS = ["thunderbolt", "peacock_feather", "owl", "winged_sandal", "lyre", "hammer", "dove", "trident"]
# The pipe tiles in the sheet's reading order (openings are fixed by the game, section 20).
PIPE_TILES = ["straight", "elbow", "tee", "cross", "stone", "glow"]

# Sizes the game draws these at (see the mini-game scripts and CLAUDE.md section 20).
PIPE_TILE = 32
DOME_SIDE = 200
LOCK_ART = (150, 180)
TOKEN_BIG, TOKEN_SMALL = 32, 16


def _source(raw: Path, spec: str) -> Image.Image:
    """'name' (whole picture, background keyed out) or 'name#n' (its n-th figure)."""
    name, _, index = spec.partition("#")
    rgb = load_rgb(raw / f"{name}.png")
    bg = corner_colour(rgb)
    if index:
        figs = figures(rgb, bg, min_size=300)
        return cutout(rgb, figs[int(index)], bg=bg)
    return keyed(rgb, bg, tol=14)


def import_derived_icons(raw: Path) -> None:
    for name, (source, box) in DERIVED_ICONS.items():
        if not (raw / f"{source.partition('#')[0]}.png").exists():
            continue
        if box is None:
            image = _source(raw, source)
            alpha = np.asarray(image)[..., 3] > 0
            ys, xs = np.nonzero(alpha)
            image = image.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
        else:
            image = Image.open(raw / f"{source}.png").convert("RGBA").crop(box)
        save(icon(image), f"items/{name}.png")


def import_ui(raw: Path) -> None:
    src = raw / "ui_frame_kit.png"
    if not src.exists():
        return
    rgb = load_rgb(src)
    bg = corner_colour(rgb)
    figs = figures(rgb, bg, min_size=300)
    for fig, name in zip(figs, UI_KIT):
        image = cutout(rgb, fig, bg=bg)
        if name.startswith("ui_hud_"):
            image = shrink(image, (16, 16))
        save(image, f"ui/{name}.png")
    capsule = raw / "steam_capsule_art.png"
    if capsule.exists():
        save(Image.open(capsule).convert("RGB"), "ui/store_capsule.png")


def _strip(images: list[Image.Image], cell: int) -> Image.Image:
    sheet = Image.new("RGBA", (cell * len(images), cell), (0, 0, 0, 0))
    for i, image in enumerate(images):
        sheet.paste(image, (i * cell, 0), image)
    return sheet


def _token(image: Image.Image, side: int) -> Image.Image:
    return on_canvas(shrink(image, fit(image, side, side)), (side, side))


def import_minigames(raw: Path) -> None:
    # Chapter 1: the decoy amphora the Vase Reconstruction cuts into shards (max 280x176).
    src = raw / "minigame_ch1_decoy_amphora.png"
    if src.exists():
        vase = _source(raw, "minigame_ch1_decoy_amphora#0")
        save(shrink(vase, fit(vase, 280, 176)), "backgrounds/mg_ch1_vase_reconstruction.png")
    # Chapter 2: the pipe tiles, one 32x32 strip.
    src = raw / "minigame_ch2_pipes_sheet.png"
    if src.exists():
        rgb = load_rgb(src)
        figs = figures(rgb, corner_colour(rgb), min_size=300)
        tiles = []
        for fig in figs[:len(PIPE_TILES)]:
            x0, y0, x1, y1 = fig["box"]
            tile = Image.fromarray(rgb[y0:y1, x0:x1]).convert("RGBA")
            tiles.append(sharpen(tile.resize((PIPE_TILE, PIPE_TILE), Image.LANCZOS), 40))
        save(_strip(tiles, PIPE_TILE), "backgrounds/mg_ch2_agora_pipes.png")
    # Chapter 3: the aligned Sky Dome, shown once the rings are set.
    src = raw / "minigame_ch3_star_rings.png"
    if src.exists():
        dome = _source(raw, "minigame_ch3_star_rings#0")
        save(shrink(dome, fit(dome, DOME_SIDE, DOME_SIDE)), "backgrounds/mg_ch3_constellation_dome.png")
    # Chapter 4: the eight medallions, 32 px on the top row and 16 px below.
    src = raw / "minigame_ch4_olympian_medallions.png"
    if src.exists():
        rgb = load_rgb(src)
        bg = corner_colour(rgb)
        figs = figures(rgb, bg, min_size=300)
        medals = [cutout(rgb, f, bg=bg) for f in figs[:len(MEDALLIONS)]]
        sheet = Image.new("RGBA", (TOKEN_BIG * len(medals), TOKEN_BIG + TOKEN_SMALL), (0, 0, 0, 0))
        for i, medal in enumerate(medals):
            big = _token(medal, TOKEN_BIG)
            small = _token(medal, TOKEN_SMALL)
            sheet.paste(big, (i * TOKEN_BIG, 0), big)
            sheet.paste(small, (i * TOKEN_BIG, TOKEN_BIG), small)
        save(sheet, "backgrounds/mg_ch4_olympian_symbols.png")
    # Chapter 5: the lock in harmony (left), and the relic and seal tokens (right):
    # amphora, coin stamp, astrolabe and seal, 32 px on the top row and 16 px below.
    src = raw / "minigame_ch5_vault_lock.png"
    if src.exists():
        rgb = load_rgb(src)
        bg = corner_colour(rgb)
        figs = figures(rgb, bg, min_size=300)
        lock = cutout(rgb, figs[1], bg=bg)
        lock_small = on_canvas(shrink(lock, fit(lock, *LOCK_ART)), LOCK_ART, anchor="bottom")
        # The three relic medallions, measured on the 480x480 sheet.
        relic_boxes = {"amphora": (219, 109, 305, 195), "coin_stamp": (106, 282, 192, 368), "astrolabe": (329, 282, 415, 368)}
        tokens = [Image.fromarray(np.dstack([rgb, np.full(rgb.shape[:2], 255, np.uint8)])).crop(b) for b in relic_boxes.values()]
        tokens = [_round(t) for t in tokens]
        seal_rgb = load_rgb(raw / "items_ch4_sheet.png")
        seal_bg = corner_colour(seal_rgb)
        seal = cutout(seal_rgb, figures(seal_rgb, seal_bg, min_size=800)[3], bg=seal_bg)
        tokens.append(seal)
        sheet = Image.new("RGBA", (LOCK_ART[0] + TOKEN_BIG * len(tokens), LOCK_ART[1]), (0, 0, 0, 0))
        sheet.paste(lock_small, (0, 0), lock_small)
        for i, token in enumerate(tokens):
            big = _token(token, TOKEN_BIG)
            small = _token(token, TOKEN_SMALL)
            sheet.paste(big, (LOCK_ART[0] + i * TOKEN_BIG, 0), big)
            sheet.paste(small, (LOCK_ART[0] + i * TOKEN_BIG, TOKEN_BIG), small)
        save(sheet, "backgrounds/mg_ch5_three_owls_lock.png")


def _round(image: Image.Image) -> Image.Image:
    """Keeps the round medallion in a square crop and clears the corners."""
    arr = np.asarray(image.convert("RGBA")).copy()
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    inside = (xx - (w - 1) / 2) ** 2 + (yy - (h - 1) / 2) ** 2 <= (min(w, h) / 2) ** 2
    arr[~inside, 3] = 0
    return Image.fromarray(arr, "RGBA")


# Painted props (CLAUDE.md section 27). A story step can add or take away something the room
# painting shows; an ArtProp node in the room scene draws one of these pictures over the
# painting at the right moment. "cover" pictures hide a painted item once it is taken, by
# repeating (mirrored) a clean strip of the same painting beside it; "add" pictures show
# something that appears. Each is (file, room, kind, box, extra).
PROPS = [
    ("prop_ch1_house_satchel_gone", "ch1_house", "cover", (299, 167, 331, 191), (337, 350)),
    ("prop_ch4_apollo_terrace_key_gone", "ch4_apollo_terrace", "sky", (334, 0, 414, 30), None),
    ("prop_ch2_fountain_house_open_grate", "ch2_fountain_house", "open_grate", (423, 90, 460, 123), None),
    ("prop_ch5_erechtheion_vault_stairs", "ch5_erechtheion", "stairs", (164, 166, 216, 202), None),
]


def _mirror_strip(bg: np.ndarray, box: tuple[int, int, int, int], strip: tuple[int, int]) -> np.ndarray:
    """Fills box row by row from the columns strip[0]..strip[1], mirrored back and forth."""
    x0, y0, x1, y1 = box
    cols = list(range(strip[0], strip[1]))
    cycle = cols + cols[-2:0:-1]
    out = np.empty((y1 - y0, x1 - x0, 3), dtype=np.uint8)
    for i in range(x1 - x0):
        out[:, i] = bg[y0:y1, cycle[i % len(cycle)]]
    return out


def _blur(img: np.ndarray, r: int) -> np.ndarray:
    """A box blur of radius r (edges repeated)."""
    pad = np.pad(img.astype(np.float32), ((r, r), (r, r), (0, 0)), mode="edge")
    acc = np.zeros_like(img, dtype=np.float32)
    for dy in range(2 * r + 1):
        for dx in range(2 * r + 1):
            acc += pad[dy:dy + img.shape[0], dx:dx + img.shape[1]]
    return acc / (2 * r + 1) ** 2


def _edges(bg: np.ndarray, box: tuple[int, int, int, int]) -> np.ndarray:
    """Each row of box blended smoothly from the colour just left of it to the colour just right."""
    x0, y0, x1, y1 = box
    left = _blur(bg[y0:y1, x0 - 3:x0].astype(np.float32), 1).mean(axis=1)
    right = _blur(bg[y0:y1, x1:x1 + 3].astype(np.float32), 1).mean(axis=1)
    t = np.linspace(0.0, 1.0, x1 - x0)[None, :, None]
    return left[:, None, :] * (1 - t) + right[:, None, :] * t


def _sky(bg: np.ndarray, box: tuple[int, int, int, int], _unused: object) -> np.ndarray:
    """Open sky: each row blends from the colour left of the box to the colour right of it."""
    return np.clip(_edges(bg, box), 0, 255).astype(np.uint8)


def _open_grate(bg: np.ndarray, box: tuple[int, int, int, int]) -> np.ndarray:
    """The grate's opening with the bars gone and a terracotta pipe elbow inside."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    out = np.zeros((h, w, 3), dtype=np.uint8)
    for y in range(h):  # a dark hole, a little lighter at the top
        shade = 34 - int(14 * y / h)
        out[y, :] = (shade + 10, shade, max(shade - 8, 8))
    yy, xx = np.mgrid[0:h, 0:w]
    cx, cy, radius, half = w * 0.62, h * 1.02, w * 0.42, 5.5  # the elbow bends up out of the floor
    dist = np.hypot(xx - cx, yy - cy)
    ring = (np.abs(dist - radius) <= half) & (xx <= cx + 1) & (yy <= cy)
    leg = (np.abs(yy - (cy - radius)) <= half) & (xx >= cx) & (xx < w)  # then runs off to the right
    pipe = ring | leg
    light = (xx - cx) * -0.6 + (yy - cy) * -0.8  # lit from the upper left
    base = np.array([176, 88, 48]); hi = np.array([222, 138, 84]); lo = np.array([116, 52, 28])
    t = np.clip((light - light[pipe].min()) / max(np.ptp(light[pipe]), 1), 0, 1)[..., None]
    col = np.where(t > 0.66, hi, np.where(t < 0.33, lo, base))
    out[pipe] = col[pipe]
    for collar_x in (int(cx + radius * 0.35), w - 6):  # two clay collars on the straight leg
        sel = leg & (xx >= collar_x) & (xx <= collar_x + 1)
        out[sel] = (96, 42, 22)
    edge = pipe & ~np.roll(pipe, 1, axis=0)
    out[edge] = (240, 170, 110)
    return out


def _stairs(bg: np.ndarray, box: tuple[int, int, int, int]) -> np.ndarray:
    """A dark opening in the stone with steps going down, where the slab stood."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    out = bg[y0:y1, x0:x1].copy()
    stone = np.array([222, 196, 170]); edge = np.array([150, 120, 100])
    out[:, :] = stone
    out[0, :] = edge; out[:, 0] = edge; out[:, -1] = edge
    inner = (3, 3, w - 3, h)
    for y in range(inner[1], inner[3]):
        shade = 70 - int(50 * (y - inner[1]) / (inner[3] - inner[1]))
        out[y, inner[0]:inner[2]] = (shade + 18, shade + 8, shade)
    out[1:3, 1:-1] = (236, 214, 190)  # the lintel's lit top
    y = inner[1] + 4
    for n in range(5):
        inset = 2 + n * 3
        lit = 176 - n * 26
        out[y:y + 2, inner[0] + inset:inner[2] - inset] = (lit + 28, lit + 12, lit)
        out[y + 2:y + 6, inner[0] + inset:inner[2] - inset] = (lit // 2 + 14, lit // 2 + 6, lit // 2)
        y += 6
        if y >= inner[3]:
            break
    return out


# Itaios and Melo have no sprite sheet, so their in-world idle sprites are cut from the
# store capsule painting, where both stand full length (CLAUDE.md section 27). The cut uses
# OpenCV's GrabCut with hand-placed hints (boxes in the capsule's 480x270 pixels): "fg" is
# surely the character, "bg" surely not. Both are drawn at one scale on the shared
# PARTNER_CANVAS (section 6), feet on the bottom row.
PARTNERS = {
    "melo": dict(
        rect=(78, 12, 240, 258),
        fg=[(196, 52, 226, 88), (152, 32, 198, 108), (206, 100, 232, 112), (152, 112, 198, 172), (146, 186, 160, 228),
            (172, 186, 186, 228), (142, 236, 160, 250), (178, 236, 198, 250), (98, 48, 146, 74), (104, 96, 146, 122)],
        bg=[(78, 12, 92, 30), (96, 36, 122, 43), (78, 132, 128, 172), (78, 176, 138, 258), (226, 74, 240, 98),
            (216, 113, 240, 127), (218, 128, 240, 258), (205, 140, 240, 258), (191, 188, 212, 228), (162, 196, 171, 230),
            (162, 232, 174, 258), (132, 124, 150, 138)]),
    "itaios": dict(
        rect=(214, 6, 332, 258),
        fg=[(250, 20, 300, 70), (236, 80, 282, 190), (294, 92, 326, 122), (234, 205, 243, 250), (268, 205, 282, 250)],
        bg=[(250, 186, 262, 244), (244, 219, 263, 245), (246, 245, 263, 251), (214, 96, 226, 112), (214, 140, 224, 258), (226, 15, 243, 75), (285, 135, 332, 175),
            (284, 176, 332, 258)],
        keep_blue=(280, 66, 302, 96)),  # the magnifying glass's lens is pale blue
}
PARTNER_SCALE = 70 / 244  # capsule pixels to sprite pixels, the same for both: Itaios (244 tall) fills the canvas
PARTNER_CANVAS = (52, 70)  # Stage 13: was 48x64


def import_partners(raw: Path) -> None:
    src_path = raw / "steam_capsule_art.png"
    if not src_path.exists():
        return
    try:
        import cv2  # optional: pip install opencv-python-headless
    except ImportError:
        print("note: OpenCV is not installed, so Itaios's and Melo's sprites were not cut from the capsule")
        return
    rgb = load_rgb(src_path)
    bgr = np.ascontiguousarray(rgb[..., ::-1])
    for name, spec in PARTNERS.items():
        x0, y0, x1, y1 = spec["rect"]
        mask = np.full(rgb.shape[:2], cv2.GC_BGD, np.uint8)
        mask[y0:y1, x0:x1] = cv2.GC_PR_FGD
        for a, b, c, d in spec["bg"]:
            mask[b:d, a:c] = cv2.GC_BGD
        for a, b, c, d in spec["fg"]:
            mask[b:d, a:c] = cv2.GC_FGD
        bgd = np.zeros((1, 65), np.float64)
        fgd = np.zeros((1, 65), np.float64)
        cv2.setRNGSeed(7)
        cv2.grabCut(bgr, mask, None, bgd, fgd, 10, cv2.GC_INIT_WITH_MASK)
        solid = (mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)
        # Sky showing through a gap is never part of either partner (except the lens).
        r, g, b = (rgb[..., i].astype(int) for i in range(3))
        sky = (b > r + 40) & (b > g + 10)
        if "keep_blue" in spec:
            kx0, ky0, kx1, ky1 = spec["keep_blue"]
            sky[ky0:ky1, kx0:kx1] = False
        solid &= ~sky
        parts = _components(solid, 1)
        biggest = max(parts, key=lambda part: len(part[0]))
        keep = np.zeros_like(solid)
        keep[biggest] = True
        rgba = np.dstack([rgb, np.where(keep, 255, 0).astype(np.uint8)])[y0:y1, x0:x1]
        figure = Image.fromarray(rgba, "RGBA")
        figure = figure.crop(figure.getbbox())
        small = shrink(figure, (round(figure.width * PARTNER_SCALE), round(figure.height * PARTNER_SCALE)))
        save(on_canvas(small, PARTNER_CANVAS, anchor="bottom"), f"characters/{name}/{name}_idle.png")


# Stand-ins made from art the pack does have, for things it has none of (CLAUDE.md
# section 27). Each says where it comes from, so an artist can replace it.
STAND_IN_ICONS = {  # clue pictures cut from the room paintings and the game's own art
    "clue_mint_chalk": ("room:ch2_mint", (256, 168, 300, 198)),             # the chalk by the anvil
    "clue_three_owls_sketch": ("room:ch3_astronomer_study", (46, 146, 120, 182)),  # the desk parchment
    "clue_kleon_ostrakon": ("room:ch2_bouleuterion", (122, 138, 182, 182)),  # a basket of ostraka
    "clue_eris_tingle": ("art:portraits/melo/melo_surprised.png", (8, 4, 56, 52)),  # Melo's wings tingle
    "clue_cloaked_buyer": ("silhouette:characters/zenon/zenon_idle.png", None),  # a cloaked shape, no face
}


def _hue_shift(image: Image.Image, lo: float, hi: float, to: float) -> Image.Image:
    """Turns every colour whose hue is between lo and hi (degrees) to the hue to."""
    rgba = image.convert("RGBA")
    hsv = np.asarray(rgba.convert("RGB").convert("HSV")).copy()
    hue = hsv[..., 0].astype(np.float32) * 360.0 / 255.0
    pick = (hue >= lo) & (hue <= hi) & (hsv[..., 1] > 50)
    hsv[..., 0] = np.where(pick, int(to * 255 / 360), hsv[..., 0])
    out = Image.fromarray(hsv, "HSV").convert("RGB").convert("RGBA")
    out.putalpha(rgba.getchannel("A"))
    return out


def import_stand_ins(raw: Path) -> None:
    for name, (source, box) in STAND_IN_ICONS.items():
        kind, _, where = source.partition(":")
        path = raw / f"{where}.png" if kind == "room" else ART / where
        if not path.exists():
            continue
        image = Image.open(path).convert("RGBA")
        if kind == "silhouette":
            arr = np.asarray(image).copy()
            arr[..., :3] = (58, 40, 72)  # a dusky purple shape
            image = Image.fromarray(arr, "RGBA")
            image = image.crop(image.getbbox())
        elif box is not None:
            image = image.crop(box)
        save(icon(image), f"items/{name}.png")
    # The Acropolis escort guards (and the squad's portrait) wear Hector's armour in red.
    hector = ART / "characters" / "hector" / "hector_idle.png"
    if hector.exists():
        save(_hue_shift(Image.open(hector), 190, 260, 2), "characters/escort_guard/escort_guard_idle.png")
    hector_face = ART / "portraits" / "hector" / "hector_neutral.png"
    if hector_face.exists():
        guard = _hue_shift(Image.open(hector_face), 190, 260, 2)
        save(guard, "portraits/escort_guard/escort_guard_neutral.png")
        save(guard, "portraits/guards/guards_neutral.png")
    # The talking Herma's portrait: its marble head, cut from the Agora painting, sky keyed out.
    agora = raw / "ch2_agora_square.png"
    if agora.exists():
        rgb = load_rgb(agora)[28:88, 225:270]
        r, g, b = (rgb[..., i].astype(int) for i in range(3))
        cool = b >= r  # sky and clouds; the marble is warm
        keep = np.zeros_like(cool)
        keep[max(_components(~cool, 1), key=lambda part: len(part[0]))] = True  # the bust only
        head = Image.fromarray(np.dstack([rgb, np.where(keep, 255, 0).astype(np.uint8)]), "RGBA")
        save(on_canvas(head, (64, 64), anchor="bottom"), "portraits/herma/herma_neutral.png")


def import_props(raw: Path) -> None:
    for name, room, kind, box, extra in PROPS:
        bg_path = ART / "backgrounds" / f"bg_{room}.png"
        if not bg_path.exists():
            continue
        bg = load_rgb(bg_path)
        if kind == "cover":
            pixels = _mirror_strip(bg, box, extra)
        elif kind == "sky":
            pixels = _sky(bg, box, extra)
        elif kind == "open_grate":
            pixels = _open_grate(bg, box)
        else:
            pixels = _stairs(bg, box)
        save(Image.fromarray(pixels, "RGB"), f"backgrounds/{name}.png")
    # Chapter 1: the mended chicken decoy, standing on the workshop's workbench.
    vase_path = ART / "backgrounds" / "mg_ch1_vase_reconstruction.png"
    if vase_path.exists():
        vase = Image.open(vase_path).convert("RGBA")
        save(shrink(vase, fit(vase, 26, 40)), "backgrounds/prop_ch1_workshop_decoy.png")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("raw", type=Path, help="folder of raw PNGs")
    parser.add_argument("--report", action="store_true", help="print every file written")
    args = parser.parse_args()
    raw = args.raw.resolve()
    import_backgrounds(raw)
    sizes = import_sprites(raw)
    import_portraits(raw)
    import_items(raw)
    import_close_ups(raw)
    import_flashbacks(raw)
    import_derived_icons(raw)
    import_ui(raw)
    import_minigames(raw)
    import_partners(raw)
    import_stand_ins(raw)
    import_props(raw)
    if args.report:
        print("\n".join(written))
        print(json.dumps({k: list(v) for k, v in sizes.items()}))
    print(f"{len(written)} files written into art/")
    return 0


if __name__ == "__main__":
    sys.exit(main())
