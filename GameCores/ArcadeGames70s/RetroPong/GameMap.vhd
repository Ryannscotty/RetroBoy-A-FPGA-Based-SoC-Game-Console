library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.ascii_rom_pkg.all;

entity Game_map is 
    generic
    (
        constant GAMESCREEN_X0      : INTEGER;
        constant GAMESCREEN_XSIZE   : INTEGER;
        constant GAMESCREEN_Y0      : INTEGER;
        constant GAMESCREEN_YSIZE   : INTEGER
    );
    port
    (
        CLKIN           : IN std_logic;
        SCORE_RST, SCORE_INC, SCORE_CLR : IN std_logic;
------------------------------------------------------------------
------------------- PADDLE MOVEMENT BUTTONS ----------------------
        BTN             : IN std_logic_vector(2 downto 0);
-------------------- VGA Ports ----------------------------------- 
        HSYNC,VSYNC     : OUT std_logic;
        CLKOUT          : OUT std_logic;
        X_POS           : OUT INTEGER range 0 to 4095;
        Y_Pos           : OUT INTEGER range 0 to 4095;
------------------------------------------------------------------
------------------- GameMap Ports --------------------------------
    ---------------  INPUTS  --------------
        GAMEBALL_NUM    : IN unsigned(3 downto 0);
        BALL_FREEZE     : IN std_logic;     -- '1' = hold the ball still (game state machine)
        HIT_MSG         : IN std_logic;     -- '1' = show "HIT!"  (1-sec timer busy)
        MISS_MSG        : IN std_logic;     -- '1' = show "MISS!" (2-sec timer busy)
    ---------------  OUTPUTS --------------
        GameMap_OUT     : OUT std_logic;
        Wall_OUT        : OUT std_logic;
        VID_OUT         : OUT std_logic;
        LOGO_OUT        : OUT std_logic;    -- "RETRO" / "PONG" background text
        SCOREBOARD_OUT  : OUT std_logic;    -- top row: SCORE: / BALL: / TIME: and the numbers
        MSG_OUT         : OUT std_logic;    -- HIT! / MISS! message
        PADDLE_OUT      : OUT std_logic;
        BALLROM_OUT     : OUT std_logic;
        MISS            : OUT std_logic;
        HIT             : OUT std_logic;
        RF_RATE         : OUT std_logic
    );
end entity Game_map;


architecture RTL of Game_map is
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------              VGA CONSTANTS                    --------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
    -------------- Horinzontal ScanLine parameters ---------------------
constant    HT_Active_Area : integer := 1024;
constant    HT_Front_Porch : integer := 40;
constant    HT_Back_Porch  : integer := 88;
constant    HT_Sync_Pulse  : integer := 104;
    --------------- Vertical ScanLine Parameters ----------------------
constant    VT_Active_Area : integer := 600;
constant    VT_Front_Porch : integer := 1;
constant    VT_Back_Porch  : integer := 69;
constant    VT_Sync_Pulse  : integer := 10;

----------------------------------------------------------------------------------------------------------
--------------------------------------- Parameters -------------------------------------------------------
----------------------------------------------------------------------------------------------------------
signal      Clock50MHZ  : std_logic := '0';
signal      VIDEO_ON    : std_logic := '0';
signal      HSYNC_BUFF  : std_logic := '0';
signal      VSYNC_BUFF  : std_logic := '0';
signal      XPOS        : INTEGER range 0 to 4095 := 0;
signal      YPOS        : INTEGER range 0 to 4095 := 0;
signal      XPOSBUFF    : UNSIGNED(11 downto 0);
signal      YPOSBUFF    : UNSIGNED(11 downto 0);
signal      frame_tick  : std_logic := '0';
-----------------------------------------------------------------------
------------------ GAME MAP Parameters --------------------------------
signal      GAMEMAP_ON  : std_logic := '0';
signal      WALL_ON     : std_logic := '0';
-----------------------------------------------------------------------

------------------ WALL Parameters ------------------------------------
constant    WALL_X0     : INTEGER := 925;
constant    WALL_SIZE   : INTEGER := 50;
-----------------------------------------------------------------------

