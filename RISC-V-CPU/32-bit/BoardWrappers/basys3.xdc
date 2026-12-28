## Basys3 constraints for basys3_wrapper (RetroBoy RV32I CPU)
## Pins from Digilent's Basys3 master XDC (Basys-3-Master.xdc). Part: xc7a35tcpg236-1

## ---------------------------------------------------------------------------
## 100 MHz board oscillator -> CLKIN
## ---------------------------------------------------------------------------
set_property -dict { PACKAGE_PIN W5   IOSTANDARD LVCMOS33 } [get_ports CLKIN]
create_clock -name sys_clk_pin -period 10.000 -waveform {0 5} [get_ports CLKIN]

## CPU clock: mhz_1_div toggles every 50 CLKIN cycles (100 MHz / 100 = 1 MHz).
## It is made by a flip-flop, so Vivado must be told it is a clock derived from CLKIN.
## If the divider register is renamed, change mhz_1_div_reg here to match.
create_generated_clock -name cpu_clk_1mhz -source [get_ports CLKIN] -divide_by 100 [get_pins mhz_50_div_reg/Q]

## ---------------------------------------------------------------------------
## Reset: centre button BTNC (active high, the wrapper synchronises it to CLKIN)
## ---------------------------------------------------------------------------
set_property -dict { PACKAGE_PIN U18  IOSTANDARD LVCMOS33 } [get_ports RESET]
## A push button has no timing relationship to the clock; the two-flip-flop
## synchroniser in the wrapper handles it, so its input path is not timed.
set_false_path -from [get_ports RESET]

## ---------------------------------------------------------------------------
## Test LEDs: TESTLED(0..2) -> LD0..LD2
## ---------------------------------------------------------------------------
set_property -dict { PACKAGE_PIN U16  IOSTANDARD LVCMOS33 } [get_ports {TESTLED[0]}]
set_property -dict { PACKAGE_PIN E19  IOSTANDARD LVCMOS33 } [get_ports {TESTLED[1]}]
set_property -dict { PACKAGE_PIN U19  IOSTANDARD LVCMOS33 } [get_ports {TESTLED[2]}]
## LEDs are for people to look at, so their output timing does not matter.
set_false_path -to [get_ports {TESTLED[*]}]

## ---------------------------------------------------------------------------
## Configuration (from the Basys3 master XDC)
## ---------------------------------------------------------------------------
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 33 [current_design]
set_property CONFIG_MODE SPIx4 [current_design]
