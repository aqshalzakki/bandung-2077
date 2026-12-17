"""Buat LUT grading kota 32^3 (material/grading_kota.png, 32 irisan horizontal: x = r + 32*b, y = g).

Warna dasar dikusamkan kecuali neon terang-jenuh, bayangan teal, highlight hangat tipis, kurva S lembut.
Jalankan dari akar proyek: python tools/buat_lut_grading.py  (butuh Pillow)
"""
from PIL import Image

N = 32


def ss(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


img = Image.new("RGB", (N * N, N))
px = img.load()
for bi in range(N):
    for gi in range(N):
        for ri in range(N):
            r, g, b = ri / (N - 1), gi / (N - 1), bi / (N - 1)
            L = 0.2126 * r + 0.7152 * g + 0.0722 * b
            mx = max(r, g, b)
            s = mx - min(r, g, b)
            k = ss(0.40, 0.80, s) * ss(0.35, 0.75, mx)  # neon dipertahankan
            d = 1 - 0.34 * (1 - k)
            r, g, b = [L + (c - L) * d for c in (r, g, b)]
            sh, hi = (1 - L) ** 2, L * L
            r += -0.012 * sh + 0.020 * hi
            g += 0.022 * sh + 0.006 * hi
            b += 0.028 * sh - 0.014 * hi
            out = []
            for c in (r, g, b):
                c = min(max(c, 0.0), 1.0)
                out.append(c + (c * c * (3 - 2 * c) - c) * 0.28)
            px[bi * N + ri, gi] = tuple(int(round(min(max(c, 0), 1) * 255)) for c in out)
img.save("material/grading_kota.png")
print("material/grading_kota.png")
