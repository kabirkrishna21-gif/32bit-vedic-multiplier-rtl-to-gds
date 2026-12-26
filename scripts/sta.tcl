# OpenSTA Static Timing and Power Analysis Script
# Run from repository root: sta scripts/sta.tcl

read_liberty pdk/Nangate45/Nangate45_typ.lib
read_verilog results/synthesis/netlist_vedic32.v
link_design vedic32x32
read_sdc constraints/top.sdc

report_checks -path_delay max -format full
report_checks -path_delay min -format full
report_power
