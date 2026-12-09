library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity btn_sync is
port
(
    CLKIN       : IN STD_LOGIC;
    BTN         : IN STD_LOGIC_VECTOR(1 downto 0);
    LeftButton  : OUT STD_LOGIC;
    RightButton : OUT STD_LOGIC
);
end entity btn_sync;



architecture RTL of btn_sync is

signal leftbutton_d,leftbutton_dd   : STD_LOGIC := '0';
signal rightbutton_d,rightbutton_dd : STD_LOGIC := '0';

begin


    sync: process(CLKIN)
            begin 
                if rising_edge(CLKIN) then 
                    leftbutton_d <= BTN(0);
                    leftbutton_dd <= leftbutton_d;
                    rightbutton_d <= BTN(1);
                    rightbutton_dd <= rightbutton_d;
                end if;
            end process;

LeftButton <= leftbutton_dd;
RightButton <= rightbutton_dd;

end architecture RTL;
