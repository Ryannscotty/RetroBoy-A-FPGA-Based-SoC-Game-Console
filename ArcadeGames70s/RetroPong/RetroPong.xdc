## ====================================================================
## 1. CLOCK CONSTRAINTS
## ====================================================================
# Define the 100 MHz primary clock on physical pin W5 (Basys 3 Master Oscillator)
create_clock -period 10.000 -name sys_clk_pin -waveform {0.000 5.000} [get_ports CLKIN]

set_property PACKAGE_PIN W5 [get_ports CLKIN]
set_property IOSTANDARD LVCMOS33 [get_ports CLKIN]

# Generated 50 MHz clock from the internal divider register bit 0
create_generated_clock -name clk_50 -source [get_ports CLKIN] -divide_by 2 [get_pins screen/VGA/BUFG_50/O]
# Generated 25 MHz clock from the internal divider register bit 1
######################################################################
##### ============= inputs =================================##########
set_property PACKAGE_PIN U18 [get_ports BTN[0]]
set_property PACKAGE_PIN U17 [get_ports BTN[1]]
set_property PACKAGE_PIN T17 [get_ports BTN[2]]

set_property IOSTANDARD LVCMOS33 [get_ports BTN[0]]
set_property IOSTANDARD LVCMOS33 [get_ports BTN[1]]
set_property IOSTANDARD LVCMOS33 [get_ports BTN[2]]

#set_property PACKAGE_PIN R2 [get_ports Switches[0]]
#set_property PACKAGE_PIN T1 [get_ports Switches[1]]
#set_property PACKAGE_PIN U1 [get_ports Switches[2]]
#set_property IOSTANDARD LVCMOS33 [get_ports Switches[0]]
#set_property IOSTANDARD LVCMOS33 [get_ports Switches[1]]
#set_property IOSTANDARD LVCMOS33 [get_ports Switches[2]]
## ====================================================================
## 2. SYSTEM CONTROLS & OUTPUTS
## ====================================================================
# Active-high system reset button mapped to physical pin P17
set_property PACKAGE_PIN P19 [get_ports HSYNC]
set_property IOSTANDARD LVCMOS33 [get_ports HSYNC]

set_property PACKAGE_PIN R19 [get_ports VSYNC]
set_property IOSTANDARD LVCMOS33 [get_ports VSYNC]

## ====================================================================
## 3. MULTI-BIT BUS INPUTS (Example: 4-bit data bus)
## ====================================================================
# Mapping a 4-bit input bus to sequential or specific physical pins
set_property PACKAGE_PIN N19  [get_ports {BGR[0]}]
set_property PACKAGE_PIN D17 [get_ports {BGR[1]}]
set_property PACKAGE_PIN J18 [get_ports {BGR[2]}]
# You can apply the I/O standard to the entire bus at once using a wildcard
set_property IOSTANDARD LVCMOS33 [get_ports {BGR[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {BGR[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {BGR[2]}]
## ====================================================================
## 4. Test LED
## ====================================================================
# Status LED mapped to physical pin H17
#set_property PACKAGE_PIN U16 [get_ports status_led]
#set_property IOSTANDARD LVCMOS33 [get_ports status_led]

# Optional: Adjust drive strength or slew rate for high-speed signals if needed
# set_property DRIVE 12 [get_ports status_led]
# set_property SLEW FAST [get_ports status_led]


## ====================================================================
## 5. CONFIGURATION BANK VOLTAGE SELECTION (Best Practice)
## ====================================================================
# These properties prevent Vivado warnings about unconfigured voltage properties 
# on the configuration banks (Bank 0). Change based on your board's schematics.
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 33 [current_design]
# Specify output delay constraints for the LED relative to your defined clock
#set_output_delay -clock [get_clocks sys_clk_pin] -max 3.000 [get_ports status_led]
#set_output_delay -clock [get_clocks sys_clk_pin] -min 0.000 [get_ports status_led]
