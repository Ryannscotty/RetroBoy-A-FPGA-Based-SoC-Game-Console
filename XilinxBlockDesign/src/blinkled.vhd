library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity testled is
port
(
    clk : in STD_LOGIC;
    led : out STD_LOGIC
);
end entity testled;

architecture rtl of testled is

-- 125 MHz clock: toggle every 125,000,000 cycles = once per second
constant maxcount : INTEGER := 125000000;
signal count   : integer range 0 to maxcount - 1 := 0;
signal led_ii  : STD_LOGIC := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if count = maxcount - 1 then
                count  <= 0;
                led_ii <= not led_ii;
            else
                count <= count + 1;
            end if;
        end if;
    end process;

led <= led_ii;

end architecture rtl;