------------------ TEXT helpers ---------------------------------------
-- tile address = row & col, each 'bits' wide
function tile_addr(row, col, bits : integer) return std_logic_vector is
begin
    return std_logic_vector(TO_UNSIGNED(row, bits) & TO_UNSIGNED(col, bits));
end function;

-- ASCII code of a character
function ascii(c : character) return std_logic_vector is
begin
    return std_logic_vector(TO_UNSIGNED(CHARACTER'pos(c), 8));
end function;
-----------------------------------------------------------------------

----------------- BIG TEXT RAM (scale 2 = 32x32 px tiles) -------------
-- one RAM holds both background logos
constant BIG_SCALE              : integer range 0 to 2 := 2;
constant BIG_TILE_BITS          : integer := 7 - BIG_SCALE;
constant BIG_ADDR_WIDTH         : integer := 2*BIG_TILE_BITS;
constant BGK_LOGO               : STRING  := "RETRO";
constant BGK_LOGO_ROW           : integer := 7;
constant BGK_LOGO_COL           : integer := 12;
constant BGK2_LOGO              : STRING  := "PONG";
constant BGK2_LOGO_ROW          : integer := 9;
constant BGK2_LOGO_COL          : integer := 12;
constant BIG_CELLS              : integer := BGK_LOGO'length + BGK2_LOGO'length;
signal  big_wr_idx              : integer range 0 to BIG_CELLS - 1 := 0;
signal  big_addr_w, big_addr_r  : std_logic_vector(BIG_ADDR_WIDTH - 1 downto 0) := (others => '0');
signal  big_data_in             : std_logic_vector(7 downto 0) := (others => '0');
signal  big_data_out            : std_logic_vector(7 downto 0) := (others => '0');
signal  big_xpos_i, big_ypos_i  : UNSIGNED(2 downto 0) := (others => '0');
signal  big_glyph               : STD_LOGIC_VECTOR(0 to 7) := (others => '0');
signal  LOGO_ON                 : std_logic := '0';
-----------------------------------------------------------------------

----------------- SMALL TEXT RAM (scale 1 = 16x16 px tiles) -----------
-- one RAM holds the scoreboard row and the HIT!/MISS! message
constant SMALL_SCALE            : integer range 0 to 2 := 1;
constant SMALL_TILE_BITS        : integer := 7 - SMALL_SCALE;
constant SMALL_ADDR_WIDTH       : integer := 2*SMALL_TILE_BITS;
------ scoreboard row ------
constant SB_ROW                 : integer := 0;
constant SCORE_LOGO             : STRING  := "SCORE:";
constant SCORE_COL              : integer := 5;
constant SCORE_TENS_COL         : integer := 11;
constant SCORE_ONES_COL         : integer := 12;
constant BALL_LOGO              : STRING  := "BALL:";
constant BALL_LOGO_COL          : integer := 25;
constant BALL_NUM_COL           : integer := 31;
constant TIME_LOGO              : STRING  := "TIME:";
constant TIME_COL               : integer := 40;
------ message row (HIT! and MISS! use the same tiles) ------
constant MSG_ROW                : integer := 20;
constant MSG_COL                : integer := 40;
constant MSG_LEN                : integer := 5;
constant HIT_LOGO               : STRING(1 to MSG_LEN) := "HIT! ";
constant MISS_LOGO              : STRING(1 to MSG_LEN) := "MISS!";
------ write sequencer slots (every cell is rewritten every SMALL_CELLS clocks) ------
constant SLOT_SCORE             : integer := 0;
constant SLOT_BALL              : integer := SLOT_SCORE + SCORE_LOGO'length;
constant SLOT_TIME              : integer := SLOT_BALL  + BALL_LOGO'length;
constant SLOT_TENS              : integer := SLOT_TIME  + TIME_LOGO'length;
constant SLOT_ONES              : integer := SLOT_TENS  + 1;
constant SLOT_BNUM              : integer := SLOT_ONES  + 1;
constant SLOT_MSG               : integer := SLOT_BNUM  + 1;
constant SMALL_CELLS            : integer := SLOT_MSG   + MSG_LEN;
signal  small_wr_idx            : integer range 0 to SMALL_CELLS - 1 := 0;
signal  small_addr_w, small_addr_r : std_logic_vector(SMALL_ADDR_WIDTH - 1 downto 0) := (others => '0');
signal  small_data_in           : std_logic_vector(7 downto 0) := (others => '0');
signal  small_data_out          : std_logic_vector(7 downto 0) := (others => '0');
signal  small_xpos_i, small_ypos_i : UNSIGNED(2 downto 0) := (others => '0');
signal  small_row_i             : UNSIGNED(SMALL_TILE_BITS - 1 downto 0) := (others => '0');
signal  small_glyph             : STD_LOGIC_VECTOR(0 to 7) := (others => '0');
signal  small_pix               : std_logic := '0';
signal  SCOREBOARD_ON           : std_logic := '0';
signal  MSG_ON                  : std_logic := '0';
------ score digits (BCD from the counter) ------
signal  dig0, dig1              : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
--------------------------------------------------------------------------

-------------------------- BUTTON Parameters -----------------------------
signal UPBTN_d,DNBTN_d      : std_logic := '0';
signal UPBTN_m,DNBTN_m      : std_logic := '0';
--------------------------------------------------------------------------

-------------------------- PADDLE Parameters -----------------------------
constant PADDLE_SPEED         : integer := 6;
constant PADDLE_YSIZE         : integer := 144;
constant PADDLE_XSIZE         : integer := 20;
constant PADDLE_XPOS_START    : integer := (GAMESCREEN_X0 + 20);
constant PADDLE_XPOS_END      : integer := (PADDLE_XPOS_START + PADDLE_XSIZE) - 1;
constant PADDLE_YPOS_START    : integer := GAMESCREEN_Y0 + (GAMESCREEN_YSIZE - PADDLE_YSIZE) / 2;
constant PADDLE_YPOS_END      : integer := (PADDLE_YPOS_START + PADDLE_YSIZE) - 1;
constant PADDLE_CURRENT_XPOS  : integer := PADDLE_XPOS_START;
signal PADDLE_CURRENT_YPOS  : integer range 0 to 1023 := PADDLE_YPOS_START;
signal PADDLE_NEXT_TOP_POS  : integer range 0 to 1023 := 0;
signal PADDLE_NEXT_BTM_POS  : integer range 0 to 2047 := 0;
signal   PADDLE_ON            : std_logic := '0';
--------------------------------------------------------------------------

---------------------------- BALL ANIMATION ------------------------------
constant BALL_SIZE          : integer := 10;
signal  BALL_XPOS_START     : UNSIGNED(11 downto 0) := (others => '0');
signal  BALL_XPOS_END       : UNSIGNED(11 downto 0) := (others => '0');
signal  BALL_YPOS_TOP       : UNSIGNED(11 downto 0) := (others => '0');
signal  BALL_YPOS_BOT       : UNSIGNED(11 downto 0) := (others => '0');
---------------------------------
constant BALL_SPEED_POS     : UNSIGNED(11 downto 0) := TO_UNSIGNED(2,12);
constant BALL_SPEED_NEG     : UNSIGNED(11 downto 0) := UNSIGNED(TO_SIGNED(-2,12));
-- top-left corner that puts the ball in the centre of the game screen
constant BALL_START_X       : UNSIGNED(11 downto 0) := TO_UNSIGNED(GAMESCREEN_X0 + (GAMESCREEN_XSIZE - BALL_SIZE) / 2, 12);
constant BALL_START_Y       : UNSIGNED(11 downto 0) := TO_UNSIGNED(GAMESCREEN_Y0 + (GAMESCREEN_YSIZE - BALL_SIZE) / 2, 12);
---------------------------------
signal BALL_CURRENT_XPOS : unsigned(11 downto 0) := BALL_START_X;
signal BALL_CURRENT_YPOS : unsigned(11 downto 0) := BALL_START_Y;
signal BALL_XPOS_SPEED   : unsigned(11 downto 0) := BALL_SPEED_POS;
signal BALL_YPOS_SPEED   : unsigned(11 downto 0) := BALL_SPEED_POS;
---------------------------------
signal BallRom_row, BallRom_Col : UNSIGNED(11 downto 0);
signal BallRom_Data              : std_logic_vector(0 to 9);
signal BallRom_Bit               : std_logic := '0';
signal BallRom_On                : std_logic := '0';
signal ball_on                   : std_logic := '0';
type rom_type is array (0 to 9) of std_logic_vector(0 to 9);
constant BALL_ROM : rom_type :=
(
    "0001111000", --    ****
    "0011111100", --   ******
    "0111111110", --  ********
    "1111111111", -- **********
    "1111111111", -- **********
    "1111111111", -- **********
    "1111111111", -- **********
    "0111111110", --  ********
    "0011111100", --   ******
    "0001111000"  --    ****
);
-----------------------------------------------------------------------------

------------------------- HIT and MISS  trigger parameters ---------------
signal miss_i   : STD_LOGIC := '0';     -- one-clock pulse, drives port MISS
signal hit_i    : STD_LOGIC := '0';     -- one-clock pulse, drives port HIT
--------------------------------------------------------------------------


begin
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------              VGA CONTROLLER PLUG-IN           --------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
VGA: entity work.VGA_Controller(RTL)
generic map 
        (
            HT_Active_Area => HT_Active_Area,
            HT_Front_Porch => HT_Front_Porch,
            HT_Back_Porch  => HT_Back_Porch,
            HT_Sync_Pulse  => HT_Sync_Pulse,
            VT_Active_Area => VT_Active_Area,
            VT_Front_Porch => VT_Front_Porch,
            VT_Back_Porch  => VT_Back_Porch,
            VT_Sync_Pulse  => VT_Sync_Pulse
        )
        port map 
        (
            CLKIN     => CLKIN,
            out_clk   => Clock50MHZ,
            Video_Out => VIDEO_ON,
            Hsync     => HSYNC_BUFF,
            Vsync     => VSYNC_BUFF,
            X_Pos     => XPOS,
            Y_Pos     => YPOS
        );

VID_OUT <= VIDEO_ON;
CLKOUT <= Clock50MHZ;
HSYNC <= HSYNC_BUFF;
VSYNC <= VSYNC_BUFF;
X_POS <= XPOS;
Y_Pos <= YPOS;
XPOSBUFF <= TO_UNSIGNED(XPOS,12);
YPOSBUFF <= TO_UNSIGNED(YPOS,12);
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------              RENDER GAME MAP                  --------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
GAMEMAP_ON <= '1' when ( XPOS >= GAMESCREEN_X0 AND XPOS <= GAMESCREEN_X0 + GAMESCREEN_XSIZE) AND 
                       ( YPOS >= GAMESCREEN_Y0 AND YPOS <= GAMESCREEN_Y0 + GAMESCREEN_YSIZE)
                  else '0';
GameMap_OUT <= GAMEMAP_ON;

frame_tick <= '1' when (XPOS = 0 and YPOS = VT_Active_Area) else '0';
RF_RATE <= frame_tick;
----------------------------------------------------------------------------------------------------------


----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------              RENDER WALL                      --------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
WALL_ON <= '1' when (XPOS >= WALL_X0 AND XPOS <= WALL_X0 + WALL_SIZE) else '0';

Wall_OUT <= WALL_ON;
----------------------------------------------------------------------------------------------------------


----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------     BIG TEXT RAM: "RETRO" / "PONG" logos      --------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
BigText: entity work.logoram(RTL)
generic map 
(
    ADDR_WIDTH => BIG_ADDR_WIDTH,
    DATA_WIDTH => 8
)
port map 
(
    CLKIN    => Clock50MHZ,
    W_E      => '1',
    ADDR_W   => big_addr_w,
    ADDR_R   => big_addr_r,
    DATA_IN  => big_data_in,
    DATA_OUT => big_data_out
);

-- write sequencer: cycles through every logo cell, writing one per clock
process(Clock50MHZ)
begin
    if rising_edge(Clock50MHZ) then
        if big_wr_idx = BIG_CELLS - 1 then
            big_wr_idx <= 0;
        else
            big_wr_idx <= big_wr_idx + 1;
        end if;
        big_ypos_i <= YPOSBUFF(2+BIG_SCALE downto BIG_SCALE);
        big_xpos_i <= XPOSBUFF(2+BIG_SCALE downto BIG_SCALE);
    end if;
end process;

process(big_wr_idx)
    variable i : integer range 0 to BIG_CELLS - 1;
begin
    if big_wr_idx < BGK_LOGO'length then
        i := big_wr_idx;
        big_addr_w  <= tile_addr(BGK_LOGO_ROW, BGK_LOGO_COL + i, BIG_TILE_BITS);
        big_data_in <= ascii(BGK_LOGO(i + 1));
    else
        i := big_wr_idx - BGK_LOGO'length;
        big_addr_w  <= tile_addr(BGK2_LOGO_ROW, BGK2_LOGO_COL + i, BIG_TILE_BITS);
        big_data_in <= ascii(BGK2_LOGO(i + 1));
    end if;
end process;

big_addr_r <= std_logic_vector(YPOSBUFF(9 downto 3 + BIG_SCALE) & XPOSBUFF(9 downto 3 + BIG_SCALE));
big_glyph  <= FONT_ROM(TO_INTEGER(UNSIGNED(big_data_out(6 downto 0)) & big_ypos_i));
LOGO_ON    <= big_glyph(TO_INTEGER(big_xpos_i));
LOGO_OUT   <= LOGO_ON;
----------------------------------------------------------------------------------------------------------

----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------             BUTTON SYNC                    -----------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
process(Clock50MHZ)
begin
    if rising_edge(Clock50MHZ) then  
        UPBTN_m <= BTN(0);
        DNBTN_m <= BTN(1);
        UPBTN_d <= UPBTN_m;
        DNBTN_d <= DNBTN_m;
    end if;
end process;
----------------------------------------------------------------------------------------------------------



----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
---------------------------             PADDLE ANIMATION               -----------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
PADDLE_NEXT_TOP_POS <= PADDLE_CURRENT_YPOS;
PADDLE_NEXT_BTM_POS <= PADDLE_CURRENT_YPOS + PADDLE_YSIZE;

process(Clock50MHZ)
begin
    if rising_edge(Clock50MHZ) then
        if(XPOS = 0 AND YPOS = VT_Active_Area) then 
            if UPBTN_d = '1' AND (PADDLE_NEXT_TOP_POS > GAMESCREEN_Y0 + PADDLE_SPEED) then
                PADDLE_CURRENT_YPOS <= PADDLE_CURRENT_YPOS - PADDLE_SPEED;
            elsif DNBTN_d = '1' AND (PADDLE_NEXT_BTM_POS <= (GAMESCREEN_Y0 + GAMESCREEN_YSIZE - PADDLE_SPEED)) then
                PADDLE_CURRENT_YPOS <= PADDLE_CURRENT_YPOS + PADDLE_SPEED;
            end if;
        end if;
    end if;
end process;

PADDLE_ON <= '1' when (XPOS >= PADDLE_XPOS_START AND XPOS <= PADDLE_XPOS_END) AND (YPOS >= PADDLE_NEXT_TOP_POS AND YPOS < PADDLE_NEXT_BTM_POS)
             else '0';

PADDLE_OUT <= PADDLE_ON;
----------------------------------------------------------------------------------------------------------


----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
-------------------     SMALL TEXT RAM: scoreboard row + HIT!/MISS! message      -------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
TwoDigitCounter1: entity work.two_digit_decode_counter(RTL)
port map 
(
    CLK    => Clock50MHZ,
    RESET  => SCORE_RST,
    D_INC  => SCORE_INC,
    D_CLR  => SCORE_CLR,
    Dig0   => dig0,
    Dig1   => dig1
);

SmallText: entity work.logoram(RTL)
generic map 
(
    ADDR_WIDTH => SMALL_ADDR_WIDTH,
    DATA_WIDTH => 8
)
port map 
(
    CLKIN    => Clock50MHZ,
    W_E      => '1',
    ADDR_W   => small_addr_w,
    ADDR_R   => small_addr_r,
    DATA_IN  => small_data_in,
    DATA_OUT => small_data_out
);

-- write sequencer: cycles through every text cell, writing one per clock.
-- static labels are simply rewritten; the digits and the message update within SMALL_CELLS clocks.
process(Clock50MHZ)
begin
    if rising_edge(Clock50MHZ) then
        if small_wr_idx = SMALL_CELLS - 1 then
            small_wr_idx <= 0;
        else
            small_wr_idx <= small_wr_idx + 1;
        end if;
        small_ypos_i <= YPOSBUFF(2+SMALL_SCALE downto SMALL_SCALE);
        small_xpos_i <= XPOSBUFF(2+SMALL_SCALE downto SMALL_SCALE);
        small_row_i  <= YPOSBUFF(9 downto 3+SMALL_SCALE);
    end if;
end process;

process(small_wr_idx, dig0, dig1, GAMEBALL_NUM, HIT_MSG, MISS_MSG)
    variable i : integer range 0 to SMALL_CELLS - 1;
begin
    if small_wr_idx < SLOT_BALL then                                    -- "SCORE:"
        i := small_wr_idx - SLOT_SCORE;
        small_addr_w  <= tile_addr(SB_ROW, SCORE_COL + i, SMALL_TILE_BITS);
        small_data_in <= ascii(SCORE_LOGO(i + 1));
    elsif small_wr_idx < SLOT_TIME then                                 -- "BALL:"
        i := small_wr_idx - SLOT_BALL;
        small_addr_w  <= tile_addr(SB_ROW, BALL_LOGO_COL + i, SMALL_TILE_BITS);
        small_data_in <= ascii(BALL_LOGO(i + 1));
    elsif small_wr_idx < SLOT_TENS then                                 -- "TIME:"
        i := small_wr_idx - SLOT_TIME;
        small_addr_w  <= tile_addr(SB_ROW, TIME_COL + i, SMALL_TILE_BITS);
        small_data_in <= ascii(TIME_LOGO(i + 1));
    elsif small_wr_idx = SLOT_TENS then                                 -- score tens digit
        small_addr_w  <= tile_addr(SB_ROW, SCORE_TENS_COL, SMALL_TILE_BITS);
        small_data_in <= "0011" & dig1;
    elsif small_wr_idx = SLOT_ONES then                                 -- score ones digit
        small_addr_w  <= tile_addr(SB_ROW, SCORE_ONES_COL, SMALL_TILE_BITS);
        small_data_in <= "0011" & dig0;
    elsif small_wr_idx = SLOT_BNUM then                                 -- balls left
        small_addr_w  <= tile_addr(SB_ROW, BALL_NUM_COL, SMALL_TILE_BITS);
        small_data_in <= "0011" & std_logic_vector(GAMEBALL_NUM);
    else                                                                -- HIT! / MISS! / blank
        i := small_wr_idx - SLOT_MSG;
        small_addr_w  <= tile_addr(MSG_ROW, MSG_COL + i, SMALL_TILE_BITS);
        if MISS_MSG = '1' then
            small_data_in <= ascii(MISS_LOGO(i + 1));
        elsif HIT_MSG = '1' then
            small_data_in <= ascii(HIT_LOGO(i + 1));
        else
            small_data_in <= ascii(' ');
        end if;
    end if;
end process;

small_addr_r  <= std_logic_vector(YPOSBUFF(9 downto 3+SMALL_SCALE) & XPOSBUFF(9 downto 3+SMALL_SCALE));
small_glyph   <= FONT_ROM(TO_INTEGER(UNSIGNED(small_data_out(6 downto 0)) & small_ypos_i));
small_pix     <= small_glyph(TO_INTEGER(small_xpos_i));
SCOREBOARD_ON <= small_pix when small_row_i = SB_ROW  else '0';
MSG_ON        <= small_pix when small_row_i = MSG_ROW else '0';

SCOREBOARD_OUT <= SCOREBOARD_ON;
MSG_OUT        <= MSG_ON;
----------------------------------------------------------------------------------------------------------


----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
------------------------------               BALL ANIMATION         --------------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
--------- ball's starting position -----------------
BALL_XPOS_START <= BALL_CURRENT_XPOS;
BALL_XPOS_END <= BALL_XPOS_START + BALL_SIZE - 1;
BALL_YPOS_TOP <= BALL_CURRENT_YPOS;
BALL_YPOS_BOT <= BALL_YPOS_TOP + BALL_SIZE - 1;

---------- ball movement + MISS when the ball reaches the back wall ----------------------------------
---------- MISS is a one-clock pulse; the top level starts the 2 sec timer with it ----------
process(Clock50MHZ)
begin 
    if rising_edge(Clock50MHZ) then 
        miss_i <= '0';
        if frame_tick = '1' AND BALL_FREEZE = '0' then 
            if BALL_CURRENT_XPOS <= (GAMESCREEN_X0 + 4) then
                miss_i <= '1';
                BALL_CURRENT_XPOS <= BALL_START_X;
                BALL_CURRENT_YPOS <= BALL_START_Y;
            else
                BALL_CURRENT_XPOS <= BALL_CURRENT_XPOS + BALL_XPOS_SPEED;
                BALL_CURRENT_YPOS <= BALL_CURRENT_YPOS + BALL_YPOS_SPEED;
            end if;
        end if;
    end if;
end process;


------------- bounces + HIT when the ball meets the paddle ---------------------
------------- HIT is a one-clock pulse, only while the ball is moving left (so one per bounce) -------------
process(Clock50MHZ)
begin 
    if rising_edge(Clock50MHZ) then 
        hit_i <= '0';
--- handle TOP and BOttom gamemap boundary case ---
        if (BALL_YPOS_TOP < (GAMESCREEN_Y0 + 1)) then 
            BALL_YPOS_SPEED <= BALL_SPEED_POS;
        elsif(BALL_YPOS_BOT > (GAMESCREEN_Y0 + GAMESCREEN_YSIZE) - 1) then 
            BALL_YPOS_SPEED <= BALL_SPEED_NEG;
        end if;
---- handle HIT wall and HIT paddle animation case ------------
        if(BALL_XPOS_END >= WALL_X0) then --- we hit the wall so reverse direction --
            BALL_XPOS_SPEED <= BALL_SPEED_NEG;
        elsif( (BALL_XPOS_SPEED = BALL_SPEED_NEG) AND (BALL_XPOS_START <= PADDLE_XPOS_END) AND (BALL_XPOS_START >= PADDLE_XPOS_START) ) then --- we hit the paddle ---
            if( (BALL_YPOS_TOP <= PADDLE_NEXT_BTM_POS) AND (BALL_YPOS_BOT >= PADDLE_NEXT_TOP_POS) ) then 
                BALL_XPOS_SPEED <= BALL_SPEED_POS;
                hit_i <= '1';
            end if;
        end if;
    end if;
end process;

-- map current pixel to ROM ---- 
BallRom_row <= YPOSBUFF - BALL_YPOS_TOP;
BallRom_Col <= XPOSBUFF - BALL_XPOS_START;
-- only index the ROM when row/col are inside it (0..9); outside the ball they wrap to large values
BallRom_Data <= BALL_ROM(to_integer(BallRom_row)) when BallRom_row < BALL_SIZE else (others => '0');
BallRom_Bit  <= BallRom_Data(to_integer(BallRom_Col)) when BallRom_Col < BALL_SIZE else '0';
    
ball_on <= '1' when (XPOSBUFF >= BALL_XPOS_START) AND (XPOSBUFF <= BALL_XPOS_END)
                AND (YPOSBUFF >= BALL_YPOS_TOP) AND (YPOSBUFF <= BALL_YPOS_BOT)
                else '0';
BallRom_On   <= '1' when (ball_on = '1') AND (BallRom_Bit = '1') else '0';

BALLROM_OUT <= BallRom_On;
MISS <= miss_i;
HIT  <= hit_i;
-----------------------------------------------------------------------------------------------------------

end architecture RTL;
