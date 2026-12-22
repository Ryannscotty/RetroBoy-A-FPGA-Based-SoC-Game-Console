library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

------------------------------------------------------   PROGRAM COUNTER PLUS 4 -------------------------------------------------------------------------------
entity adder1 is
port
(
    PC      : IN STD_LOGIC_VECTOR(31 downto 0);
    PC_NEXT : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity adder1;

architecture RTL of adder1 is

begin

    PC_NEXT <= STD_LOGIC_VECTOR(UNSIGNED(PC) + TO_UNSIGNED(4,32));

end architecture RTL;
