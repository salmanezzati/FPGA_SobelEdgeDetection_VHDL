# Sobel-Kantenerkennung in VHDL

VHDL-Umsetzung des Verilog-Projekts `FPGA_SobelEdgeDetection` (Ordner `hdl/`).

## Aufbau

| Datei | Entspricht | Funktion |
|---|---|---|
| `src/core_sobel.vhd` | `core_sobel.v` | Kombinatorischer Sobel-Kern, \|gx\| + \|gy\|, gesättigt auf 255 |
| `src/main_sobel.vhd` | `main_sobel.v` | 3x3-Fensterregister mit Bus-Handshake, Ausgabe des Kerns |
| `src/mem_sobel.vhd` | `mem_sobel.v` | Bildspeicher 640 x 480, liefert 478 x 638 Fenster zu je 72 Bit |
| `sim/testbench_sobel.vhd` | `testbench_sobel.v` | Liest `data1.txt`, schreibt `result_img.txt` |
| `sim/top.vhd` | `Top.v` | Simulations-Top |
| `scripts/create_project.tcl` | | Erzeugt das Vivado-Projekt unter `vivado/` |
| `scripts/img_to_data.py` | | Bild oder Testbild nach `data1.txt` |
| `scripts/result_to_img.py` | | `result_img.txt` nach PNG |
| `scripts/check_result.py` | | Vergleich mit einem Sobel-Referenzmodell in Python |

## Ablauf

```
python scripts/img_to_data.py --test data/data1.txt      # oder: <bild.png> data/data1.txt
vivado -mode batch -source scripts/create_project.tcl    # Projekt neu erzeugen
```

In Vivado: *Run Simulation > Run Behavioral Simulation*. Die Simulation hält nach
ca. 9,17 ms an. Das Ergebnis liegt in `vivado/sobel_vhdl.sim/sim_1/behav/xsim/result_img.txt`.

```
python scripts/result_to_img.py <result_img.txt> result_img.png
python scripts/check_result.py data/data1.txt <result_img.txt>
```

## Hinweise zur Umsetzung

- **Simulationsmodell, nicht synthesefähig.** Wie im Original reagieren alle Prozesse auf
  beide Taktflanken (`always @(edge clk)`), und der 300-KB-Speicher ist ein Verhaltensmodell.
  Für ein FPGA müsste auf eine Taktflanke, Block-RAM und Zeilenpuffer umgestellt werden.
- **Testbench:** Die drei `always`-Blöcke des Originals treiben dieselben Signale. In VHDL
  sind sie deshalb in einem Prozess in derselben Reihenfolge zusammengefasst.
- **Wettlauf im Original:** `main_sobel.v` setzt `bus_out` blockierend an derselben Flanke,
  an der die Testbench den Wert liest. Die VHDL-Testbench tastet eine Halbperiode später ab
  und liefert damit deterministisch dieselbe Ausgabe wie das Original in Vivado.
- **Simulationsende:** Das Original hat kein `$finish` und läuft endlos. Die VHDL-Testbench
  hält nach dem ersten Durchlauf an (Generic `STOP_AT_END`).
- **Ausgabe:** Die ersten zwei Werte in `result_img.txt` sind Füllwerte der Pipeline, ab dem
  dritten Wert folgen die 478 x 638 Sobel-Pixel. `result_to_img.py` überspringt die Füllwerte.

## Prüfung

Mit dem Testbild in `data/` (Vivado 2024.1, xsim):

- Alle 304962 vergleichbaren Ergebnispixel stimmen mit dem Python-Referenzmodell überein.
- Gegenüber dem Verilog-Original unterscheiden sich nur die ersten drei Zeilen der Ausgabe
  (Pipeline-Füllwerte; das Original liefert dort zusätzlich einen falschen ersten Pixel).
