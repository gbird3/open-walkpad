#!/usr/bin/env python3
"""Draw the Ledger DMG background with the system Python and Pillow if present, else a solid PNG."""

import struct
import zlib
from pathlib import Path

WIDTH = 660
HEIGHT = 400
BG = (0xEF, 0xEB, 0xE2)
INK = (0x21, 0x1F, 0x1B)
MUTED = (0x57, 0x52, 0x49)


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def write_png(path: Path, pixels: list[tuple[int, int, int]]) -> None:
    raw = bytearray()
    for y in range(HEIGHT):
        raw.append(0)
        for x in range(WIDTH):
            raw.extend(pixels[y * WIDTH + x])
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def draw() -> list[tuple[int, int, int]]:
    pixels = [BG] * (WIDTH * HEIGHT)
    # Soft band behind the two icons.
    for y in range(150, 310):
        for x in range(40, 620):
            pixels[y * WIDTH + x] = (0xF7, 0xF5, 0xEF)
    # Arrow from the app toward Applications.
    for x in range(250, 410):
        for y in range(214, 222):
            pixels[y * WIDTH + x] = INK
    for i in range(18):
        for y in range(200 + i, 236 - i):
            pixels[y * WIDTH + (410 + i)] = INK
    return pixels


def main() -> None:
    out = Path(__file__).resolve().parent.parent / ".build" / "dmg-background.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError:
        write_png(out, draw())
        return

    image = Image.new("RGB", (WIDTH, HEIGHT), BG)
    draw_ctx = ImageDraw.Draw(image)
    draw_ctx.rounded_rectangle((36, 148, 624, 312), radius=22, fill=(0xF7, 0xF5, 0xEF))
    try:
        title = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 28)
        body = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 15)
    except OSError:
        title = ImageFont.load_default()
        body = title
    draw_ctx.text((WIDTH // 2, 48), "Open Walkpad", fill=INK, font=title, anchor="mm")
    draw_ctx.text((WIDTH // 2, 86), "Drag the app onto Applications", fill=MUTED, font=body, anchor="mm")
    draw_ctx.line((268, 228, 392, 228), fill=INK, width=4)
    draw_ctx.polygon([(392, 216), (418, 228), (392, 240)], fill=INK)
    image.save(out)


if __name__ == "__main__":
    main()
