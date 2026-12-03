###############  125 MHZ ##################################
create_clock -period 8.000 -name sys_clk_pin -waveform {0.000 4.000} [get_ports clk]

set_property PACKAGE_PIN H16 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]

#########################################################################
set_property PACKAGE_PIN G17     [get_ports led]
set_property IOSTANDARD LVCMOS33 [get_ports led]



