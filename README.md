# 32-bit Vedic Multiplier — RTL-to-GDSII (Nangate45)

A **32-bit Vedic Multiplier** (Urdhva Tiryagbhyam Sutra) implemented through an open-source **RTL-to-GDSII** flow using **Icarus Verilog**, **Yosys**, **OpenSTA**, and **OpenROAD** on the **Nangate45** (45 nm) standard cell library.

---

## Architecture

The design is purely **combinational**, built hierarchically bottom-up using *Urdhva Tiryagbhyam* multiplication:

```text
HA → FA → RCA4 → RCA8 → RCA16 → RCA32
vedic2x2 → vedic4x4 → vedic8x8 → vedic16x16 → vedic32x32
```

Each `vedicNxN` combines four `vedic(N/2)x(N/2)` multipliers (`V1`–`V4`) with three Ripple Carry Adders (`A1`–`A3`) to produce a `2N`-bit output.

---

## RTL-to-GDSII Flow

| Stage | Tool | Key Output |
| :--- | :--- | :--- |
| **1. Functional Verification** | Icarus Verilog / GTKWave | Waveform & terminal output (`results/simulation/`) |
| **2. Logic Synthesis** | Yosys `0.46+124` | Gate-level netlist & schematic (`results/synthesis/`) |
| **3. Static Timing & Power (Pre-Route)** | OpenSTA | Timing & power reports (`results/sta/`) |
| **4. Physical Design** | OpenROAD `v2.0-19290` | Final report, DRC & layout images (`results/physical_design/`) |

**Physical Design Steps (`scripts/flow.tcl`):**
- **Floorplanning** — defined die area (`360 × 380 µm`), core area, and IO pin placement.
- **Physical Cells** — inserted tapcells and endcaps.
- **PDN** — built power grid using `metal1`, `metal4`, and `metal7` stripes.
- **Placement & Optimization** — global placement, slew/cap/fanout repair, and detailed placement.
- **Routing & Finishing** — global routing, antenna check, detailed routing, and filler insertion.
- **RC Extraction & Reporting** — extracted SPEF parasitics and generated post-route timing, power, and area reports.

---

## Key PPA Results

### Pre-Route OpenSTA (`clk` = `10 ns` virtual, no wire RC)

| Metric | Value |
| :--- | :--- |
| Max Path (`B[18]` → `Prod[63]`) | Arrival `4.99 ns`, Slack **`+3.01 ns` (MET)** |
| Min Path (`A[0]` → `Prod[0]`) | Arrival `2.01 ns`, Slack **`+3.01 ns` (MET)** |
| Total Power | **`0.142 W`** (Internal `69.3%`, Switching `30.3%`, Leakage `0.4%`) |

### Post-Route OpenROAD (`clk` = `10 ns` virtual, with SPEF RC)

| Metric | Value |
| :--- | :--- |
| Design Area / Utilization | **`14,429 µm²`** (`14%`) |
| Setup Worst Slack (WNS / TNS) | **`-0.220 ns` (VIOLATED)** / `-0.386 ns` |
| Hold Worst Slack | **`+3.104 ns` (MET)** |
| DRC / Antenna Violations | **`0` / `0`** |
| Total Power | **`0.141 W`** (Internal `61.3%`, Switching `38.5%`, Leakage `0.3%`) |

*Pre-route OpenSTA ignores real wire capacitance; after routing, extracted RC parasitics push arrival time from `4.99 ns` to `9.220 ns` (and introduce max-slew violations).*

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

## Limitations & Improvements

**Limitations:**
1. **Purely combinational:** No flip-flops or real clock tree — uses a virtual `10 ns` clock only for input-to-output timing.
2. **Post-route timing & slew violations:** Misses setup by `-0.220 ns` (with max-slew violations) due to the long Ripple Carry Adder (`RCA`) path and extracted wire RC delays.

**Improvements:**
1. **Faster adder or pipelining:** Replace `RCA32` with a Carry Look-Ahead (CLA) / Kogge-Stone adder, or add pipeline registers to close setup timing and enable real CTS.
2. **Tighter floorplan & `RCA32` verification:** Shrink the die area from `14%` utilization to cut wirelength/area, and fix the `RCA32.v` inter-half carry connection (`.cin(c1)`) with corner-case tests.

---

*Reference: adapted from [`b-shivraj/32Bit-Vedic-Multiplier`](https://github.com/b-shivraj/32Bit-Vedic-Multiplier).*
