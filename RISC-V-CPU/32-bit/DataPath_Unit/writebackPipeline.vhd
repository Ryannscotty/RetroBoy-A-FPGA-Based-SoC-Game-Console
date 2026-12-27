library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity wb_pipeline is
port
(
    CLK                 : IN STD_LOGIC;
    CLR                 : IN STD_LOGIC;  -- map to RESET (later: RESET or flush); '0' if left unconnected
    IsIOFlag            : IN STD_LOGIC;
-------------- INPUTS ---------------------------------------
    RegWrite_WB_IN      : IN STD_LOGIC;
    ResultSRC_WB_IN     : IN STD_LOGIC_VECTOR(1 downto 0);
    ALUResult_WB_IN     : IN STD_LOGIC_VECTOR(31 downto 0);
    ALUResult_WB_BITS   : IN STD_LOGIC_VECTOR(1 downto 0);
    MMIO_RD_WB_IN       : IN STD_LOGIC_VECTOR(31 downto 0);
    RD_WB_IN            : IN STD_LOGIC_VECTOR(4 downto 0);
    PCPLUS4_WB_IN       : IN STD_LOGIC_VECTOR(31 downto 0);
    FUNCT3_MEM_IN       : IN STD_LOGIC_VECTOR(2 downto 0);
------------- OUTPUTS ---------------------------------------
    RegWrite_WB_OUT     : OUT STD_LOGIC;
    IsIOFlag_OUT        : OUT STD_LOGIC;
    ResultSRC_WB_OUT    : OUT STD_LOGIC_VECTOR(1 downto 0);
    ALUResult_WB_OUT    : OUT STD_LOGIC_VECTOR(31 downto 0);
    ALUResult_WB_BITS_OUT   : OUT STD_LOGIC_VECTOR(1 downto 0);
    MMIO_RD_WB_OUT      : OUT STD_LOGIC_VECTOR(31 downto 0);
    RD_WB_OUT           : OUT STD_LOGIC_VECTOR(4 downto 0);
    FUNCT3_WB_OUT       : OUT STD_LOGIC_VECTOR(2 downto 0);
    PCPLUS4_WB_OUT      : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity wb_pipeline;



architecture rtl of wb_pipeline is

begin

    process(CLK)
    begin
        if rising_edge(CLK) then
            ------------ CONTROL BIT: cleared by CLR, so a cleared stage writes no register ----------
            if CLR = '1' then
                RegWrite_WB_OUT <= '0';
            else
                RegWrite_WB_OUT <= RegWrite_WB_IN;
            end if;
            ------------ DATA FIELDS: loaded every edge (no reset, no enable) ------------------------
            -- Their value in a cleared stage does not matter, because RegWrite_WB_OUT is '0'.
            IsIOFlag_OUT          <= IsIOFlag;
            ResultSRC_WB_OUT      <= ResultSRC_WB_IN;
            ALUResult_WB_OUT      <= ALUResult_WB_IN;
            MMIO_RD_WB_OUT        <= MMIO_RD_WB_IN;       -- MMIO controller read data (combinational in Memory)
            RD_WB_OUT             <= RD_WB_IN;
            PCPLUS4_WB_OUT        <= PCPLUS4_WB_IN;
            ALUResult_WB_BITS_OUT <= ALUResult_WB_BITS;
            FUNCT3_WB_OUT         <= FUNCT3_MEM_IN;
        end if;
    end process;

end architecture rtl;
