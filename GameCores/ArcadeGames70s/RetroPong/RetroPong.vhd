-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------- TOP LEVEL DESIGN for FULL PONG GAME -----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity RetroPong is
    generic
    (
        constant    RGB_WIDTH   : INTEGER := 3      -- must be a multiple of 3 (B,G,R channels of equal width)
    );
    port
    (
        CLKIN           : IN std_logic;
        BTN             : IN std_logic_vector(2 downto 0);
        HSYNC,VSYNC     : OUT std_logic;
        BGR             : OUT STD_LOGIC_VECTOR(RGB_WIDTH - 1 downto 0)
    );
end entity RetroPong;



architecture RTL of RetroPong is

---------------------------------------------------------------------------------------
---------------------------------- GAME MAP PARAMETERS --------------------------------
---------------------------------------------------------------------------------------
constant GAMESCREEN_X0 : INTEGER := 75;
constant GAMESCREEN_XSIZE : INTEGER := 900;
constant GAMESCREEN_Y0 : INTEGER := 15;
constant GAMESCREEN_YSIZE : INTEGER := 500;

---------------------------------------------------------------------------------------
---------------------------------- COLOURS --------------------------------------------
---------------------------------------------------------------------------------------
-- expands a 3-bit B,G,R colour to RGB_WIDTH bits (each channel bit is repeated RGB_WIDTH/3 times)
function to_bgr(c : std_logic_vector(2 downto 0)) return std_logic_vector is
    constant W : integer := RGB_WIDTH / 3;
    variable r : std_logic_vector(RGB_WIDTH - 1 downto 0);
begin
    for ch in 0 to 2 loop
        r((ch + 1)*W - 1 downto ch*W) := (others => c(ch));
    end loop;
    return r;
end function;

constant COLOR_BLACK   : std_logic_vector(RGB_WIDTH - 1 downto 0) := to_bgr("000");
constant COLOR_TEXT    : std_logic_vector(RGB_WIDTH - 1 downto 0) := to_bgr("011");  -- scoreboard
constant COLOR_BG      : std_logic_vector(RGB_WIDTH - 1 downto 0) := to_bgr("110");  -- light blue background
constant COLOR_WALL    : std_logic_vector(RGB_WIDTH - 1 downto 0) := to_bgr("001");  -- wall and logo
constant COLOR_PADDLE  : std_logic_vector(RGB_WIDTH - 1 downto 0) := to_bgr("010");
constant COLOR_BALL    : std_logic_vector(RGB_WIDTH - 1 downto 0) := to_bgr("101");  -- ball and HIT!/MISS!

signal CLK50MHZ     : std_logic := '0';
signal HSYNC_BUFF   : std_logic := '0';
signal VSYNC_BUFF   : std_logic := '0'; 
signal BGR_BUFF     : std_logic_vector(RGB_WIDTH - 1 downto 0) := (others => '0');
signal VIDEO_ON     : std_logic := '0';
signal GAMEMAP_ON   : std_logic := '0';
signal   XPOS       : INTEGER range 0 to 4095 := 0;
signal   YPOS       : INTEGER range 0 to 4095 := 0;
signal  frame_tick  : std_logic := '0';
--------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------
signal HIT          : std_logic := '0';
signal MISS         : std_logic := '0';
signal BALLROM_ON   : std_logic := '0';
signal WALL_ON      : std_logic := '0';
signal SCOREBOARD_ON: std_logic := '0';
signal MSG_ON       : std_logic := '0';
signal PADDLE_ON    : std_logic := '0';
signal LOGO_ON      : std_logic := '0';
signal video_d,wall_d,gamemap_d,paddle_d,ball_d,hsync_d,hsync_dd,vsync_d,vsync_dd : std_logic := '0';
signal GAMEBALL_NUM,GAMEBALL_NUM_NEXT : UNSIGNED(3 downto 0) := (others => '0');

------------------------------------------------------------------------------------------------------

----------------------- two digit decoder counter parameters -----------------------------------------
signal RST          : std_logic := '1';
signal por_cnt      : UNSIGNED(3 downto 0) := (others => '0');
signal d_inc,d_clr  : std_logic := '0';
------------------------------------------------------------------------------------------------------

