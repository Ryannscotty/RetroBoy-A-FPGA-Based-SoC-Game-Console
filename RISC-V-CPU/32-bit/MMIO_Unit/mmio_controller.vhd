library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.addressmap.all;



entity mmio_controller is
port 
(
------------ INPUTS FROM MMIO BRIDGE ------------------
    MMIO_CS                     : IN STD_LOGIC;
    MMIO_Addr_IN                : IN STD_LOGIC_VECTOR(5 downto 0);
------------ INPUTS FROM IO CORE(Read Data) -----------
    TESTLED_CORE_RD_Data        : IN STD_LOGIC_VECTOR(31 downto 0);
-------- OUTPUT TO WRITEBACK PIPELINE ------------------------
    ReadData_OUT                : OUT STD_LOGIC_VECTOR(31 downto 0);
-------- OUTPUTS TO IO CORES --------------------------
    TestLedCore_CS              : OUT STD_LOGIC
);
end entity mmio_controller;




architecture rtl of mmio_controller is



begin

----------------------- WRITE OPERATION -----------------------------------------    
process(MMIO_CS,MMIO_Addr_IN)
begin
    TestLedCore_CS <= '0';
    case (MMIO_Addr_IN) is 
        when TestGPIO_BASE_ADDR(12 downto 7) =>
            if MMIO_CS = '1' then 
                TestLedCore_CS <= '1';
            end if;
        when others =>
    end case;
end process;



--------------------- READ OPERATION ----------------------------------------------



ReadData_OUT <= TESTLED_CORE_RD_Data when (MMIO_Addr_IN = TestGPIO_BASE_ADDR(12 downto 7) AND MMIO_CS = '1') else (others => '0'); 







end architecture rtl;













