import math
wheel_values = (34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24,
                16, 33, 1, 20, 14, 31, 9, 22, 18, 29,7, 28, 
                12, 35, 3, 26, 0, 32, 15, 19, 4, 21, 2, 25, 17)

for i in range(256):
    v = round((i) / 6.91891892)
    print(f"        9'd{i}: angle_to_num = 6'd{wheel_values[v % 37]};")