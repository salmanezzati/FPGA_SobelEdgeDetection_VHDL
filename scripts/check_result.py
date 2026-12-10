"""Vergleicht result_img.txt mit einem Sobel-Referenzmodell in Python.

Die Referenz bildet die Lesereihenfolge von mem_sobel nach (478 x 638
Fenster, zeilenweise) und rechnet |gx| + |gy|, gesaettigt auf 255.
Gemeldet werden die Anzahl abweichender Werte und ein eventueller
Versatz (Latenz) zwischen Hardware-Ausgabe und Referenz.

Aufruf:  python check_result.py data1.txt result_img.txt
"""
import sys
import numpy as np


def reference(pix):
    p = pix.reshape(480, 640).astype(np.int32)
    w = lambda dr, dc: p[dr:dr + 478, dc:dc + 638]
    gx = (w(0, 2) - w(0, 0)) + 2 * (w(1, 2) - w(1, 0)) + (w(2, 2) - w(2, 0))
    gy = (w(0, 0) - w(2, 0)) + 2 * (w(0, 1) - w(2, 1)) + (w(0, 2) - w(2, 2))
    return np.minimum(np.abs(gx) + np.abs(gy), 255).reshape(-1)


def load(path):
    out = []
    with open(path) as f:
        for line in f:
            s = line.strip()
            if s:
                out.append(-1 if s.lower() == "x" else int(s))
    return np.array(out)


def main():
    data = np.loadtxt(sys.argv[1], dtype=np.int32)
    res = load(sys.argv[2])
    ref = reference(data)
    print(f"Ergebniswerte: {res.size}, Referenzwerte: {ref.size}")
    best = None
    for lat in range(0, 5):
        n = min(ref.size, res.size - lat)
        diff = int(np.count_nonzero(res[lat:lat + n] != ref[:n]))
        print(f"  Versatz {lat}: {diff} Abweichungen von {n}")
        if best is None or diff < best[1]:
            best = (lat, diff, n)
    lat, diff, n = best
    print(f"Bester Versatz: {lat} Werte, {diff} Abweichungen von {n} verglichenen Werten")


if __name__ == "__main__":
    main()
