-- VGA Controller: screen settings 1024 X 600 resolution 
--
--
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Explicitly include the Xilinx unisim library to use the hardware BUFG primitives
library unisim;
use unisim.vcomponents.all;

entity VGA_Controller is
    generic
    (
    -------------- Horinzontal ScanLine parameters ---------------------
    HT_Active_Area : integer := 1024;
    HT_Front_Porch : integer := 40;
    HT_Back_Porch  : integer := 88;
    HT_Sync_Pulse  : integer := 104;
    -------------------------------------------------------------------
    --------------- Vertical ScanLine Parameters ----------------------
    VT_Active_Area : integer := 600;
    VT_Front_Porch : integer := 1;
    VT_Back_Porch  : integer := 69;
    VT_Sync_Pulse  : integer := 10
    -------------------------------------------------------------------
     -------------- Horinzontal ScanLine parameters ---------------------
    --HT_Active_Area : integer := 640;
    --HT_Front_Porch : integer := 16;
    --HT_Back_Porch  : integer := 48;
    --HT_Sync_Pulse  : integer := 96;
    -------------------------------------------------------------------
    --------------- Vertical ScanLine Parameters ----------------------
    --VT_Active_Area : integer := 480;
    --VT_Front_Porch : integer := 10;
    --VT_Back_Porch  : integer := 29;
    --VT_Sync_Pulse  : integer := 2
    -------------------------------------------------------------------
    );
    port
    (
        CLKIN : in std_logic;
        Hsync,Vsync,out_clk,status_led,Video_Out : out std_logic;
        --RGB    : out STD_LOGIC_VECTOR(2 downto 0);
        X_Pos,Y_Pos : out integer range 0 to 4095 -- 12-bit length 
    );
end VGA_Controller;

architecture RTL of VGA_Controller is
    -------------- Horinzontal ScanLine parameters ---------------------
    constant HT_Sync_Start : integer := (HT_Active_Area + HT_Front_Porch);
    constant HT_Sync_End   : integer := (HT_Active_Area + HT_Front_Porch + HT_Sync_Pulse);
    constant HT_Max        : integer := (HT_Active_Area + HT_Back_Porch + HT_Front_Porch + HT_Sync_Pulse - 1);
    signal HT_Pos_Const : integer range 0 to HT_Max := 0; 
    signal hsync_buffer : std_logic := '0';
    -------------------------------------------------------------------
    signal RGB_BUFF : std_logic_vector(2 downto 0) := "000";
    --------------- Vertical ScanLine Parameters ----------------------

    constant VT_Sync_Start : integer := (VT_Active_Area + VT_Front_Porch);
    constant VT_Sync_End   : integer := (VT_Active_Area + VT_Front_Porch + VT_Sync_Pulse);
    constant VT_Max        : integer := (VT_Active_Area + VT_Back_Porch + VT_Front_Porch + VT_Sync_Pulse - 1);
    signal VT_Pos_Const : integer range 0 to VT_Max := 0;
    signal vsync_buffer : std_logic := '0';
    signal Video_ON : std_logic := '0';
    -------------------------------------------------------------------
    signal hz1_counter : unsigned(24 downto 0) := (others => '0');
    -- Raw logic signals from the counter
    signal mhz_50_div, mhz_25_div : std_logic := '0'; 
    
    ----------------------------------------------------------------
    -- 2. INTERNAL SIGNALS
    ----------------------------------------------------------------
    signal xpos_i,ypos_i : integer range 0 to 4095 := 0; 
    signal MHZ_50, MHZ_25 : std_logic := '0';
    signal rst : std_logic := '0';
    
begin

--------------------------- Clock Generation & Buffering -----------------------------------------
    process(CLKIN, rst)
    begin
        if rst = '1' then
           hz1_counter <= (others => '0');
        elsif rising_edge(CLKIN) then
            mhz_50_div <= NOT mhz_50_div;
            hz1_counter <= hz1_counter + 1;
        end if;
    end process;
   
    -- Xilinx Global Clock Buffer Instantiations
    -- This pulls the logic signals onto low-skew, dedicated hardware routing paths.
    BUFG_50 : BUFG
    port map (
        I => mhz_50_div,
        O => MHZ_50
    );

    BUFG_25 : BUFG
    port map (
        I => mhz_25_div,
        O => MHZ_25
    );
-------------------------- Horinzontal Position Counter -----------------------------------------
    process(MHZ_50)
    begin
        if rising_edge(MHZ_50) then
            if (HT_Pos_Const = HT_Max) then
                HT_Pos_Const <= 0;
            else
                HT_Pos_Const <= HT_Pos_Const + 1;
            end if;
        end if;
    end process;

    ------ Horinzontal sync ----------
    process(MHZ_50)
    begin
        if rising_edge(MHZ_50) then
            if ((HT_POS_Const >= HT_Sync_Start AND HT_POS_Const < HT_Sync_End)) then
                hsync_buffer <= '1';
            else
                hsync_buffer <= '0';
            end if;
        end if;
    end process;
--------------------------------------------------------------------------------------------------


------------------------- Vertical Position Counter ---------------------------------------------
    process(MHZ_50)
    begin
        if rising_edge(MHZ_50) then
            if (HT_Pos_Const = HT_Max) then
                if (VT_Pos_Const = VT_Max) then
                    VT_Pos_Const <= 0;
                else
                    VT_Pos_Const <= VT_Pos_Const + 1;
                end if;
            end if;
        end if;
    end process;

    ------ Vertical sync ----------
    process(MHZ_50)
    begin
        if rising_edge(MHZ_50) then
            if (VT_Pos_Const >= VT_Sync_Start AND VT_Pos_Const < VT_Sync_End) then
                vsync_buffer <= '1';
            else
                vsync_buffer <= '0';
            end if;
        end if;
    end process;
-------------------------------------------------------------------------------------------------

----------------------------------- Display Control Logic ---------------------------------------
    process(MHZ_50)
    begin
        if rising_edge(MHZ_50) then
            if (HT_Pos_Const <= HT_Active_Area - 1 AND VT_POS_Const <= VT_Active_Area - 1) then
                Video_ON <= '1';
            else
                Video_ON <= '0';
            end if;
            
            xpos_i <= HT_Pos_Const;
            ypos_i <= VT_Pos_Const;

        end if;
    end process;
     ------------------- Settings for 1024 x 600 -----------------------------------------------------
       -- Only enable video during your true 1024x600 physical resolution boundaries
    --Video_ON <= '1' when (HT_Pos_Const < 1024) and (VT_POS_Const < 600) else '0';
---------------------------------- Output Pixel Position ----------------------------------------
    process(MHZ_50)
    begin
        if rising_edge(MHZ_50) then
            if (Video_ON = '1') then
                RGB_BUFF <= "001";
            else
            	RGB_BUFF <= "000";
            end if;
        end if;
    end process;
    
---------------------------- Port Outputs ------------------------------------------------------------------------
    Video_Out  <= Video_ON;
    Hsync      <= hsync_buffer;
    Vsync      <= vsync_buffer;
    X_Pos      <= xpos_i;
    Y_Pos      <= ypos_i;
    --RGB		<= RGB_BUFF;
    out_clk    <= MHZ_50;
    status_led <= hz1_counter(24);
 -------------------------------------------------------------------------------------------------------------------
 
end RTL;
