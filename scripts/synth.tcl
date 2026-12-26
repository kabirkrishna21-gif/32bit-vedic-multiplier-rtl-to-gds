# Yosys Logic Synthesis Script for 32-bit Vedic Multiplier
# Run from repository root: yosys -s scripts/synth.tcl

read_verilog rtl/HA.v rtl/FA.v rtl/RCA4.v rtl/RCA8.v rtl/RCA16.v rtl/RCA32.v \
             rtl/vedic2x2.v rtl/vedic4x4.v rtl/vedic8x8.v rtl/vedic16x16.v rtl/vedic32x32.v

hierarchy -top vedic32x32

proc
clean
opt
share -aggressive

techmap
dfflibmap -liberty pdk/Nangate45/Nangate45_typ.lib
abc -liberty pdk/Nangate45/Nangate45_typ.lib
clean

stat -liberty pdk/Nangate45/Nangate45_typ.lib
write_verilog -noattr -noexpr -nohex -nodec results/synthesis/netlist_vedic32.v
