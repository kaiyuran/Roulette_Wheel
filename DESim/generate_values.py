import math
for i in range(256):
    v = round(256 * math.sin(2 * math.pi * i / 256))
    print(f"        6'd{i}: sin_lut = {'-' if v < 0 else ''}10'sd{abs(v)};")