library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mux1 is
port
(
-------- INPUT From EXECUTE PIPELINE -------
    PCSrc       : IN STD_LOGIC;
-------- DATAPATH INPUTS --------
    PCTarget    : IN STD_LOGIC_VECTOR(31 downto 0);
    PCPlus4     : IN STD_LOGIC_VECTOR(31 downto 0);
-------- OUTPUT TO INSTRUCTION MEMORY BLOCK -------
    PCNext      : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity mux1;

architecture RTL of mux1 is

begin 

    PCNext <= PCTarget when (PCSrc = '1') else PCPlus4;



end architecture RTL;
