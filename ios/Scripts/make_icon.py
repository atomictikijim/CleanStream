#!/usr/bin/env python3
"""Draw the CleanStream app icon as a 1024x1024 RGB PNG.

The icon is a white cue ball with a camera lens and a red live dot on green
pool table felt. It uses only the Python standard library.
"""

import math
import struct
import zlib
from pathlib import Path

SIZE = 1024
CENTER = 512.0
BALL_R = 322.0
LENS_R = 196.0
INNER_R = 164.0
BLADES_R = 154.0
OPEN_R = 80.0
DOT_R = 40.0


def clamp(value, low=0.0, high=1.0):
    if value < low:
        return low
    if value > high:
        return high
    return value


def smooth(edge0, edge1, value):
    t = clamp((value - edge0) / (edge1 - edge0))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t


def color(value):
    value = value.lstrip("#")
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16))


def shade_along(value, stops):
    for index in range(len(stops) - 1):
        pos0, col0 = stops[index]
        pos1, col1 = stops[index + 1]
        if value <= pos1:
            t = clamp((value - pos0) / (pos1 - pos0))
            return tuple(mix(col0[i], col1[i], t) for i in range(3))
    return stops[-1][1]


def hexagon_radius(angle):
    """Distance from the lens center to a flat-top hexagon opening."""
    local = (angle + math.pi / 6) % (math.pi / 3) - math.pi / 6
    return OPEN_R * math.cos(math.pi / 6) / math.cos(local)


FELT = [
    (0.0, color("#2c9a5c")),
    (0.45, color("#1f7a49")),
    (1.0, color("#0b3b24")),
]
BALL_WHITE = (250, 250, 248)
LIVE_RED = color("#f0443e")
BARREL = [
    (0.0, color("#0a0f16")),
    (0.75, color("#121a25")),
    (1.0, color("#1d2837")),
]

# Light direction for the ball and red dot shading.
LX, LY, LZ = -0.52, -0.66, 0.54
LIGHT_LENGTH = math.sqrt(LX * LX + LY * LY + LZ * LZ)
LX, LY, LZ = LX / LIGHT_LENGTH, LY / LIGHT_LENGTH, LZ / LIGHT_LENGTH
HX, HY, HZ = LX, LY, LZ + 1.0
HALF_LENGTH = math.sqrt(HX * HX + HY * HY + HZ * HZ)


