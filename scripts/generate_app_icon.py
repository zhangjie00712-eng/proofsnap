#!/usr/bin/env python3
"""Generate a clean 1024x1024 AppIcon.png for SnapAfter using only Python stdlib."""
import math
import pathlib
import struct
import zlib

WIDTH = 1024
HEIGHT = 1024

OUT = pathlib.Path("/Users/zhangjie/Desktop/anti/ProofSnap/ProofSnapApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else hi if v > hi else v


def blend(bg, fg, alpha: float):
    a = clamp(alpha)
    return (
        int(bg[0] * (1 - a) + fg[0] * a),
        int(bg[1] * (1 - a) + fg[1] * a),
        int(bg[2] * (1 - a) + fg[2] * a),
    )


def sd_round_box(px: float, py: float, cx: float, cy: float, hw: float, hh: float, r: float) -> float:
    qx = abs(px - cx) - hw + r
    qy = abs(py - cy) - hh + r
    return math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - r


def sd_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    pax, pay = px - ax, py - ay
    bax, bay = bx - ax, by - ay
    h = clamp((pax * bax + pay * bay) / (bax * bax + bay * bay))
    return math.hypot(pax - bax * h, pay - bay * h)


def write_png(path: pathlib.Path, width: int, height: int, rgb_rows: bytearray):
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack("!IIBBBBB", width, height, 8, 2, 0, 0, 0)
    compressed = zlib.compress(bytes(rgb_rows), level=6)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def main():
    raw = bytearray()
    for y in range(HEIGHT):
        raw.append(0)  # filter type 0
        ny = y / (HEIGHT - 1)
        for x in range(WIDTH):
            nx = x / (WIDTH - 1)
            # Subtle warm safety-orange gradient background
            r = int(234 * (1 - ny * 0.14) + 18 * (1 - nx) * 0.25)
            g = int(88 * (1 - ny * 0.22) + 28 * (1 - ny) * 0.35)
            b = int(12 + 12 * (1 - ny))
            col = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))

            # Split camera frame card (centered rounded rect)
            d_card = sd_round_box(x, y, 512, 512, 290, 250, 76)
            if d_card < 1.5:
                # Left half dark slate (BEFORE), right half crisp white (AFTER)
                inner = (15, 23, 42) if x < 512 else (248, 250, 252)
                col = blend(col, inner, clamp(1.0 - d_card / 1.5))

            # Center orange divider line
            if d_card < 0 and abs(x - 512) < 13:
                col = blend(col, (234, 88, 12), clamp((13 - abs(x - 512)) / 2.0))

            # Center circular lens/handle
            d_outer = math.hypot(x - 512, y - 512) - 118
            if d_outer < 1.5:
                col = blend(col, (255, 255, 255), clamp(1.0 - d_outer / 1.5))
            d_inner = math.hypot(x - 512, y - 512) - 92
            if d_inner < 1.5:
                col = blend(col, (22, 163, 74), clamp(1.0 - d_inner / 1.5))

            # Crisp checkmark inside green circle
            d_chk1 = sd_segment(x, y, 470, 516, 502, 548) - 17
            d_chk2 = sd_segment(x, y, 502, 548, 560, 480) - 17
            d_chk = min(d_chk1, d_chk2)
            if d_chk < 1.5:
                col = blend(col, (255, 255, 255), clamp(1.0 - d_chk / 1.5))

            raw.extend(col)

    write_png(OUT, WIDTH, HEIGHT, raw)
    print(f"Generated {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
