#!/usr/bin/env python3
"""Independent integer reference for the exact project ROMs; no dependencies."""
from pathlib import Path
import csv
ROOT = Path(__file__).resolve().parents[1]
ROM = ROOT / "sources_1" / "imports"
OUT = ROOT / "golden"
NUM_IMAGES = 16

def signed_hex(path, bits, count):
    values = [int(s, 16) for s in path.read_text().splitlines()]
    assert len(values) == count and all(0 <= x < (1 << bits) for x in values), path
    return [x - (1 << bits) if x & (1 << (bits - 1)) else x for x in values]

def main():
    w1 = signed_hex(ROM / "fpga_export/w1.mem", 8, 64*784)
    b1 = signed_hex(ROM / "fpga_export/b1.mem", 32, 64)
    w2 = signed_hex(ROM / "fpga_export/w2.mem", 8, 10*64)
    b2 = signed_hex(ROM / "fpga_export/b2.mem", 32, 10)
    images = (ROM / "sim_data/images_784.mem").read_text().splitlines()
    labels = [int(s) for s in (ROM / "sim_data/labels.mem").read_text().splitlines()]
    assert len(images) == len(labels) == 256
    assert all(len(s) == 784 and set(s) <= {"0", "1"} for s in images)
    results = []
    for i, line in enumerate(images[:NUM_IMAGES]):
        # VHDL img(783 downto 0): rightmost text bit is pixel zero.
        pixels = [int(c) for c in reversed(line)]
        h = [max(0, b1[j] + sum(w1[784*j+p]*pixels[p] for p in range(784))) for j in range(64)]
        z = [b2[k] + sum(w2[64*k+j]*h[j] for j in range(64)) for k in range(10)]
        pred = max(range(10), key=z.__getitem__)  # first maximum wins ties
        results.append((h, z, pred))
    OUT.mkdir(exist_ok=True)
    with (OUT / "golden.csv").open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["image_index", "label", "prediction"] + [f"logit_{k}" for k in range(10)])
        for i, (_, z, pred) in enumerate(results):
            writer.writerow([i, labels[i], pred, *z])
    for name, values in [("golden_img0_hidden.mem", results[0][0]), ("golden_img0_logits.mem", results[0][1])]:
        (OUT / name).write_text("".join(f"{v & 0xffffffff:08x}\n" for v in values))
    def vals(xs):
        return ",\n        ".join(", ".join(str(v) for v in xs[i:i+8]) for i in range(0, len(xs), 8))
    (ROOT / "sim_1/r5/r5_golden_pkg.vhd").write_text(
        "-- Generated from the original ROMs by scripts/generate_r5_golden.py.\n"
        "package r5_golden_pkg is\n"
        "    type int_vector is array (natural range <>) of integer;\n"
        f"    constant GOLD_H : int_vector(0 to 63) := (\n        {vals(results[0][0])}\n    );\n"
        f"    constant GOLD_Z : int_vector(0 to 9) := (\n        {vals(results[0][1])}\n    );\n"
        f"    constant GOLD_PRED : int_vector(0 to 15) := (\n        {vals([r[2] for r in results])}\n    );\n"
        "end package;\n")
    print("Golden predictions:", [r[2] for r in results])
    print("Golden vs labels:", sum(r[2] == labels[i] for i,r in enumerate(results)), "/", NUM_IMAGES)
    print("Image 0 logits:", results[0][1])

if __name__ == "__main__":
    main()
