-- Stand-in for Xilinx's unisim library so the design simulates outside Vivado.
-- A BUFG is just a clock buffer, so in simulation it is a wire.
library ieee; use ieee.std_logic_1164.all;
package vcomponents is
  component BUFG port (I : in std_logic; O : out std_logic); end component;
end package;

library ieee; use ieee.std_logic_1164.all;
entity BUFG is port (I : in std_logic; O : out std_logic); end entity;
architecture sim of BUFG is begin O <= I; end architecture;
