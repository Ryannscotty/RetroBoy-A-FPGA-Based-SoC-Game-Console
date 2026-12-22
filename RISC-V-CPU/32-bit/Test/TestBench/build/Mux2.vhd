library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity mux2 is
port
(
    ALUSrc  : IN STD_LOGIC;
    RD2     : IN STD_LOGIC_VECTOR(31 downto 0);
    ImmExt  : IN STD_LOGIC_VECTOR(31 downto 0);
    SrcB    : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity mux2;

architecture RTL of mux2 is

begin

    SrcB <= RD2 when (ALUSrc = '0') else ImmExt;


end architecture RTL;
