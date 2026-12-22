library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity hazard_unit_top is
port
(
-------------------- INPUTS -----------------------------------
    ResultSrcE      : IN STD_LOGIC;
    RS1_D           : IN STD_LOGIC_VECTOR(4 downto 0);
    RS2_D           : IN STD_LOGIC_VECTOR(4 downto 0);
    RS1_E           : IN STD_LOGIC_VECTOR(4 downto 0);
    RS2_E           : IN STD_LOGIC_VECTOR(4 downto 0);
    RD_E            : IN STD_LOGIC_VECTOR(4 downto 0);
    RD_M            : IN STD_LOGIC_VECTOR(4 downto 0);
    RegWrite_M      : IN STD_LOGIC;
    RD_WB           : IN STD_LOGIC_VECTOR(4 downto 0);
    RegWrite_WB     : IN STD_LOGIC;
    PCSrc           : IN STD_LOGIC;
-------------------- OUTPUTS ----------------------------------
    ForwardA_E      : OUT STD_LOGIC_VECTOR(1 downto 0);
    ForwardB_E      : OUT STD_LOGIC_VECTOR(1 downto 0);
    STALL_F_OUT     : OUT STD_LOGIC;
    STALL_D_OUT     : OUT STD_LOGIC;
    FLUSH_D_OUT     : OUT STD_LOGIC;
    FLUSH_E_OUT     : OUT STD_LOGIC
);
end entity hazard_unit_top;




architecture rtl of hazard_unit_top is

signal lwStall  : STD_LOGIC;

begin

------------------------ FORWARDING CONTROL --------------------------------------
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

----------------------- STALL CONTROL ---------------------------------------------

lwStall <= '1' when ResultSrcE = '1' AND ((RS1_D = RD_E) OR (RS2_D = RD_E)) else '0';


STALL_F_OUT <= lwStall;

STALL_D_OUT <= lwStall;

FLUSH_D_OUT <= PCSrc;

FLUSH_E_OUT <= lwStall OR PCSrc;







end architecture rtl;

