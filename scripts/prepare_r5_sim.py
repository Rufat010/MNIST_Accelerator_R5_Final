#!/usr/bin/env python3
from pathlib import Path
import re
ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "sources_1/new"
SIM = ROOT / "sim_1/r5"
source = (SRC / "top.vhd").read_text()
source = source.replace("use IEEE.NUMERIC_STD.ALL;", "use IEEE.NUMERIC_STD.ALL;\nuse work.r5_golden_pkg.all;", 1)
# Keep entity and functional logic unchanged; add only an observing process.
assert source.count("end structural;") == 1
source = source.replace("end structural;", (SIM / "r5_monitor.vhd.inc").read_text() + "\nend structural;")
(SIM / "top_r5_sim.vhd").write_text("-- SIMULATION ONLY: original top plus R5 monitor. Do not synthesize.\n" + source)
db = (SRC / "db_fsm.vhd").read_text()
assert db.count("constant N : integer := 20;") == 1
(SIM / "db_fsm_fast.vhd").write_text("-- SIMULATION ONLY: shorter debounce counter, same FSM. Do not synthesize.\n" + db.replace("constant N : integer := 20;", "constant N : integer := 3;"))
