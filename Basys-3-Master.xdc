## Clock signal
set_property -dict { PACKAGE_PIN W5   IOSTANDARD LVCMOS33 } [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]


## LEDs: traffic lights and waiting indicators (LED 0-7)
set_property -dict { PACKAGE_PIN U16 IOSTANDARD LVCMOS33 } [get_ports {blue_green}]
set_property -dict { PACKAGE_PIN E19 IOSTANDARD LVCMOS33 } [get_ports {blue_yellow}]
set_property -dict { PACKAGE_PIN U19 IOSTANDARD LVCMOS33 } [get_ports {blue_red}]
set_property -dict { PACKAGE_PIN V19 IOSTANDARD LVCMOS33 } [get_ports {purple_green}]
set_property -dict { PACKAGE_PIN W18 IOSTANDARD LVCMOS33 } [get_ports {purple_yellow}]
set_property -dict { PACKAGE_PIN U15 IOSTANDARD LVCMOS33 } [get_ports {purple_red}]
set_property -dict { PACKAGE_PIN U14 IOSTANDARD LVCMOS33 } [get_ports {blue_waiting}]
set_property -dict { PACKAGE_PIN V14 IOSTANDARD LVCMOS33 } [get_ports {purple_waiting}]


## 7-Segment Display: used for FPGA timer
set_property -dict { PACKAGE_PIN W7   IOSTANDARD LVCMOS33 } [get_ports {seg[0]}]
set_property -dict { PACKAGE_PIN W6   IOSTANDARD LVCMOS33 } [get_ports {seg[1]}]
set_property -dict { PACKAGE_PIN U8   IOSTANDARD LVCMOS33 } [get_ports {seg[2]}]
set_property -dict { PACKAGE_PIN V8   IOSTANDARD LVCMOS33 } [get_ports {seg[3]}]
set_property -dict { PACKAGE_PIN U5   IOSTANDARD LVCMOS33 } [get_ports {seg[4]}]
set_property -dict { PACKAGE_PIN V5   IOSTANDARD LVCMOS33 } [get_ports {seg[5]}]
set_property -dict { PACKAGE_PIN U7   IOSTANDARD LVCMOS33 } [get_ports {seg[6]}]

set_property -dict { PACKAGE_PIN V7   IOSTANDARD LVCMOS33 } [get_ports dp]

set_property -dict { PACKAGE_PIN U2   IOSTANDARD LVCMOS33 } [get_ports {an[0]}]
set_property -dict { PACKAGE_PIN U4   IOSTANDARD LVCMOS33 } [get_ports {an[1]}]
set_property -dict { PACKAGE_PIN V4   IOSTANDARD LVCMOS33 } [get_ports {an[2]}]
set_property -dict { PACKAGE_PIN W4   IOSTANDARD LVCMOS33 } [get_ports {an[3]}]


##Buttons
## Buttons: reset
set_property -dict { PACKAGE_PIN U18 IOSTANDARD LVCMOS33 } [get_ports {reset}]


##Pmod Header JA: Purple Street LEDs (bottom row) and Blue North sensor (top row)
set_property -dict { PACKAGE_PIN J1 IOSTANDARD LVCMOS33 } [get_ports {blue_sensor_north}];         # Sch name = JA1
set_property -dict { PACKAGE_PIN H1 IOSTANDARD LVCMOS33 } [get_ports {purple_red_external}];       # Sch name = JA7
set_property -dict { PACKAGE_PIN K2 IOSTANDARD LVCMOS33 } [get_ports {purple_yellow_external}];    # Sch name = JA8
set_property -dict { PACKAGE_PIN H2 IOSTANDARD LVCMOS33 } [get_ports {purple_green_external}];     # Sch name = JA9
set_property -dict { PACKAGE_PIN G3 IOSTANDARD LVCMOS33 } [get_ports {purple_waiting_external}];   # Sch name = JA10

##Pmod Header JB: Blue South sensor (top row)
set_property -dict { PACKAGE_PIN A14 IOSTANDARD LVCMOS33 } [get_ports {blue_sensor_south}];        # Sch name = JB1

##Pmod Header JC: Purple East sensor (top row)
set_property -dict { PACKAGE_PIN K17 IOSTANDARD LVCMOS33 } [get_ports {purple_sensor_east}];       # Sch name = JC1

##Pmod Header JXADC: Blue Street LEDs (bottom row) and Purple West sensor (top row)
set_property -dict { PACKAGE_PIN J3 IOSTANDARD LVCMOS33 } [get_ports {purple_sensor_west}];        # Sch name = XA1_P or JXADC1
set_property -dict { PACKAGE_PIN K3 IOSTANDARD LVCMOS33 } [get_ports {blue_red_external}];         # Sch name = XA1_N or JXADC7
set_property -dict { PACKAGE_PIN M3 IOSTANDARD LVCMOS33 } [get_ports {blue_yellow_external}];      # Sch name = XA2_N or JXADC8
set_property -dict { PACKAGE_PIN M1 IOSTANDARD LVCMOS33 } [get_ports {blue_green_external}];       # Sch name = XA3_N or JXADC9
set_property -dict { PACKAGE_PIN N1 IOSTANDARD LVCMOS33 } [get_ports {blue_waiting_external}];     # Sch name = XA4_N or JXADC10


##VGA Connector: not used
##USB-RS232 Interface: not used
##USB HID (PS/2): not used
##Quad SPI Flash: not used


## Configuration options, can be used for all designs
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]

## SPI configuration mode options for QSPI boot, can be used for all designs
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 33 [current_design]
set_property CONFIG_MODE SPIx4 [current_design]
