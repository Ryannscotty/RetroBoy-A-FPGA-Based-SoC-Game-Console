library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity two_sec_timer is
    port 
    (
        CLKIN           : IN STD_LOGIC;
        RST             : IN STD_LOGIC;
        timer_start     : IN STD_LOGIC;
        refresh_rate    : IN STD_LOGIC;
        timer_up        : OUT STD_LOGIC
    );
end entity two_sec_timer;


architecture RTL of two_sec_timer is

signal timer_reg,timer_next     : UNSIGNED(6 downto 0) := (others => '0');

begin

    --- synchronizer ------
    process(CLKIN,RST)
    begin
        if RST = '1' then
            timer_reg <= (others => '0');
        elsif rising_edge(CLKIN) then 
            timer_reg <= timer_next;
        end if;
    end process;

    --- next state logic ----
    process(timer_start,refresh_rate,timer_reg)
    begin 
        if timer_start = '1' then 
            timer_next <= (others => '1');
        elsif (refresh_rate = '1' AND timer_reg /= 0) then 
            timer_next <= timer_reg - 1;
        else
            timer_next <= timer_reg;
        end if;
    end process;

    timer_up <= '1' when timer_reg = 0 else '0';

end architecture RTL;
