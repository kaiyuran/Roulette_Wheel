"""Render a European roulette wheel as a 24-bit BMP at native VGA resolution.

Colours are chosen on the 3-bit-per-channel grid used by bmp_to_mif (level = v // 32),
so 9-bit quantization is lossless. No anti-aliasing: every pixel is a flat palette colour.
"""
import math
import sys
from PIL import Image


def lvl(r, g, b):
    # centre of each 32-wide bin -> exact 3-bit level after conversion
    return (r * 32 + 16, g * 32 + 16, b * 32 + 16)


FELT = lvl(0, 3, 1)
RIM = lvl(4, 2, 0)
RIM_DARK = lvl(2, 1, 0)
GOLD = lvl(7, 6, 1)
RED = lvl(6, 0, 0)
BLACK = lvl(0, 0, 0)
GREEN = lvl(0, 5, 0)
WHITE = lvl(7, 7, 7)
CONE = lvl(3, 1, 0)

ORDER = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5,
         24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
REDS = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}

# 3x5 pixel font
FONT = {
    "0": ["111", "101", "101", "101", "111"],
    "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"],
    "3": ["111", "001", "111", "001", "111"],
    "4": ["101", "101", "111", "001", "001"],
    "5": ["111", "100", "111", "001", "111"],
    "6": ["111", "100", "111", "101", "111"],
    "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"],
    "9": ["111", "101", "111", "001", "111"],
}


def render(W, H, scale):
    img = Image.new("RGB", (W, H), FELT)
    px = img.load()
    cx, cy = W / 2 - 0.5, H / 2 - 0.5
    R = (min(W, H) / 2 - 2)            # outer radius
    r_rim_in = R - 8 * scale
    r_num_in = r_rim_in - 22 * scale    # number ring
    r_hub = 14 * scale
    n = len(ORDER)
    step = 2 * math.pi / n

    for y in range(H):
        for x in range(W):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d > R:
                continue
            # angle clockwise from 12 o'clock, pocket 0 centred at top
            a = (math.atan2(dx, -dy) + step / 2) % (2 * math.pi)
            k = int(a / step)
            edge = min(a - k * step, (k + 1) * step - a) * d  # px to nearest divider
            if d > r_rim_in:
                c = GOLD if d < r_rim_in + 1 * scale else (RIM_DARK if d > R - 1.5 else RIM)
            elif d > r_num_in:
                num = ORDER[k]
                c = GREEN if num == 0 else (RED if num in REDS else BLACK)
                if edge < 0.6 * scale:
                    c = GOLD
            elif d > r_num_in - 1 * scale:
                c = GOLD
            elif d > r_hub:
                c = CONE
            else:
                c = GOLD
                if abs(dx) < 1 * scale or abs(dy) < 1 * scale:
                    c = RIM
            px[x, y] = c

    # upright numbers, centred in each pocket
    r_txt = (r_num_in + r_rim_in) / 2
    for k, num in enumerate(ORDER):
        a = k * step
        tx = cx + r_txt * math.sin(a)
        ty = cy - r_txt * math.cos(a)
        s = str(num)
        gw = 3 * scale
        tw = len(s) * gw + (len(s) - 1) * scale
        th = 5 * scale
        x0 = round(tx - tw / 2 + 0.5)
        y0 = round(ty - th / 2 + 0.5)
        for i, ch in enumerate(s):
            for row, bits in enumerate(FONT[ch]):
                for col, b in enumerate(bits):
                    if b == "1":
                        for sy in range(scale):
                            for sx in range(scale):
                                px[x0 + i * (gw + scale) + col * scale + sx,
                                   y0 + row * scale + sy] = WHITE
    return img


if __name__ == "__main__":
    W, H, scale = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
    img = render(W, H, scale)
    img.save(f"roulette_{W}_{H}.bmp")
    img.resize((W * (1280 // W), H * (1280 // W)), Image.NEAREST).save(f"preview_{W}_{H}.png")