def render_rows():
    for y in range(SIZE):
        row = bytearray()
        for x in range(SIZE):
            px, py = x + 0.5, y + 0.5
            dx, dy = px - CENTER, py - CENTER
            dist = math.hypot(dx, dy)

            # Green felt with a soft center light and faint cloth weave.
            radius = clamp(math.hypot((px - 512) / 720.0, (py - 512) / 720.0))
            felt = shade_along(radius, FELT)
            weave = 1.0 + 0.012 * math.sin(x * 1.7) + 0.012 * math.sin(y * 1.7)
            r, g, b = felt[0] * weave, felt[1] * weave, felt[2] * weave

            # Soft drop shadow below and right of the ball.
            shadow_dist = math.hypot(px - (CENTER + 18), py - (CENTER + 34))
            shadow = 1.0 - 0.42 * smooth(BALL_R + 95, BALL_R - 55, shadow_dist)
            r, g, b = r * shadow, g * shadow, b * shadow

            if dist <= BALL_R + 1.0:
                # Glossy cue ball sphere.
                nx, ny = dx / BALL_R, dy / BALL_R
                nz = math.sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
                diffuse = max(0.0, nx * LX + ny * LY + nz * LZ)
                light = 0.68 + 0.36 * diffuse
                bounce = 0.05 * max(0.0, ny)
                r = BALL_WHITE[0] * (light + bounce * 0.3)
                g = BALL_WHITE[1] * (light + bounce * 0.8)
                b = BALL_WHITE[2] * (light + bounce * 0.5)
                specular = max(0.0, (nx * HX + ny * HY + nz * HZ) / HALF_LENGTH) ** 42
                r += 120 * specular
                g += 120 * specular
                b += 120 * specular
                rim = smooth(0.78, 1.0, math.hypot(nx, ny))
                r *= 1 - 0.10 * rim
                g *= 1 - 0.10 * rim
                b *= 1 - 0.10 * rim

            if dist <= LENS_R:
                angle = math.atan2(dy, dx)

                # Outer bezel of the lens.
                bezel_t = clamp((dist - INNER_R) / (LENS_R - INNER_R))
                bezel_light = 0.5 + 0.5 * math.cos(angle + 2.25)
                ring_mix = bezel_light * 0.8 + 0.2 * (1 - bezel_t)
                r = mix(22, 62, ring_mix)
                g = mix(29, 78, ring_mix)
                b = mix(41, 102, ring_mix)
                lip = smooth(LENS_R - 9, LENS_R - 3, dist)
                r = mix(r, 150, lip * 0.25)
                g = mix(g, 150, lip * 0.25)
                b = mix(b, 150, lip * 0.25)

                if dist <= INNER_R:
                    # Dark inner barrel.
                    r, g, b = shade_along(clamp(dist / INNER_R), BARREL)

                    if dist <= BLADES_R:
                        opening = hexagon_radius(angle)
                        if dist > opening:
                            # Six aperture blades with seams and edge highlights.
                            sector_f = (angle + math.pi) / (math.pi / 3)
                            sector = int(math.floor(sector_f)) % 6
                            fraction = sector_f - math.floor(sector_f)
                            base = 34 + 8 * math.sin(sector * 2.1 + 0.7)
                            grad = 1.0 - 0.38 * fraction
                            blade = clamp(dist / BLADES_R)
                            tone = (base + 34 * grad) * (0.72 + 0.42 * blade)
                            seam = smooth(0.035, 0.0, min(fraction, 1.0 - fraction))
                            r = mix(tone + 4, 10, seam)
                            g = mix(tone + 8, 13, seam)
                            b = mix(tone + 18, 19, seam)
                            edge = smooth(0.10, 0.03, fraction) * (1 - seam)
                            r += 38 * edge
                            g += 44 * edge
                            b += 56 * edge
                        else:
                            # Dark lens opening with a faint blue glow.
                            glow = clamp(1 - dist / max(opening, 1.0))
                            r = mix(8, 20, glow * 0.6)
                            g = mix(11, 27, glow * 0.6)
                            b = mix(18, 42, glow * 0.6)
                            edge_dist = opening - dist
                            if edge_dist < 9:
                                k = 1 - edge_dist / 9
                                r *= 1 - 0.45 * k
                                g *= 1 - 0.45 * k
                                b *= 1 - 0.45 * k

                    # Red live dot with a soft glow.
                    if dist <= DOT_R + 26:
                        if dist <= DOT_R:
                            nx, ny = dx / DOT_R, dy / DOT_R
                            nz = math.sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
                            diffuse = max(0.0, nx * LX + ny * LY + nz * LZ)
                            r = LIVE_RED[0] * (0.72 + 0.38 * diffuse)
                            g = LIVE_RED[1] * (0.72 + 0.38 * diffuse)
                            b = LIVE_RED[2] * (0.72 + 0.38 * diffuse)
                            specular = max(0.0, (nx * LX + ny * LY + nz * LZ + nz * 0.6) / 1.2) ** 24
                            r += 120 * specular
                            g += 110 * specular
                            b += 110 * specular
                            if dist > DOT_R - 6:
                                r, g, b = 255, 240, 238
                        else:
                            glow = (1 - smooth(0.0, 26.0, dist - DOT_R)) * 0.55
                            r = mix(r, 240, glow)
                            g = mix(g, 65, glow)
                            b = mix(b, 58, glow)

                if LENS_R - 1.0 < dist < LENS_R + 1.0:
                    # Blend the lens edge into the white ball.
                    k = smooth(LENS_R - 1.0, LENS_R + 1.0, dist)
                    r = mix(r, BALL_WHITE[0] * 0.9, k)
                    g = mix(g, BALL_WHITE[1] * 0.9, k)
                    b = mix(b, BALL_WHITE[2] * 0.9, k)

            row += bytes((int(clamp(r, 0, 255)), int(clamp(g, 0, 255)), int(clamp(b, 0, 255))))
        yield bytes(row)


def png_chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def main():
    raw = b"".join(b"\x00" + row for row in render_rows())
    png = b"\x89PNG\r\n\x1a\n"
    png += png_chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += png_chunk(b"sRGB", b"\x00")
    png += png_chunk(b"IDAT", zlib.compress(raw, 9))
    png += png_chunk(b"IEND", b"")

    output = (
        Path(__file__).resolve().parent.parent
        / "CleanStream/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(png)
    print(f"Wrote {output} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
