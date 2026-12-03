library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity car_sprite is 
    port
    (
        YPOS_OFFSET     : IN STD_LOGIC_VECTOR(3 downto 0);
        car_sprite_bits : OUT STD_LOGIC_VECTOR(7 downto 0)
    );
end entity car_sprite;

architecture RTL of car_sprite is
    type ROM_TYPE is array (0 to 15) of STD_LOGIC_VECTOR(7 downto 0);
    constant spriteArray    : ROM_TYPE :=
    (
        "00000000", -- 0
        "11000000", -- 1
        "11001100", -- 2
        "11111100", -- 3
        "11101100", -- 4
        "11100000", -- 5
        "11000000", -- 6
        "11100000", -- 7
        "11000000", -- 8
        "11000000", -- 9
        "11000000", -- 10
        "11011100", -- 11
        "11101110", -- 12
        "11111110", -- 13
        "11101110", -- 14
        "10111000"  -- 15
    );
    
begin

        car_sprite_bits <= spriteArray(TO_INTEGER(UNSIGNED(YPOS_OFFSET)));

end architecture RTL;
