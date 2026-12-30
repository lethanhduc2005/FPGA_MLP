
# =========================================
# Arty A7-35T - 100 MHz system clock
# Board oscillator: 100 MHz, FPGA pin E3
# Top-level clock port: clk
# =========================================

set_property -dict { PACKAGE_PIN E3 IOSTANDARD LVCMOS33 } [get_ports { clk }]

create_clock -add \
    -name sys_clk_pin \
    -period 10.000 \
    -waveform {0 5} \
    [get_ports { clk }]
