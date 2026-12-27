library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.addressmap.all;



entity testled_gpio_core is 
port 
(
------------- SYSTEM INPUTS ------------------
    CLKIN       : IN STD_LOGIC;
    RESET       : IN STD_LOGIC;
------------- INPUTS FROM MMIO BRIDGE -----------
    ADDR        : IN STD_LOGIC_VECTOR(4 downto 0);
    WR_Data     : IN STD_LOGIC_VECTOR(31 downto 0);
    WR_EN       : IN STD_LOGIC;
    RD_EN       : IN STD_LOGIC;
------------- INPUTS FROM MMIO CONTROLLER ---------
    TestLeds_CS : IN STD_LOGIC;
------------- OUTPUT TO MMIO CONTROLLER -----------
    ReadData    : OUT STD_LOGIC_VECTOR(31 downto 0);
------------ OUTPUT TO GPIO PINS ------------------
    TestLEDS    : OUT STD_LOGIC_VECTOR(2 downto 0)

);
end entity testled_gpio_core;




architecture rtl of testled_gpio_core is

signal WR_EN_INT    : STD_LOGIC;
signal RD_EN_INT    : STD_LOGIC;
signal LED0_CURRENT_STATE,LED0_NEXT_STATE : STD_LOGIC;

begin

------------------ Decode the control signals -------------------
    WR_EN_INT <= '1' when (TestLeds_CS = '1' AND WR_EN = '1' ) else '0';
    RD_EN_INT <= '1' when (TestLeds_CS = '1' AND RD_EN = '1' ) else '0';

    process(CLKIN)
    begin
        if RISING_EDGE(CLKIN) then 
            if RESET = '1' then 
                LED0_CURRENT_STATE <= '0';
            else
                LED0_CURRENT_STATE <= LED0_NEXT_STATE;
            end if;
        end if;
    end process;

    process(LED0_CURRENT_STATE,WR_EN_INT,ADDR)
    begin 
        LED0_NEXT_STATE <= LED0_CURRENT_STATE;
                if (WR_EN_INT = '1') then
                    if (ADDR = SET_LED0) then -- set led0 
                        LED0_NEXT_STATE <= '1';
                    elsif (ADDR = CLEAR_LED0) then -- clear led0 
                        LED0_NEXT_STATE <= '0';
                    end if;
                end if;
    end process;


----------------- READ DATA FROM ADDR --------------------------
ReadData(0) <=  LED0_CURRENT_STATE when (RD_EN_INT = '1' AND ADDR = READ_LED0)  else '0';  -- "00111" led0 read address 
ReadData(31 downto 1) <= (others => '0');
------------------ SEND TO GPIO PIN ----------------------------
TestLEDS(0) <= LED0_CURRENT_STATE;
TestLEDS(1) <= '0';
TestLEDS(2) <= '0';



end architecture rtl;    