-----------------------------  STATE MACHINE PARAMETERS   --------------------------------------------
type state_type is (newgame,play,newball,over);
signal current_state,next_state    : state_type;
signal gameStill    : std_logic := '0';
constant BALLS_PER_GAME : integer := 3;
------------------------------------------------------------------------------------------------------

---------------------------- TIMERS PARAMETERS for HIT and MISS --------------------------------------
signal HITTIMER_START   : std_logic := '0';
signal HITTIMER_UP      : std_logic := '0';
signal HITTIMER_BUSY    : std_logic := '0';
signal MISSTIMER_START  : std_logic := '0';
signal MISSTIMER_UP     : std_logic := '0';
signal MISSTIMER_BUSY   : std_logic := '0';
------------------------------------------------------------------------------------------------------
signal gamestart_d,gamestart_dd     : std_logic := '0';

begin

assert RGB_WIDTH mod 3 = 0
    report "RGB_WIDTH must be a multiple of 3" severity failure;

----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------              GAME MAP  PLUG-IN                --------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------

screen: entity work.Game_map(RTL)
generic map
(
    GAMESCREEN_X0 => GAMESCREEN_X0,
    GAMESCREEN_XSIZE => GAMESCREEN_XSIZE,
    GAMESCREEN_Y0 => GAMESCREEN_Y0,
    GAMESCREEN_YSIZE => GAMESCREEN_YSIZE
)
port map
(
    CLKIN => CLKIN,
    HSYNC => HSYNC_BUFF,
    VSYNC => VSYNC_BUFF,
    GameMap_OUT => GAMEMAP_ON,
    Wall_OUT => WALL_ON,
    VID_OUT => VIDEO_ON,
    LOGO_OUT => LOGO_ON,
    PADDLE_OUT => PADDLE_ON,
    SCOREBOARD_OUT => SCOREBOARD_ON,
    MSG_OUT => MSG_ON,
    GAMEBALL_NUM => GAMEBALL_NUM,
    BALL_FREEZE => gameStill,
    HIT_MSG => HITTIMER_BUSY,
    MISS_MSG => MISSTIMER_BUSY,
    SCORE_RST => RST,
    SCORE_INC => d_inc,
    SCORE_CLR => d_clr,
    X_POS => XPOS,
    BTN => BTN,
    Y_POS => YPOS,
    RF_RATE => frame_tick,
    HIT  => HIT,
    BALLROM_OUT => BALLROM_ON,
    MISS   => MISS,
    CLKOUT => CLK50MHZ
);
--------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------
-----------------------------  HIT & MISS TIMER ANIMATION PLUG-INS --------------------------------------
ONESECTIMER: entity work.one_sec_timer(RTL)
port map 
(
    CLKIN           => CLK50MHZ,
    RST             => RST,
    timer_start     => HITTIMER_START,
    refresh_rate    => frame_tick,
    busy            => HITTIMER_BUSY,
    timer_up        => HITTIMER_UP
);

TWOSECTIMER: entity work.two_sec_timer(RTL)
port map 
(
    CLKIN           => CLK50MHZ,
    RST             => RST,
    timer_start     => MISSTIMER_START,
    refresh_rate    => frame_tick,
    timer_up        => MISSTIMER_UP
);
MISSTIMER_BUSY <= NOT MISSTIMER_UP;
--------------------------------------------------------------------------------------------------------


--------------------------------------------------------------------------------------------------------
-----------------  POWER-ON RESET: holds RST high for the first 15 clocks --------------------------------
process(CLK50MHZ)
begin
    if rising_edge(CLK50MHZ) then
        if por_cnt /= 15 then
            por_cnt <= por_cnt + 1;
            RST     <= '1';
        else
            RST     <= '0';
        end if;
    end if;
end process;
--------------------------------------------------------------------------------------------------------


