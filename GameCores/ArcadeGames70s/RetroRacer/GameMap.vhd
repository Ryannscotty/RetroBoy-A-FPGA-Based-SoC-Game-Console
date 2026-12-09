library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.ascii_rom_pkg.all;

entity Game_map is 
    port
    (
        CLKIN           : IN std_logic;
------------------------------------------------------------------
-------------------- VGA Ports ----------------------------------- 
        HSYNC,VSYNC     : OUT std_logic;
        CLKOUT          : OUT std_logic;
------------------------------------------------------------------
------------------- GameMap Ports --------------------------------
    ---------------  OUTPUTS --------------
        GameMap_OUT     : OUT std_logic;
        VID_OUT         : OUT std_logic;
        LOGO_OUT        : OUT std_logic;    -- "RETRO" / "RACER" background text
    --------------------------------------
        INNER_WALL1_OUT : OUT std_logic;
        OUTER_WALL1_OUT : OUT std_logic;
        INNER_WALL2_OUT : OUT std_logic;
        OUTER_WALL2_OUT : OUT std_logic;
        INNER_WALL3_OUT : OUT std_logic;
        OUTER_WALL3_OUT : OUT std_logic;
        INNER_WALL4_OUT : OUT std_logic;
        OUTER_WALL4_OUT : OUT std_logic;
        INNER_WALL5_OUT : OUT std_logic;
        OUTER_WALL5_OUT : OUT std_logic;
        INNER_WALL6_OUT : OUT std_logic;
        OUTER_WALL6_OUT : OUT std_logic;
        INNER_WALL7_OUT : OUT std_logic;
        OUTER_WALL7_OUT : OUT std_logic;
        INNER_WALL8_OUT : OUT std_logic;
        OUTER_WALL8_OUT : OUT std_logic;
        RF_RATE         : OUT std_logic;

------------------------------------------------------------------
    ------------------ CONTROL BUTTONS  -----------------
        BTN             : IN STD_LOGIC_VECTOR(1 downto 0);
    ------------------ SPRITE PORTS ---------------------

        Car1_sprite_out : OUT std_logic;
        enemy_sprite_out : OUT std_logic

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
constant    VT_TOTAL       : integer := VT_Active_Area + VT_Front_Porch + VT_Back_Porch + VT_Sync_Pulse;   -- 680 lines

----------------------------------------------------------------------------------------------------------
--------------------------------------- Parameters -------------------------------------------------------
----------------------------------------------------------------------------------------------------------
signal      Clock50MHZ  : std_logic := '0';
signal      VIDEO_ON    : std_logic := '0';
signal      HSYNC_BUFF  : std_logic := '0';
signal      VSYNC_BUFF  : std_logic := '0';
signal      XPOS        : INTEGER range 0 to 4095 := 0;
signal      YPOS        : INTEGER range 0 to 4095 := 0;
signal      XPOSBUFF    : UNSIGNED(11 downto 0) := (others => '0');
signal      YPOSBUFF    : UNSIGNED(11 downto 0) := (others => '0');
signal      frame_tick  : std_logic := '0';
signal      LeftPaddle  : std_logic := '0';
signal      RightPaddle : std_logic := '0';
-----------------------------------------------------------------------
------------------ GAME MAP Parameters --------------------------------
signal      GAMEMAP_ON  : std_logic := '0';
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

----------------- BIG TEXT RAM (scale 1 = 16x16 px tiles) -------------
-- one RAM holds both background logos
constant BIG_SCALE              : integer range 0 to 2 := 1;
constant BIG_TILE_BITS          : integer := 7 - BIG_SCALE;
constant BIG_ADDR_WIDTH         : integer := 2*BIG_TILE_BITS;
constant BGK_LOGO               : STRING  := "RETRO__  RACER__";
constant BGK_LOGO_ROW           : integer := 1;
constant BGK_LOGO_COL           : integer := 15;
constant BIG_CELLS              : integer := BGK_LOGO'length;
signal  big_wr_idx              : integer range 0 to BIG_CELLS - 1 := 0;
signal  big_addr_w, big_addr_r  : std_logic_vector(BIG_ADDR_WIDTH - 1 downto 0) := (others => '0');
signal  big_data_in             : std_logic_vector(7 downto 0) := (others => '0');
signal  big_data_out            : std_logic_vector(7 downto 0) := (others => '0');
signal  big_xpos_i, big_ypos_i  : UNSIGNED(2 downto 0) := (others => '0');
signal  big_glyph               : STD_LOGIC_VECTOR(0 to 7) := (others => '0');
signal  LOGO_ON                 : std_logic := '0';
-----------------------------------------------------------------------
----------------------  RETRO  RACER  CONTROL PARAMETERS  -------------
signal  SPEED                   : INTEGER range 0 to 255 := 31;
signal  TrackPos                : UNSIGNED(15 downto 0) := (others => '0');   -- how far down the track you are; wraps round on its own
signal  enemy_dirction          : std_logic := '0';      -- '0' = moving left, '1' = moving right
signal  Enemy_OFFSET            : STD_LOGIC_VECTOR (3 downto 0) := (others => '0');
signal  Enemy_hit_left          : std_logic := '0';
signal  Enemy_hit_right         : std_logic := '0';
signal  Enemy_hit_edge          : std_logic := '0';
signal  Frame_Collision         : std_logic := '0';
signal Car1_sprite_out_i        : std_logic := '0';
signal  OUTER_WALLS_ON          : std_logic := '0';      -- any white wall, as drawn (gaps included)
signal  WALL_GAP                : std_logic := '0';      -- the moving gap in the white walls
signal enemy_sprite_out_i       : std_logic := '0';
--------------------------- SPRITE PARAMETERS -------------------------
signal  Car1_YPOS_OFFSET            : STD_LOGIC_VECTOR (3 downto 0) := (others => '0');
signal  Car1_sprite_bits            : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
---------------------
signal  Car1_XSTART,Car1_YSTART     : STD_LOGIC := '0';
signal  PLAYER_IN_PROGRESS          : INTEGER range 0 to 1;
signal  CAR1_POS_X                  : INTEGER range 0 to 1023 := 250;   -- FIX: was 0 to 250, so moving right went out of range
constant CAR1_POS_Y                 : INTEGER := 250;
---------------------
signal  ENEMY_XSTART,ENEMY_YSTART    : STD_LOGIC := '0';
signal  ENEMY_IN_PROGRESS            : INTEGER range 0 to 1;
signal  ENEMY_POS_X                 : INTEGER range 0 to 1023 := 650;          -- now moves, so a signal
signal  ENEMY_POS_Y                 : INTEGER range 0 to VT_TOTAL - 1 := 150;
signal  enemy_sprite_bits            : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
-------------------- GAME MAP SETTINGS --------------------------------
constant GAMESCREEN_X0      : INTEGER := 75;
constant GAMESCREEN_XSIZE   : INTEGER := 900;
constant GAMESCREEN_Y0      : INTEGER := 15;
constant GAMESCREEN_YSIZE   : INTEGER := 500;
-------------------- RACE LANE WALLS ----------------------------------
-------------------  LEFT SIDE WALLS --------------------
constant INNER_WALL1_SEGMENT_X_END      : INTEGER := 100;
constant INNER_WALL1_SEGMENT_Y_END      : INTEGER := 124;
constant OUTER_WALL1_SEGMENT_X0         : INTEGER := 101;
constant OUTER_WALL1_SEGMENT_X_END      : INTEGER := 110;
signal INNER_WALL1_ON       : STD_LOGIC := '0';
signal OUTER_WALL1_ON       : STD_LOGIC := '0';

constant INNER_WALL2_SEGMENT_X0         : INTEGER := 75;
constant INNER_WALL2_SEGMENT_X_END      : INTEGER := 100;

constant OUTER_WALL2_SEGMENT_X0         : INTEGER := 101;
constant OUTER_WALL2_SEGMENT_X_END      : INTEGER := 110;

constant INNER_WALL2_SEGMENT_Y0         : INTEGER := 125;
constant INNER_WALL2_SEGMENT_Y_END      : INTEGER := 250;
signal INNER_WALL2_ON       : STD_LOGIC := '0';
signal OUTER_WALL2_ON       : STD_LOGIC := '0';


constant INNER_WALL3_SEGMENT_X0         : INTEGER := 75;
constant INNER_WALL3_SEGMENT_X_END      : INTEGER := 100;

constant OUTER_WALL3_SEGMENT_X0         : INTEGER := 101;
constant OUTER_WALL3_SEGMENT_X_END      : INTEGER := 110;

constant INNER_WALL3_SEGMENT_Y0         : INTEGER := 251;
constant INNER_WALL3_SEGMENT_Y_END      : INTEGER := 375;
signal INNER_WALL3_ON       : STD_LOGIC := '0';
signal OUTER_WALL3_ON       : STD_LOGIC := '0';


constant INNER_WALL4_SEGMENT_X0         : INTEGER := 75;
constant INNER_WALL4_SEGMENT_X_END      : INTEGER := 100;

constant OUTER_WALL4_SEGMENT_X0         : INTEGER := 101;
constant OUTER_WALL4_SEGMENT_X_END      : INTEGER := 110;

constant INNER_WALL4_SEGMENT_Y0         : INTEGER := 376;
constant INNER_WALL4_SEGMENT_Y_END      : INTEGER := 500;
signal INNER_WALL4_ON       : STD_LOGIC := '0';
signal OUTER_WALL4_ON       : STD_LOGIC := '0';
-------------------- RIGHT SIDE WALLS -------------------
constant INNER_WALL5_SEGMENT_X0         : INTEGER := 875;
constant INNER_WALL5_SEGMENT_X_END      : INTEGER := 900;

constant INNER_WALL5_SEGMENT_Y0         : INTEGER := 15;
constant INNER_WALL5_SEGMENT_Y_END      : INTEGER := 124;

constant OUTER_WALL5_SEGMENT_X0         : INTEGER := 864;
constant OUTER_WALL5_SEGMENT_X_END      : INTEGER := 874;

constant OUTER_WALL5_SEGMENT_Y0         : INTEGER := 15;
constant OUTER_WALL5_SEGMENT_Y_END      : INTEGER := 124;
signal INNER_WALL5_ON       : STD_LOGIC := '0';
signal OUTER_WALL5_ON       : STD_LOGIC := '0';

constant INNER_WALL6_SEGMENT_X0         : INTEGER := 875;
constant INNER_WALL6_SEGMENT_X_END      : INTEGER := 900;

constant INNER_WALL6_SEGMENT_Y0         : INTEGER := 125;
constant INNER_WALL6_SEGMENT_Y_END      : INTEGER := 250;

constant OUTER_WALL6_SEGMENT_X0         : INTEGER := 864;
constant OUTER_WALL6_SEGMENT_X_END      : INTEGER := 874;

constant OUTER_WALL6_SEGMENT_Y0         : INTEGER := 126;
constant OUTER_WALL6_SEGMENT_Y_END      : INTEGER := 250;
signal INNER_WALL6_ON       : STD_LOGIC := '0';
signal OUTER_WALL6_ON       : STD_LOGIC := '0';


constant INNER_WALL7_SEGMENT_X0         : INTEGER := 875;
constant INNER_WALL7_SEGMENT_X_END      : INTEGER := 900;

constant INNER_WALL7_SEGMENT_Y0         : INTEGER := 251;
constant INNER_WALL7_SEGMENT_Y_END      : INTEGER := 375;

constant OUTER_WALL7_SEGMENT_X0         : INTEGER := 864;
constant OUTER_WALL7_SEGMENT_X_END      : INTEGER := 874;

constant OUTER_WALL7_SEGMENT_Y0         : INTEGER := 252;
constant OUTER_WALL7_SEGMENT_Y_END      : INTEGER := 375;
signal INNER_WALL7_ON       : STD_LOGIC := '0';
signal OUTER_WALL7_ON       : STD_LOGIC := '0';


constant INNER_WALL8_SEGMENT_X0         : INTEGER := 875;
constant INNER_WALL8_SEGMENT_X_END      : INTEGER := 900;

constant INNER_WALL8_SEGMENT_Y0         : INTEGER := 376;
constant INNER_WALL8_SEGMENT_Y_END      : INTEGER := 500;

constant OUTER_WALL8_SEGMENT_X0         : INTEGER := 864;
constant OUTER_WALL8_SEGMENT_X_END      : INTEGER := 874;

constant OUTER_WALL8_SEGMENT_Y0         : INTEGER := 377;
constant OUTER_WALL8_SEGMENT_Y_END      : INTEGER := 500;
signal INNER_WALL8_ON       : STD_LOGIC := '0';
signal OUTER_WALL8_ON       : STD_LOGIC := '0';

-------------------- CAR SIZE AND PLAYER MOVEMENT ---------------------
-- Both renderers use CAR_SCALE. It's a power of two: 0 = 1x (16x16), 1 = 2x (32x32), 2 = 4x (64x64)
constant CAR_SCALE      : NATURAL := 1;
constant CAR_SIZE       : INTEGER := 16 * 2**CAR_SCALE;     -- width/height in pixels
constant PLAYER_SPEED   : INTEGER := 2;                     -- pixels moved per frame while a button is held
-- the road is the black strip between the two white walls; the enemy stays on it
constant ROAD_MIN_X     : INTEGER := OUTER_WALL1_SEGMENT_X_END + 1;
constant ROAD_MAX_X     : INTEGER := OUTER_WALL5_SEGMENT_X0 - CAR_SIZE - 1;
-- the player can scrape the white walls (that counts as a crash) but can't go through them
constant CAR1_MIN_X     : INTEGER := OUTER_WALL1_SEGMENT_X0;
constant CAR1_MAX_X     : INTEGER := OUTER_WALL5_SEGMENT_X_END - CAR_SIZE;
-- SPEED is in 1/16ths of a pixel per frame, like the 8bitworkshop game (speed[7:4] = pixels per frame)
constant TOP_SPEED      : INTEGER := 112;                   -- 7 pixels per frame
constant CRASH_SPEED    : INTEGER := 16;                    -- 1 pixel per frame, what a crash drops you to
constant ENEMY_X_SPEED  : INTEGER := 2;                     -- enemy's sideways speed, pixels per frame


-----------------------------------------------------------------------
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

-- the enemy turns round when its next step would take it off the road.
-- (< and > rather than =, because a step of 2 can jump straight over an exact value)
Enemy_hit_left  <= '1' when (ENEMY_POS_X < ROAD_MIN_X + ENEMY_X_SPEED) else '0';
Enemy_hit_right <= '1' when (ENEMY_POS_X > ROAD_MAX_X - ENEMY_X_SPEED) else '0';
Enemy_hit_edge <= '1' when (Enemy_hit_left = '1' OR Enemy_hit_right = '1') else '0';
----------------------------------------------------------------------------------------------------------

----------------------------          RACE LANE WALLS      -----------------------------------------------
----------------------------  LEFT SIDE WALLS -----------------------------------------------
INNER_WALL1_ON <= '1' when (XPOS >= GAMESCREEN_X0 AND XPOS <= INNER_WALL1_SEGMENT_X_END) AND 
                           (YPOS >= GAMESCREEN_Y0 AND YPOS <= INNER_WALL1_SEGMENT_Y_END)
                       else '0';

OUTER_WALL1_ON <= '1' when (XPOS >= OUTER_WALL1_SEGMENT_X0 AND XPOS <= OUTER_WALL1_SEGMENT_X_END) AND 
                           (YPOS >= GAMESCREEN_Y0 AND YPOS <= INNER_WALL1_SEGMENT_Y_END)
                       else '0';
INNER_WALL1_OUT <= INNER_WALL1_ON;
OUTER_WALL1_OUT <= OUTER_WALL1_ON and not WALL_GAP;


INNER_WALL2_ON <= '1' when (XPOS >= INNER_WALL2_SEGMENT_X0 AND XPOS <= INNER_WALL2_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL2_SEGMENT_Y0 AND YPOS <= INNER_WALL2_SEGMENT_Y_END)
                       else '0';

OUTER_WALL2_ON <= '1' when (XPOS >= OUTER_WALL2_SEGMENT_X0 AND XPOS <= OUTER_WALL2_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL2_SEGMENT_Y0 AND YPOS <= INNER_WALL2_SEGMENT_Y_END)
                       else '0';
INNER_WALL2_OUT <= INNER_WALL2_ON;
OUTER_WALL2_OUT <= OUTER_WALL2_ON and not WALL_GAP;


INNER_WALL3_ON <= '1' when (XPOS >= INNER_WALL3_SEGMENT_X0 AND XPOS <= INNER_WALL3_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL3_SEGMENT_Y0 AND YPOS <= INNER_WALL3_SEGMENT_Y_END)
                       else '0';

OUTER_WALL3_ON <= '1' when (XPOS >= OUTER_WALL3_SEGMENT_X0 AND XPOS <= OUTER_WALL3_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL3_SEGMENT_Y0 AND YPOS <= INNER_WALL3_SEGMENT_Y_END)
                       else '0';
INNER_WALL3_OUT <= INNER_WALL3_ON;
OUTER_WALL3_OUT <= OUTER_WALL3_ON and not WALL_GAP;


INNER_WALL4_ON <= '1' when (XPOS >= INNER_WALL4_SEGMENT_X0 AND XPOS <= INNER_WALL4_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL4_SEGMENT_Y0 AND YPOS <= INNER_WALL4_SEGMENT_Y_END)
                       else '0';

OUTER_WALL4_ON <= '1' when (XPOS >= OUTER_WALL4_SEGMENT_X0 AND XPOS <= OUTER_WALL4_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL4_SEGMENT_Y0 AND YPOS <= INNER_WALL4_SEGMENT_Y_END)
                       else '0';
INNER_WALL4_OUT <= INNER_WALL4_ON;
OUTER_WALL4_OUT <= OUTER_WALL4_ON and not WALL_GAP;
--------------------------------- RIGHT SIDE WALLS -------------------------------------------

INNER_WALL5_ON <= '1' when (XPOS >= INNER_WALL5_SEGMENT_X0 AND XPOS <= INNER_WALL5_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL5_SEGMENT_Y0 AND YPOS <= INNER_WALL5_SEGMENT_Y_END)
                       else '0';

OUTER_WALL5_ON <= '1' when (XPOS >= OUTER_WALL5_SEGMENT_X0 AND XPOS <= OUTER_WALL5_SEGMENT_X_END) AND 
                           (YPOS >= OUTER_WALL5_SEGMENT_Y0 AND YPOS <= OUTER_WALL5_SEGMENT_Y_END)
                       else '0';
INNER_WALL5_OUT <= INNER_WALL5_ON;
OUTER_WALL5_OUT <= OUTER_WALL5_ON and not WALL_GAP;


INNER_WALL6_ON <= '1' when (XPOS >= INNER_WALL6_SEGMENT_X0 AND XPOS <= INNER_WALL6_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL6_SEGMENT_Y0 AND YPOS <= INNER_WALL6_SEGMENT_Y_END)
                       else '0';

OUTER_WALL6_ON <= '1' when (XPOS >= OUTER_WALL6_SEGMENT_X0 AND XPOS <= OUTER_WALL6_SEGMENT_X_END) AND 
                           (YPOS >= OUTER_WALL6_SEGMENT_Y0 AND YPOS <= OUTER_WALL6_SEGMENT_Y_END)
                       else '0';
INNER_WALL6_OUT <= INNER_WALL6_ON;
OUTER_WALL6_OUT <= OUTER_WALL6_ON and not WALL_GAP;


INNER_WALL7_ON <= '1' when (XPOS >= INNER_WALL7_SEGMENT_X0 AND XPOS <= INNER_WALL7_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL7_SEGMENT_Y0 AND YPOS <= INNER_WALL7_SEGMENT_Y_END)
                       else '0';

OUTER_WALL7_ON <= '1' when (XPOS >= OUTER_WALL7_SEGMENT_X0 AND XPOS <= OUTER_WALL7_SEGMENT_X_END) AND 
                           (YPOS >= OUTER_WALL7_SEGMENT_Y0 AND YPOS <= OUTER_WALL7_SEGMENT_Y_END)
                       else '0';
INNER_WALL7_OUT <= INNER_WALL7_ON;
OUTER_WALL7_OUT <= OUTER_WALL7_ON and not WALL_GAP;


INNER_WALL8_ON <= '1' when (XPOS >= INNER_WALL8_SEGMENT_X0 AND XPOS <= INNER_WALL8_SEGMENT_X_END) AND 
                           (YPOS >= INNER_WALL8_SEGMENT_Y0 AND YPOS <= INNER_WALL8_SEGMENT_Y_END)
                       else '0';

OUTER_WALL8_ON <= '1' when (XPOS >= OUTER_WALL8_SEGMENT_X0 AND XPOS <= OUTER_WALL8_SEGMENT_X_END) AND 
                           (YPOS >= OUTER_WALL8_SEGMENT_Y0 AND YPOS <= OUTER_WALL8_SEGMENT_Y_END)
                       else '0';
INNER_WALL8_OUT <= INNER_WALL8_ON;
OUTER_WALL8_OUT <= OUTER_WALL8_ON and not WALL_GAP;

-- The white walls get a 4-line gap every 128 lines, and the gaps slide down the
-- screen as TrackPos goes up, which is what makes it look like you're moving.
-- (Same trick as track_gfx in the 8bitworkshop game, scaled up for a taller screen.)
WALL_GAP <= '1' when (YPOSBUFF(6 downto 2) = TrackPos(6 downto 2)) else '0';

OUTER_WALLS_ON <= (OUTER_WALL1_ON or OUTER_WALL2_ON or OUTER_WALL3_ON or OUTER_WALL4_ON or
                   OUTER_WALL5_ON or OUTER_WALL6_ON or OUTER_WALL7_ON or OUTER_WALL8_ON) and not WALL_GAP;


----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------     SPRITE RENDERER      ----------------------------------------------
----------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------

buttonSync: entity work.btn_sync(RTL)
            port map
            (
                CLKIN => Clock50MHZ,
                BTN => BTN,
                LeftButton => LeftPaddle,
                RightButton => RightPaddle
            );

PaddlePosition: process(Clock50MHZ)
                begin 
                    if rising_edge(Clock50MHZ) then
                        if (frame_tick = '1') then
                            if (LeftPaddle = '1' and CAR1_POS_X >= CAR1_MIN_X + PLAYER_SPEED) then
                                CAR1_POS_X <= CAR1_POS_X - PLAYER_SPEED;
                            elsif (RightPaddle = '1' and CAR1_POS_X <= CAR1_MAX_X - PLAYER_SPEED) then 
                                CAR1_POS_X <= CAR1_POS_X + PLAYER_SPEED;
                            end if;
                        end if;
                    end if;
                end process;
            
playerROM: entity work.car_sprite(RTL)
            port map 
            (
                YPOS_OFFSET =>  Car1_YPOS_OFFSET,
                car_sprite_bits => Car1_sprite_bits
            );

Car1_XSTART <= '1' when (CAR1_POS_X = XPOS) else '0';
Car1_YSTART <= '1' when (CAR1_POS_Y = YPOS) else '0';

enemyROM: entity work.car_sprite(RTL)
            port map 
            (
                YPOS_OFFSET =>  Enemy_OFFSET,
                car_sprite_bits => enemy_sprite_bits
            );
ENEMY_XSTART <= '1' when (ENEMY_POS_X = XPOS) else '0';
ENEMY_YSTART <= '1' when (ENEMY_POS_Y = YPOS) else '0';

SpriteRender: entity work.sprite_renderer(RTL)
                generic map
                (
                    SCALE => CAR_SCALE
                )
                port map
                (
                    CLKIN => Clock50MHZ,
                    LOAD => HSYNC_BUFF,
                    YSTART => Car1_YSTART,
                    XSTART => Car1_XSTART,
                    carROM_ADDR => Car1_YPOS_OFFSET,
                    carROM_BITs => Car1_sprite_bits,
                    carBIT => Car1_sprite_out_i,
                    IN_PROGRESS => PLAYER_IN_PROGRESS
                );




SpriteRender2: entity work.sprite_renderer(RTL)
                generic map
                (
                    SCALE => CAR_SCALE
                )
                port map
                (
                    CLKIN => Clock50MHZ,
                    LOAD => HSYNC_BUFF,
                    YSTART => ENEMY_YSTART,
                    XSTART => ENEMY_XSTART,
                    carROM_ADDR => Enemy_OFFSET,
                    carROM_BITs => enemy_sprite_bits,
                    carBIT => enemy_sprite_out_i,
                    IN_PROGRESS => ENEMY_IN_PROGRESS
                );

-- FIX: the ports were never driven after the renderers moved to the _i signals,
-- so neither car reached TOP_LEVEL
Car1_sprite_out  <= Car1_sprite_out_i;
enemy_sprite_out <= enemy_sprite_out_i;

-- Frame_Collision goes high if the player touches the enemy or a white wall at any
-- point in the frame. RacerMovement reads it on frame_tick (line 600), and VSYNC
-- (lines 601-610) clears it for the next frame.
Collisions: process(Clock50MHZ)
            begin 
                if rising_edge(Clock50MHZ) then 
                    if(Car1_sprite_out_i = '1' AND (enemy_sprite_out_i = '1' OR OUTER_WALLS_ON = '1')) then   -- FIX: all 8 white walls, not just 1 and 5
                        Frame_Collision <= '1';
                    elsif(VSYNC_BUFF = '1') then 
                        Frame_Collision <= '0';
                    end if;
                end if;
            end process;

-- Everything that moves once per frame: the "always @(posedge vsync)" blocks of the
-- 8bitworkshop game. It runs on the pixel clock with frame_tick as the enable rather
-- than using VSYNC as a clock, the same way PaddlePosition does.
RacerMovement: process(Clock50MHZ)
                variable step : INTEGER range 0 to 15;
                begin 
                    if rising_edge(Clock50MHZ) then
                        if (frame_tick = '1') then
                            step := SPEED / 16;                         -- pixels per frame (speed[7:4])

                            -- speed: a crash drops you to CRASH_SPEED, otherwise you speed back up
                            if (Frame_Collision = '1') then
                                SPEED <= CRASH_SPEED;
                            elsif (SPEED < TOP_SPEED) then
                                SPEED <= SPEED + 1;
                            end if;

                            -- the track scrolls down past you
                            TrackPos <= TrackPos + step;

                            -- the enemy slides down the screen at the same rate as the track, as if
                            -- you're overtaking it. After the bottom of the frame it carries on from
                            -- the top (the renderer keeps drawing through vertical blanking, so it
                            -- slides in from above the map rather than popping in).
                            if (ENEMY_POS_Y + step >= VT_TOTAL) then
                                ENEMY_POS_Y <= ENEMY_POS_Y + step - VT_TOTAL;
                            else
                                ENEMY_POS_Y <= ENEMY_POS_Y + step;
                            end if;

                            -- the enemy weaves left and right, turning round at the edges of the road
                            if (enemy_dirction = '0' and Enemy_hit_left = '1') then
                                enemy_dirction <= '1';
                            elsif (enemy_dirction = '1' and Enemy_hit_right = '1') then
                                enemy_dirction <= '0';
                            elsif (enemy_dirction = '1') then
                                ENEMY_POS_X <= ENEMY_POS_X + ENEMY_X_SPEED;
                            else
                                ENEMY_POS_X <= ENEMY_POS_X - ENEMY_X_SPEED;
                            end if;
                        end if;
                    end if;
                end process;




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
    end if;
end process;

big_addr_r <= std_logic_vector(YPOSBUFF(9 downto 3 + BIG_SCALE) & XPOSBUFF(9 downto 3 + BIG_SCALE));
big_glyph  <= FONT_ROM(TO_INTEGER(UNSIGNED(big_data_out(6 downto 0)) & big_ypos_i));
LOGO_ON    <= big_glyph(TO_INTEGER(big_xpos_i));
LOGO_OUT   <= LOGO_ON;
----------------------------------------------------------------------------------------------------------



end architecture RTL;
