"""Erzeugt data1.txt (640 x 480 Graustufenpixel, eine Dezimalzahl je Zeile).

Aufruf:
    python img_to_data.py <bild.png|jpg> [data1.txt]   # beliebiges Bild
    python img_to_data.py --test [data1.txt]           # synthetisches Testbild
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 640, 480


def test_image():
    img = Image.new("L", (W, H), 30)
    d = ImageDraw.Draw(img)
    for x in range(W):                                   # Helligkeitsverlauf oben
        d.line([(x, 0), (x, 59)], fill=int(x * 255 / (W - 1)))
    d.rectangle([60, 100, 260, 300], fill=200)
    d.ellipse([320, 90, 560, 330], fill=120, outline=250, width=6)
    d.polygon([(100, 450), (250, 330), (400, 450)], fill=90)
    d.line([(420, 360), (620, 470)], fill=255, width=4)
    d.text((440, 400), "SOBEL VHDL", fill=255)
    rng = np.random.default_rng(1)
    a = np.asarray(img, dtype=np.int16) + rng.integers(-4, 5, (H, W))
    return np.clip(a, 0, 255).astype(np.uint8)


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        sys.exit(1)
    if args[0] == "--test":
        a = test_image()
    else:
        a = np.asarray(Image.open(args[0]).convert("L").resize((W, H)), dtype=np.uint8)
    out = args[1] if len(args) > 1 else "data1.txt"
    np.savetxt(out, a.reshape(-1), fmt="%d")
    Image.fromarray(a).save(out.rsplit(".", 1)[0] + "_input.png")
    print(f"{out}: {a.size} Pixel geschrieben")


if __name__ == "__main__":
    main()
