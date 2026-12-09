--
--
--
--

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity sprite_renderer is
    generic
    (
        -- SCALE is a power of two: size = 16 * 2**SCALE
        -- 0 = 1x (16x16), 1 = 2x (32x32), 2 = 4x (64x64), 3 = 8x (128x128)
        SCALE  : NATURAL := 2
    );
    port
    (
        CLKIN       : IN STD_LOGIC;
        LOAD        : IN STD_LOGIC;
        YSTART      : IN STD_LOGIC;
        XSTART      : IN STD_LOGIC;
        carROM_BITs : IN STD_LOGIC_VECTOR(7 downto 0);
        carROM_ADDR : OUT STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
        carBIT      : OUT STD_LOGIC;
        IN_PROGRESS : OUT INTEGER range 0 to 1
    );
end entity sprite_renderer;



architecture RTL of sprite_renderer is
-- The counters get SCALE extra LOW bits. The top 4 bits still pick the
-- sprite column/row (0-15); the extra low bits count how many times that
-- column/row has been repeated, so each sprite pixel lasts 2**SCALE clocks
-- across and 2**SCALE lines down.
signal XCOUNT,YCOUNT    : UNSIGNED(3 + SCALE downto 0) := (others => '0');
alias  XPIX             : UNSIGNED(3 downto 0) is XCOUNT(3 + SCALE downto SCALE);
alias  YPIX             : UNSIGNED(3 downto 0) is YCOUNT(3 + SCALE downto SCALE);
constant LAST_COUNT     : UNSIGNED(3 + SCALE downto 0) := (others => '1');   -- last clock / last line
signal OUTBITS          : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
signal Car_bit_i        : STD_LOGIC := '0';
type STATE_TYPE         IS (WAIT_FOR_YSTART, 
                            WAIT_FOR_LOAD,
                            LOAD1_SETUP,
                            LOAD1_FETCH,
                            WAIT_FOR_XSTART,
                            DRAW);
signal state : STATE_TYPE := WAIT_FOR_YSTART;



begin

------------------------------------------------------------
----------------------  IN Progress Signal -----------------
    IN_PROGRESS <= 1 when (state /= WAIT_FOR_YSTART) else 0;
------------------------------------------------------------


------------------------------------------------------------
------------- Sprite Renderer State Machine ----------------
    Renderer: process(CLKIN)
                begin 
                    if rising_edge(CLKIN) then 
                        case state is 

                            when WAIT_FOR_YSTART =>
                                YCOUNT <= (others => '0');
                                Car_bit_i <= '0';
                                if (YSTART = '1') then 
                                    state <= WAIT_FOR_LOAD;
                                end if;

                            when WAIT_FOR_LOAD =>
                                XCOUNT <= (others => '0');
                                Car_bit_i <= '0';
                                if (LOAD = '1') then 
                                    state <= LOAD1_SETUP;
                                end if;

                            when LOAD1_SETUP =>
                                carROM_ADDR <= STD_LOGIC_VECTOR(YPIX);      -- sprite row, not the raw line count
                                state <= LOAD1_FETCH;

                            when LOAD1_FETCH =>
                                OUTBITS <= carROM_BITs;
                                state <= WAIT_FOR_XSTART;

                            when WAIT_FOR_XSTART =>
                                if (XSTART = '1') then 
                                    state <= DRAW;
                                end if;
                            
                            when DRAW =>
                                if (XPIX < 8) then 
                                    Car_bit_i <= OUTBITS(TO_INTEGER(XPIX(2 downto 0)));
                                else
                                    Car_bit_i <= OUTBITS(TO_INTEGER(NOT XPIX(2 downto 0)));
                                end if;
                                
                                XCOUNT <= XCOUNT + 1;

                                -- leave DRAW only after the last clock of the line
                                if(XCOUNT = LAST_COUNT) then 
                                    YCOUNT <= YCOUNT + 1;

                                    if(YCOUNT = LAST_COUNT) then
                                        state <= WAIT_FOR_YSTART;   -- whole sprite drawn
                                    else 
                                        state <= WAIT_FOR_LOAD;     -- next scanline
                                    end if;
                                
                                end if;
                            end case;
                        end if;
                end process;

------------------------------------------------------------------

carBIT <= Car_bit_i;




end architecture RTL;
