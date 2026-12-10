"""Wandelt result_img.txt (304964 Werte = 478 x 638) in ein PNG um.

Aufruf:  python result_to_img.py [result_img.txt] [result_img.png]
"""
import sys
import numpy as np
from PIL import Image

W, H = 638, 478
SKIP = 2   # die ersten zwei Werte sind Fuellwerte der Pipeline


def load(path):
    vals = []
    with open(path) as f:
        for line in f:
            s = line.strip()
            if s:
                vals.append(0 if s.lower() == "x" else int(s))
    return np.array(vals, dtype=np.int32)


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else "result_img.txt"
    dst = sys.argv[2] if len(sys.argv) > 2 else "result_img.png"
    v = load(src)[SKIP:]
    if v.size < W * H:
        v = np.pad(v, (0, W * H - v.size))
    Image.fromarray(v[: W * H].reshape(H, W).clip(0, 255).astype(np.uint8)).save(dst)
    print(f"{dst} geschrieben ({v.size} Werte gelesen)")


if __name__ == "__main__":
    main()
