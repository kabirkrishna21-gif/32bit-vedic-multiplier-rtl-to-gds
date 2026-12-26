# 32-bit Vedic Multiplier — RTL-to-GDSII (Nangate45)

A clean, modular **32-bit Vedic Multiplier** (Urdhva Tiryagbhyam Sutra) taken through an open-source **RTL-to-GDSII** ASIC implementation flow using **Icarus Verilog**, **Yosys**, **OpenSTA**, and **OpenROAD** on the **Nangate45** (45 nm) standard cell library.

> **Reference Credit:** Adapted and streamlined from [`b-shivraj/32Bit-Vedic-Multiplier`](https://github.com/b-shivraj/32Bit-Vedic-Multiplier). Redundant duplicates, unused PDK variants/SRAM macros, abandoned Sky130HD intermediate runs, generated `.vvp`/`.vcd` binaries, and bulky `.db`/`.odb`/`.spef` checkpoints were removed to keep this repository focused on the core RTL, flow scripts, schematic, final GDSII, and PPA reports.

---

## Architecture

The multiplier is purely **combinational** and built hierarchically bottom-up using the *Urdhva Tiryagbhyam* (vertically and crosswise) multiplication method:

```text
HA → FA → RCA4 → RCA8 → RCA16 → RCA32
vedic2x2 → vedic4x4 → vedic8x8 → vedic16x16 → vedic32x32
```

- Each `vedicNxN` instantiates four `vedic(N/2)x(N/2)` partial-product multipliers (`V1`–`V4`) and three Ripple Carry Adders (`A1`–`A3`) to combine partial products into a `2N`-bit output.
- *(Note: The adders implemented in the RTL are hierarchical **Ripple Carry Adders (`RCA`)**, not Carry Look-Ahead Adders. This directly drives the long carry-chain critical path seen in STA below.)*

---

## RTL-to-GDSII Flow

| Stage | Tool | Input | Key Output |
| :--- | :--- | :--- | :--- |
| **1. Functional Verification** | Icarus Verilog / GTKWave | `rtl/*.v`, `tb/vedic32x32_tb.v` | Waveforms & terminal logs (`results/simulation/`) |
| **2. Logic Synthesis** | Yosys `0.46+124` | `rtl/*.v`, `Nangate45_typ.lib` | Gate-level netlist & schematic (`results/synthesis/`) |
| **3. Static Timing & Power (Pre-Route)** | OpenSTA | `netlist_vedic32.v`, `top.sdc` | Timing & power reports (`results/sta/`) |
| **4. Physical Design** | OpenROAD `v2.0-19290` | `netlist_vedic32.v`, `top.sdc`, `pdk/Nangate45/` | Final GDSII, DRC & final report (`results/physical_design/`) |

OpenROAD physical design steps in `scripts/flow.tcl`:
1. Floorplanning (`die_area`: `360 × 380 µm`, `core_area`: `15, 20` to `330, 340 µm`) & IO pin placement
2. Endcap & tapcell insertion (`454` endcaps, `229` tapcells)
3. Power Distribution Network (PDN) generation (`metal1` followpins, `metal4`, `metal7`)
4. Global placement, design/slew/tie-cell repair, and detailed placement
5. CTS invocation (virtual clock — no sequential clock sinks present)
6. Global routing, antenna checking, detailed routing, and filler insertion
7. RC parasitic extraction & post-route timing, power, and area reporting

---

## Key Results Summary (PPA)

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
| Placeable Instances / Fixed | `9,333` / `683` (`10,016` total at global placement) |
| Nets / Pins | `9,398` / `28,129` |
| Design Area (`report_design_area`) | **`14,429 µm²`** (`14%` utilization) |
| Setup Worst Slack (`B[18]` → `Prod[63]`) | Arrival `9.220 ns`, Required `9.000 ns`, Slack **`-0.220 ns` (VIOLATED)**, TNS `-0.386 ns` |
| Hold Worst Slack (`B[0]` → `Prod[0]`) | Arrival `2.104 ns`, Required `-1.000 ns`, Slack **`+3.104 ns` (MET)** |
| Detailed Route DRC (`route_drc.rpt`) | **`0` violations** |
| Antenna Violations (GRT & DRT) | **`0` net / `0` pin violations** |
| Total Power | **`0.141 W`** (Internal `61.3%`, Switching `38.5%`, Leakage `0.3%`) |

*Note: Post-route timing includes extracted interconnect parasitics, which explains the jump from `4.99 ns` (zero-wireload OpenSTA) to `9.220 ns` arrival time. Post-route max-slew violations are also reported in `results/physical_design/final_report.txt` (worst slew `0.495 ns` vs. `0.199 ns` limit).*

---

## Visual Results

| Synthesis Schematic | Power Delivery Network (PDN) |
| :---: | :---: |
| ![Synthesis Schematic](results/synthesis/schematic.png) | ![PDN](results/physical_design/pdn.png) |

| Global Placement | Final Routed Layout |
| :---: | :---: |
| ![Global Placement](results/physical_design/global_placement.png) | ![Final Layout](results/physical_design/final_layout.png) |

| 8-bit Adder Close-up | Simulation Waveform |
| :---: | :---: |
| ![8-bit Adder Close-up](results/physical_design/8bit_adder_closeup.png) | ![GTKWave Waveform](results/simulation/gtkwave_waveform_1.png) |

---

## Repository Structure

```text
├── rtl/                        # Modular Verilog RTL (HA, FA, RCA4-32, vedic2x2-32x32)
├── tb/                         # Verilog testbench
├── constraints/                # Virtual clock SDC constraints (top.sdc)
├── scripts/                    # Yosys, OpenSTA, and OpenROAD Tcl scripts
├── pdk/Nangate45/              # Minimal Nangate45 tech/stdcell LEF, typ LIB, RC/PDN files
└── results/
    ├── simulation/             # GTKWave & terminal verification screenshots
    ├── synthesis/              # Gate-level netlist & schematic
    ├── sta/                    # Pre-route timing and power reports
    └── physical_design/        # Final GDSII, DRC report, full log, and layout snapshots
```

---

## How to Run

Run all commands from the repository root:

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

1. **`RCA32.v` carry-chain bug (preserved from reference to stay consistent with generated netlist/GDS):**
   In `rtl/RCA32.v`, `A2` connects `.cin(cin)` instead of `.cin(c1)`. Because the testbench uses small input values, the dropped inter-half carry was not caught in simulation. Fix: connect `.cin(c1)` and add corner-case / randomized self-checking test vectors (`32'hFFFF_FFFF`, carry-boundary values).
2. **Unconnected `overflow` port in testbench** and unconstrained `ground` input in `constraints/top.sdc`.
3. **Virtual clock constraint:** Since the design is purely combinational, `create_clock -name clk -period 10` acts only as a virtual clock for input-to-output path timing.
4. **Timing & slew closure:** Post-route setup misses by `-0.220 ns` with max-slew violations along the deep RCA carry chain. Potential fixes:
   - Replace `RCA32` with a faster adder topology (Carry Look-Ahead or Kogge-Stone).
   - Pipeline the multiplier stages to break the long combinational path.
   - Increase drive-strength buffering / tighten `repair_design` slew margin or relax target period.
5. **Low utilization (`14%`):** The die/core area (`360 × 380 µm`) can be tightened to reduce die area and wirelength once congestion is checked.
6. **Constraint consistency:** Pre-route `results/sta/` reports were originally run with `output_delay -max 2`, whereas `constraints/top.sdc` (used for PD) sets `output_delay -max 1`.
