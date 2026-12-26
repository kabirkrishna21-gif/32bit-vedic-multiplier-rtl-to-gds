# OpenROAD RTL-to-GDS Entry Script (Nangate45)
# Run from repository root: openroad scripts/run_pd.tcl

source "scripts/helpers.tcl"
source "scripts/flow_helpers.tcl"
source "pdk/Nangate45/Nangate45.vars"

set design "Vedic_32x32"
set top_module "vedic32x32"
set synth_verilog "results/synthesis/netlist_vedic32.v"
set sdc_file "constraints/top.sdc"

set die_area  {0 0 360 380}
set core_area {15 20 330 340}

source -echo "scripts/flow.tcl"
