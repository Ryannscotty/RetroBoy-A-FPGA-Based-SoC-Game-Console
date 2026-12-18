------------------------------------------------------------------------------
-- OSCH simulation mock (Lattice MachXO2 internal oscillator)
-- Stand-in for the real OSCH primitive so the DUV can be simulated without
-- the Lattice machxo2 library. Generates a free-running clock at NOM_FREQ MHz.
-- Do NOT use this file for synthesis; the real OSCH comes from Lattice.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
 
entity OSCH is
  generic (
    NOM_FREQ : string := "4.16"   -- MHz, same format as the Lattice primitive
  );
  port (
    STDBY    : in  std_logic;      -- '1' stops the oscillator
    OSC      : out std_logic;
    SEDSTDBY : out std_logic
  );
end entity OSCH;
 
architecture sim of OSCH is
  -- half period in ns, computed from the NOM_FREQ string
  constant HALF_PERIOD : time := (1000.0 / (2.0 * real'value(NOM_FREQ))) * 1 ns;
  signal clk : std_logic := '0';
begin
  process
  begin
    if STDBY = '1' then
      clk <= '0';
      wait until STDBY = '0';
    else
      wait for HALF_PERIOD;
      clk <= not clk;
    end if;
  end process;
 
  OSC      <= clk;
  SEDSTDBY <= STDBY;
end architecture sim;
 

