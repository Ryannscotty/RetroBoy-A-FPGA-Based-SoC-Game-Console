library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity mem_pipeline is
port 
(
    CLK                                     : IN STD_LOGIC;
    CLR                                     : IN STD_LOGIC := '0';  -- '1' loads a bubble (RESET)
------------------ INPUT ------------------------------------------------------
    Register_Write_Enable_EXE_IN            : IN STD_LOGIC;
    ResultSrc_EXE_IN                        : IN STD_LOGIC_VECTOR(1 downto 0);
    Memory_Write_Enable_EXE_IN              : IN STD_LOGIC;
    ALUResult_EXE_IN                        : IN STD_LOGIC_VECTOR(31 downto 0);
    WriteData_MEM_IN                        : IN STD_LOGIC_VECTOR(31 downto 0); --- also WriteDataE
    RD_EXE_OUT_IN                           : IN STD_LOGIC_VECTOR(4 downto 0);
    PCPLUS4_OUT_D_IN                        : IN STD_LOGIC_VECTOR(31 downto 0);
    Funct3_EXE_IN                           : IN STD_LOGIC_VECTOR(2 downto 0);
------------------ OUTPUTS -------------------------------------------------------
    Register_Write_Enable_MEM_OUT           : OUT STD_LOGIC;
    ResultSrc_MEM_OUT                       : OUT STD_LOGIC_VECTOR(1 downto 0);
    Memory_Write_Enable_MEM_OUT             : OUT STD_LOGIC;
    ALUResult_MEM_OUT                       : OUT STD_LOGIC_VECTOR(31 downto 0);
    WriteData_MEM_OUT                       : OUT STD_LOGIC_VECTOR(31 downto 0); 
    RD_MEM_OUT                              : OUT STD_LOGIC_VECTOR(4 downto 0);
    PCPLUS4_MEM_OUT                         : OUT STD_LOGIC_VECTOR(31 downto 0);
    Funct3_MEM_OUT                          : OUT STD_LOGIC_VECTOR(2 downto 0)   -- load/store size, to the data memory

);
end entity mem_pipeline;



architecture rtl of mem_pipeline is




begin


    process(CLK)
    begin
        if rising_edge(CLK) then
            ------------ CONTROL BITS: cleared by CLR, so a cleared stage writes nothing ------------
            if CLR = '1' then
                Register_Write_Enable_MEM_OUT <= '0';
                Memory_Write_Enable_MEM_OUT <= '0';
            else
                Register_Write_Enable_MEM_OUT <= Register_Write_Enable_EXE_IN;
                Memory_Write_Enable_MEM_OUT <= Memory_Write_Enable_EXE_IN;
            end if;
            ------------ DATA FIELDS: loaded every edge (no reset, no enable) ------------------------
            -- Their value in a cleared stage does not matter, because both write enables are '0'.
            ResultSrc_MEM_OUT <= ResultSrc_EXE_IN;
            ALUResult_MEM_OUT <= ALUResult_EXE_IN;
            WriteData_MEM_OUT <= WriteData_MEM_IN;
            RD_MEM_OUT <= RD_EXE_OUT_IN;
            PCPLUS4_MEM_OUT <= PCPLUS4_OUT_D_IN;
            Funct3_MEM_OUT <= Funct3_EXE_IN;
        end if;
    end process;














end architecture rtl;
