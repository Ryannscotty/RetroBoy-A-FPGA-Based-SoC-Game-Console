library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity hazard_unit_top is
port
(
-------------------- INPUTS -----------------------------------
    RS1_E           : IN STD_LOGIC_VECTOR(4 downto 0);
    RS2_E           : IN STD_LOGIC_VECTOR(4 downto 0);
    RD_M            : IN STD_LOGIC_VECTOR(4 downto 0);
    RegWrite_M      : IN STD_LOGIC;
    RD_WB           : IN STD_LOGIC_VECTOR(4 downto 0);
    RegWrite_WB     : IN STD_LOGIC;
-------------------- OUTPUTS ----------------------------------
    ForwardA_E      : OUT STD_LOGIC_VECTOR(1 downto 0);
    ForwardB_E      : OUT STD_LOGIC_VECTOR(1 downto 0)
);
end entity hazard_unit_top;




architecture rtl of hazard_unit_top is


begin


process(RS1_E,RS2_E,RD_M,RegWrite_M,RD_WB,RegWrite_WB)
begin

    if ( ((RS1_E = RD_M) AND RegWrite_M = '1') AND (RS1_E /= "00000")) then
        ForwardA_E <= "10";
    elsif ( ((RS1_E = RD_WB) AND RegWrite_WB = '1') AND (RS1_E /= "00000")) then
        ForwardA_E <= "01";
    else
        ForwardA_E <= "00";
    end if;

    if ( ((RS2_E = RD_M) AND RegWrite_M = '1') AND (RS2_E /= "00000")) then
        ForwardB_E <= "10";
    elsif ( ((RS2_E = RD_WB) AND RegWrite_WB = '1') AND (RS2_E /= "00000")) then
        ForwardB_E <= "01";
    else
        ForwardB_E <= "00";
    end if;

end process;






end architecture rtl;