--------------------------------------------------------------------------------------------------------
-----------------  GLOBAL SYNCHRONIZERS --
------------------------------------------
process(CLK50MHZ)                       --
begin                                   --
    if rising_edge(CLK50MHZ) then       --
        hsync_d   <= HSYNC_BUFF;
        hsync_dd <= hsync_d;
        vsync_d   <= VSYNC_BUFF;
        vsync_dd <= vsync_d;
        video_d   <= VIDEO_ON;
        gamemap_d <= GAMEMAP_ON;
        paddle_d <= PADDLE_ON;
        wall_d    <= WALL_ON;
        ball_d    <= BALLROM_ON;
    end if;                             --
end process;                            --
------------------------------------------
------------------------------------------

HSYNC <= hsync_dd;
VSYNC <= vsync_dd;
-------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------
-----------------------------------------   RENDER ALL GAME MAP TILES --------------------------------------------------- 
process(CLK50MHZ)
begin
    if rising_edge(CLK50MHZ) then
        if video_d = '1' AND SCOREBOARD_ON = '1' then
            BGR_BUFF <= COLOR_TEXT;
        elsif video_d = '1' AND gamemap_d = '1' then
            if(wall_d = '1') then 
                BGR_BUFF <= COLOR_WALL;
            elsif(LOGO_ON = '1') then 
                BGR_BUFF <= COLOR_WALL;
            elsif(paddle_d = '1') then 
                BGR_BUFF <= COLOR_PADDLE;
            elsif(ball_d = '1') then 
                BGR_BUFF <= COLOR_BLACK;
            elsif(MSG_ON = '1') then 
                BGR_BUFF <= COLOR_BALL;
            else 
                BGR_BUFF <= COLOR_BG;
            end if;
        else
            BGR_BUFF <= COLOR_BLACK;
        end if;
    end if;
end process;
---------------------------------------------------------------------------------------------------------------------


---------------------------------------------------------------------------------------------------------------------
----------------------------------------  STATE MACHINE PROCESSES ---------------------------------------------------
process(CLK50MHZ)
begin 
    if rising_edge(CLK50MHZ) then 
        gamestart_d <= BTN(2);
        gamestart_dd <= gamestart_d;
    end if;
end process;

process(RST,CLK50MHZ)
begin 
    if RST = '1' then 
        current_state <= newgame;
        GAMEBALL_NUM <= (others => '0');
    elsif rising_edge(CLK50MHZ) then 
        current_state <= next_state;
        GAMEBALL_NUM  <= GAMEBALL_NUM_NEXT;
    end if;
end process;
---------------------------------------------------------------------------------------------------------------------
process(gamestart_dd,HIT,MISS,GAMEBALL_NUM,current_state,MISSTIMER_UP,HITTIMER_UP)
begin 
    gameStill <= '1';
    HITTIMER_START <= '0';
    MISSTIMER_START <= '0';
    d_inc <= '0';
    d_clr <= '0';
    next_state <= current_state;
    GAMEBALL_NUM_NEXT <= GAMEBALL_NUM;
    case current_state Is 
        when newgame => 
            GAMEBALL_NUM_NEXT <= TO_UNSIGNED(BALLS_PER_GAME, 4);
            d_clr <= '1';
            if(gamestart_dd /= '0') then 
                next_state <= play;
                GAMEBALL_NUM_NEXT <= TO_UNSIGNED(BALLS_PER_GAME - 1, 4);
            end if;
        when play =>
            gameStill <= '0';
            if HIT = '1' then 
                d_inc <= '1';
                HITTIMER_START <= '1';
                next_state <= newball;
            elsif MISS = '1' then 
                MISSTIMER_START <= '1';
                if GAMEBALL_NUM = 0 then 
                    next_state <= over;                         -- last ball: no decrement, no wrap to 15
                else 
                    next_state <= newball;
                    GAMEBALL_NUM_NEXT <= GAMEBALL_NUM - 1;
                end if;
            end if;
        when newball =>
            if MISSTIMER_UP = '1' AND gamestart_dd /= '0' then 
                next_state <= play;
            elsif HITTIMER_UP = '1' then 
                next_state <= play;
            end if;
        when over =>
            if MISSTIMER_UP = '1' then 
                next_state <= newgame;
            end if;
    end case;
end process;
---------------------------------------------------------------------------------------------------------------------


BGR <= BGR_BUFF;


end architecture RTL;
