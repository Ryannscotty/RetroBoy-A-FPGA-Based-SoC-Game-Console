library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity one_sec_timer is
    port 
    (
        CLKIN           : IN STD_LOGIC;
        RST             : IN STD_LOGIC;
        timer_start     : IN STD_LOGIC;
        refresh_rate    : IN STD_LOGIC;
        busy            : OUT STD_LOGIC;    -- '1' while counting down (drives the HIT! message)
        timer_up        : OUT STD_LOGIC     -- one-clock pulse when the count finishes
    );
end entity one_sec_timer;


architecture RTL of one_sec_timer is

signal timer_reg,timer_next     : UNSIGNED(5 downto 0) := (others => '0');

begin

    
stateprocess: process(CLKIN,RST)
                begin
                    if RST = '1' then
                        timer_reg <= (others => '0');
                    elsif rising_edge(CLKIN) then 
                        timer_reg <= timer_next;
                    end if;
                end process;

    --- next state logic ----
nextstatelogic: process(timer_start,refresh_rate,timer_reg)
                begin 
                    if timer_start = '1' then 
                        timer_next <= TO_UNSIGNED(60,6);
                    elsif (refresh_rate = '1' AND timer_reg /= 0) then 
                        timer_next <= timer_reg - 1;
                    else
                        timer_next <= timer_reg;
                    end if;
                end process;

   timer_up <= '1' when (timer_reg = 1 and refresh_rate = '1' and timer_start = '0') else '0';
   busy     <= '1' when timer_reg /= 0 else '0';

end architecture RTL;
