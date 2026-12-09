library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity TOP_LEVEL is 
    port
    (
        CLKIN           : IN std_logic;
        BTN             : IN std_logic_vector(1 downto 0);
------------------------------------------------------------------
-------------------- VGA Ports ----------------------------------- 
        HSYNC,VSYNC     : OUT std_logic;
        BGR             : OUT STD_LOGIC_VECTOR(2 downto 0)

    );
end entity TOP_LEVEL;


architecture RTL of TOP_LEVEL is 
----------------------------------------------------
signal GameMap_ON       : STD_LOGIC := '0';
signal INNER_WALL1_ON   : STD_LOGIC := '0';
signal OUTER_WALL1_ON   : STD_LOGIC := '0';
signal INNER_WALL2_ON   : STD_LOGIC := '0';
signal OUTER_WALL2_ON   : STD_LOGIC := '0';
signal INNER_WALL3_ON   : STD_LOGIC := '0';
signal OUTER_WALL3_ON   : STD_LOGIC := '0';
signal INNER_WALL4_ON   : STD_LOGIC := '0';
signal OUTER_WALL4_ON   : STD_LOGIC := '0';
signal INNER_WALL5_ON   : STD_LOGIC := '0';
signal OUTER_WALL5_ON   : STD_LOGIC := '0';
signal INNER_WALL6_ON   : STD_LOGIC := '0';
signal OUTER_WALL6_ON   : STD_LOGIC := '0';
signal INNER_WALL7_ON   : STD_LOGIC := '0';
signal OUTER_WALL7_ON   : STD_LOGIC := '0';
signal INNER_WALL8_ON   : STD_LOGIC := '0';
signal OUTER_WALL8_ON   : STD_LOGIC := '0';
signal VID_ON           : STD_LOGIC := '0';
signal LOGO_ON          : STD_LOGIC := '0';
signal Car1_Sprite_ON   : STD_LOGIC := '0';
signal Car2_Sprite_ON   : STD_LOGIC := '0';
signal Clock50MHZ       : STD_LOGIC := '0';
signal HSYNC_i,VSYNC_i  : STD_LOGIC := '0';
----------------------------------------------------


begin 
-----------------------------------------------------------------------------------------
    GameMap: entity work.Game_map(RTL)
            port map 
            (
                CLKIN => CLKIN,
                CLKOUT => Clock50MHZ,
                HSYNC => HSYNC_i,
                VSYNC => VSYNC_i,
                GameMap_OUT => GameMap_ON,
                INNER_WALL1_OUT => INNER_WALL1_ON,
                OUTER_WALL1_OUT => OUTER_WALL1_ON,  
                INNER_WALL2_OUT => INNER_WALL2_ON,
                OUTER_WALL2_OUT => OUTER_WALL2_ON,  
                INNER_WALL3_OUT => INNER_WALL3_ON,
                OUTER_WALL3_OUT => OUTER_WALL3_ON,  
                INNER_WALL4_OUT => INNER_WALL4_ON,
                OUTER_WALL4_OUT => OUTER_WALL4_ON,  
                INNER_WALL5_OUT => INNER_WALL5_ON,
                OUTER_WALL5_OUT => OUTER_WALL5_ON,  
                INNER_WALL6_OUT => INNER_WALL6_ON,
                OUTER_WALL6_OUT => OUTER_WALL6_ON,  
                INNER_WALL7_OUT => INNER_WALL7_ON,
                OUTER_WALL7_OUT => OUTER_WALL7_ON,  
                INNER_WALL8_OUT => INNER_WALL8_ON,
                OUTER_WALL8_OUT => OUTER_WALL8_ON,  
                VID_OUT => VID_ON,
                LOGO_OUT => LOGO_ON,
                Car1_sprite_out => Car1_Sprite_ON,
                enemy_sprite_out => Car2_Sprite_ON,
                BTN => BTN,
                RF_RATE => OPEN
            );

-------------------------------------------------------------------------------------

            -- Later ifs win, so each one is drawn on top of the ones before it:
            -- background, then logo, then walls, then the cars.
            TOPLEVEL: process(Clock50MHZ)
                        begin 
                            if rising_edge(Clock50MHZ) then
                                if VID_ON = '1' then

                                    BGR <= "000";                       -- background

                                    -- FIX: the logo used to be overwritten by both the map and the
                                    -- non-map branch, so it never showed. It's now drawn first.
                                    if LOGO_ON = '1' then 
                                        BGR <= "001";
                                    end if;

                                    if GameMap_ON = '1' then

                                        -- walls: blue inner, white outer
                                        if INNER_WALL1_ON = '1' or INNER_WALL2_ON = '1' or INNER_WALL3_ON = '1' or INNER_WALL4_ON = '1' or
                                           INNER_WALL5_ON = '1' or INNER_WALL6_ON = '1' or INNER_WALL7_ON = '1' or INNER_WALL8_ON = '1' then 
                                            BGR <= "100";
                                        end if;

                                        if OUTER_WALL1_ON = '1' or OUTER_WALL2_ON = '1' or OUTER_WALL3_ON = '1' or OUTER_WALL4_ON = '1' or
                                           OUTER_WALL5_ON = '1' or OUTER_WALL6_ON = '1' or OUTER_WALL7_ON = '1' or OUTER_WALL8_ON = '1' then 
                                            BGR <= "111";
                                        end if;

                                        -- cars last, so they're drawn on top of everything
                                        if Car2_Sprite_ON = '1' then 
                                            BGR <= "010";               -- enemy: green
                                        end if;

                                        if Car1_Sprite_ON = '1' then 
                                            BGR <= "011";               -- player: yellow
                                        end if;

                                    end if;
                                else
                                    BGR <= "000";
                                end if;

                                -- FIX: these were outside "if rising_edge", so they weren't registered
                                HSYNC <= HSYNC_i;
                                VSYNC <= VSYNC_i;
                            end if;
                        end process;

---------------------------------------------------------------------------------



end architecture RTL;
