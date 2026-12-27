library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Explicitly include the Xilinx unisim library to use the hardware BUFG primitives
library unisim;
use unisim.vcomponents.all;



entity basys3_wrapper is
generic
(
    INSTRUC_MEM_HEXFILE : STRING := "/home/rscott/Desktop/RetroBoy-GameConsole/RetroBoy-A-FPGA-Based-SoC-Game-Console/RISC-V-CPU/32-bit/Test/TestBench/Mock_Instructions/instructmem.hex";
    DATA_MEM_HEXFILE    : STRING := "/home/rscott/Desktop/RetroBoy-GameConsole/RetroBoy-A-FPGA-Based-SoC-Game-Console/RISC-V-CPU/32-bit/Test/TestBench/Mock_Instructions/datamem.hex";
    BITS    : INTEGER := 12
);
port
(
------------ SYSTEM INPUTS -----------------------
    CLKIN   : IN STD_LOGIC;
    RESET   : IN STD_LOGIC; -- reset will be an external button toggle
------------ IO CORES ----------------------------
    TESTLED : OUT STD_LOGIC_VECTOR(2 downto 0)
);
end entity basys3_wrapper;



architecture rtl of basys3_wrapper is

signal mhz_50_div,MHZ_50    : STD_LOGIC := '0';
signal mhz_5_div,MHZ_5    : STD_LOGIC := '0';
signal mhz_1_div,MHZ_1    : STD_LOGIC := '0';
signal counter_1MHZ : NATURAL range 0 to 49 := 0;
signal counter_5MHZ : NATURAL range 0 to 9 := 0;
constant CLK_MHZ_1  : INTEGER := 49;
constant CLK_MHZ_5  : INTEGER := 9;
constant CLK_MHZ_50  : INTEGER := 1;
signal por_cnt      : UNSIGNED(3 downto 0) := (others => '0');
signal RST          : STD_LOGIC := '1';   -- power-on reset: high from configuration until por_cnt reaches 10
signal CPU_RESET    : STD_LOGIC;          -- reset seen by the CPU: power-on reset OR the BTNC button

-------------------- reset ------------------------------
signal reset_meta,reset_stable  : STD_LOGIC;

begin


------------------------ RESET GENERATION -----------------------------------

process(CLKIN)
begin 
    if RISING_EDGE(CLKIN) then 
        reset_meta <= RESET;
        reset_stable <= reset_meta;
    end if;
end process;

-----------------  POWER-ON RESET: holds RST high for the first 10 CPU clocks --------------------------------
process(MHZ_50)
begin
    if rising_edge(MHZ_50) then
        if por_cnt /= 10 then
            por_cnt <= por_cnt + 1;
            RST     <= '1';
        else
            RST     <= '0';
        end if;
    end if;
end process;

-------------------------  CLOCK GENERATION ---------------------------------
    process(CLKIN)
    begin 
        if RISING_EDGE(CLKIN) then
                counter_1MHZ <= counter_1MHZ + 1;
                if counter_1MHZ = CLK_MHZ_1 then
                    mhz_1_div <= NOT mhz_1_div;
                    counter_1MHZ <= 0;
                end if;
        end if;
    end process;


    process(CLKIN)
    begin 
        if RISING_EDGE(CLKIN) then
                counter_5MHZ <= counter_5MHZ + 1;
                if counter_5MHZ = CLK_MHZ_5 then
                    mhz_5_div <= NOT mhz_5_div;
                    counter_5MHZ <= 0;
                end if;
        end if;
    end process;


    process(CLKIN)
    begin 
        if RISING_EDGE(CLKIN) then
            mhz_50_div <= NOT mhz_50_div;
        end if;
    end process;
-- Xilinx Global Clock Buffer Instantiations
-- This pulls the logic signals onto low-skew, dedicated hardware routing paths.
CLOCK_BUFFER : BUFG
port map 
(
    I => mhz_50_div,
    O => MHZ_50
);

CPU_RESET <= RST or reset_stable;

---------------------- RISC-V CPU PLUG-IN ----------------------------------

CPU: entity work.retroboycpu
        generic map
        (
            INSTRUC_MEM_HEXFILE => INSTRUC_MEM_HEXFILE,
            DATA_MEM_HEXFILE => DATA_MEM_HEXFILE,
            BITS => BITS
        )
        port map
        (
            CLK => MHZ_50,
            RESET => CPU_RESET,
            TestLedS => TESTLED
        );







end architecture rtl;





