# 32-bit Vedic Multiplier — RTL-to-GDSII (Nangate45)

A lightweight, interview-ready portfolio repository for a **32-bit Vedic Multiplier** (Urdhva Tiryagbhyam Sutra) taken through an open-source **RTL-to-GDSII** ASIC implementation flow using **Icarus Verilog**, **Yosys**, **OpenSTA**, and **OpenROAD** on the **Nangate45** (45 nm) standard cell library.

> **Reference Credit:** Adapted and streamlined from [`b-shivraj/32Bit-Vedic-Multiplier`](https://github.com/b-shivraj/32Bit-Vedic-Multiplier). Heavy binaries (`.gds`, `.db`, `.odb`, `.spef`, `.vvp`, `.vcd`), third-party PDK files, abandoned Sky130HD runs, and duplicate copies have been removed to keep this repository clean, readable, and focused on the RTL, scripts, schematic, layout snapshots, and PPA reports.

---

## Architecture

The multiplier is purely **combinational** and built hierarchically bottom-up using the *Urdhva Tiryagbhyam* (vertically and crosswise) multiplication method:

```text
HA → FA → RCA4 → RCA8 → RCA16 → RCA32
vedic2x2 → vedic4x4 → vedic8x8 → vedic16x16 → vedic32x32
```

- Each `vedicNxN` instantiates four `vedic(N/2)x(N/2)` partial-product multipliers (`V1`–`V4`) and three Ripple Carry Adders (`A1`–`A3`) to combine partial products into a `2N`-bit product.
- *(Note: The adders in the RTL are hierarchical **Ripple Carry Adders (`RCA`)**. This long carry chain directly shapes the critical path seen in STA below.)*

---

## RTL-to-GDSII Flow Summary

| Stage | Tool | Input | Key Output in Repo |
| :--- | :--- | :--- | :--- |
| **1. Functional Verification** | Icarus Verilog / GTKWave | `rtl/*.v`, `tb/vedic32x32_tb.v` | `results/simulation/` (waveform & terminal output) |
| **2. Logic Synthesis** | Yosys `0.46+124` | `rtl/*.v`, `Nangate45_typ.lib` *(external)* | `results/synthesis/` (`netlist_vedic32.v`, schematic) |
| **3. Static Timing & Power (Pre-Route)** | OpenSTA | `netlist_vedic32.v`, `top.sdc` | `results/sta/` (max/min timing & power reports) |
| **4. Physical Design** | OpenROAD `v2.0-19290` | `netlist_vedic32.v`, `top.sdc`, Nangate45 *(external)* | `results/physical_design/` (`final_report.txt`, `route_drc.rpt`, layout images) |

Physical design steps executed in `scripts/flow.tcl`:
1. **Floorplanning** — `die_area`: `360 × 380 µm`, `core_area`: `{15 20 330 340}` µm, IO pin placement
2. **Physical Cells** — `454` endcaps and `229` tapcells inserted
3. **Power Distribution Network (PDN)** — `metal1` followpins, `metal4`, and `metal7` stripes
4. **Placement & Optimization** — global placement, `repair_design` (slew/cap/fanout/tie cells), detailed placement
5. **CTS** — invoked with a virtual clock (no sequential clock sinks present)
6. **Routing & Finishing** — global route, antenna check, detailed route, and filler insertion
7. **Parasitic Extraction & Signoff Reporting** — RC extraction (SPEF) followed by post-route timing, power, and area reports

---

## Key PPA Results

### Pre-Route OpenSTA (`constraints`: virtual `clk` = `10 ns`, `input_delay` = `3/2 ns`, `output_delay` = `2/1 ns`)

| Metric | Value |
| :--- | :--- |
| Max Path (`B[18]` → `Prod[63]`) | Arrival `4.99 ns`, Required `8.00 ns`, Slack **`+3.01 ns` (MET)** |
| Min Path (`A[0]` → `Prod[0]`) | Arrival `2.01 ns`, Required `-1.00 ns`, Slack **`+3.01 ns` (MET)** |
| Total Power | **`0.142 W`** (Internal `69.3%`, Switching `30.3%`, Leakage `0.4%`) |

### Post-Route OpenROAD (`constraints/top.sdc`: virtual `clk` = `10 ns`, `output_delay` = `1 ns`, SPEF RC)

| Metric | Value |
| :--- | :--- |
| Die Area | `360 × 380 µm` |
| Core Area (snapped) | `100,053 µm²` (`227` rows) |
| Placeable / Fixed Instances | `9,333` / `683` (`10,016` total at global placement) |
| Nets / Pins | `9,398` / `28,129` |
| Design Area (`report_design_area`) | **`14,429 µm²`** (`14%` utilization) |
| Setup Worst Slack (`B[18]` → `Prod[63]`) | Arrival `9.220 ns`, Required `9.000 ns`, Slack **`-0.220 ns` (VIOLATED)**, TNS `-0.386 ns` |
| Hold Worst Slack (`B[0]` → `Prod[0]`) | Arrival `2.104 ns`, Required `-1.000 ns`, Slack **`+3.104 ns` (MET)** |
| Detailed Route DRC (`route_drc.rpt`) | **`0` violations** |
| Antenna Violations (GRT & DRT) | **`0` net / `0` pin violations** |
| Total Power | **`0.141 W`** (Internal `61.3%`, Switching `38.5%`, Leakage `0.3%`) |

> **Why did slack flip from `+3.01 ns` to `-0.220 ns`?** Pre-route OpenSTA evaluates cell delays without real interconnect RC parasitics. After placement and routing, OpenROAD extracts SPEF wire RC parasitics, raising path arrival time from `4.99 ns` to `9.220 ns`. Post-route max-slew violations are also logged in `results/physical_design/final_report.txt` (worst slew `0.495 ns` vs. `0.199 ns` limit).

---

## Visual Results

| Synthesis Schematic | Power Delivery Network (PDN) |
| :---: | :---: |
| ![Synthesis Schematic](results/synthesis/schematic.png) | ![PDN](results/physical_design/pdn.png) |

| Global Placement | Final Routed Layout |
| :---: | :---: |
| ![Global Placement](results/physical_design/global_placement.png) | ![Final Layout](results/physical_design/final_layout.png) |

| GTKWave Simulation Waveform | Terminal Output (`vvp`) |
| :---: | :---: |
| ![GTKWave Waveform](results/simulation/gtkwave_waveform_1.png) | ![Terminal Output](results/simulation/terminal_output.png) |

---

## Repository Structure

```text
├── rtl/                        # Modular Verilog RTL (HA, FA, RCA4–32, vedic2x2–32x32)
├── tb/                         # Verilog testbench
├── constraints/                # Virtual clock SDC constraints (top.sdc)
├── scripts/                    # Yosys, OpenSTA, and OpenROAD Tcl flow scripts
└── results/
    ├── simulation/             # GTKWave waveform & terminal output screenshots
    ├── synthesis/              # Gate-level netlist & schematic
    ├── sta/                    # Pre-route timing and power reports
    └── physical_design/        # Final OpenROAD log, DRC report, and layout images
```

---

## Reproducing the Flow

The third-party **Nangate45** PDK files and generated `.gds` binary are intentionally excluded to keep the repo lightweight. To re-run synthesis, STA, or physical design locally:

1. Download the open-source **Nangate45** platform files (e.g., from [OpenROAD-flow-scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts)) and place the required files (`Nangate45_typ.lib`, `Nangate45_tech.lef`, `Nangate45_stdcell.lef`, `Nangate45.vars`, `Nangate45.pdn.tcl`, `Nangate45.tracks`, `Nangate45.rc`, `Nangate45.rcx_rules`) in `pdk/Nangate45/`.
2. Run from the repository root:

```bash
# 1. Functional Simulation
iverilog -o sim.vvp rtl/*.v tb/vedic32x32_tb.v && vvp sim.vvp

# 2. Logic Synthesis (Yosys)
yosys -s scripts/synth.tcl

# 3. Static Timing & Power Analysis (OpenSTA)
sta scripts/sta.tcl

# 4. Physical Design / RTL-to-GDS (OpenROAD)
openroad scripts/run_pd.tcl
```

---

## Known Limitations & Planned Improvements

1. **`RCA32.v` carry-chain bug (preserved to match generated netlist/reports):**
   In `rtl/RCA32.v`, `A2` connects `.cin(cin)` instead of `.cin(c1)`, dropping the carry between lower and upper 16-bit halves. The small testbench vectors did not trigger it. Fix: connect `.cin(c1)` and add self-checking corner-case/randomized tests (e.g., `32'hFFFF_FFFF`).
2. **Unconnected `overflow` port in testbench** and unconstrained `ground` input in `constraints/top.sdc`.
3. **Virtual clock constraint:** Because the design is combinational, `create_clock -name clk -period 10` is a virtual clock used only to constrain input-to-output paths.
4. **Timing & slew closure:** Post-route setup misses by `-0.220 ns` with max-slew violations along the RCA carry chain. Potential fixes: swap `RCA32` for a CLA/Kogge-Stone adder, pipeline the design, or tighten buffering / drive-strength sizing.
5. **Low utilization (`14%`):** The die/core area (`360 × 380 µm`) can be shrunk to reduce wirelength and silicon area once congestion is checked.
6. **Constraint mismatch:** Pre-route `results/sta/` reports were originally run with `output_delay -max 2`, whereas `constraints/top.sdc` (used for PD) sets `output_delay -max 1`.
