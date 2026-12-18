library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity wb_pipeline is
port
(
    CLK                 : IN STD_LOGIC;
    CLR                 : IN STD_LOGIC := '0';  -- map to RESET (later: RESET or flush); '0' if left unconnected
-------------- INPUTS ---------------------------------------
    RegWrite_WB_IN      : IN STD_LOGIC;
    ResultSRC_WB_IN     : IN STD_LOGIC_VECTOR(1 downto 0);
    ALUResult_WB_IN     : IN STD_LOGIC_VECTOR(31 downto 0);
    DataMem_RD_WB_IN    : IN STD_LOGIC_VECTOR(31 downto 0);
    RD_WB_IN            : IN STD_LOGIC_VECTOR(4 downto 0);
    PCPLUS4_WB_IN       : IN STD_LOGIC_VECTOR(31 downto 0);
------------- OUTPUTS ---------------------------------------
    RegWrite_WB_OUT     : OUT STD_LOGIC;
    ResultSRC_WB_OUT    : OUT STD_LOGIC_VECTOR(1 downto 0);
    ALUResult_WB_OUT    : OUT STD_LOGIC_VECTOR(31 downto 0);
    DataMem_RD_WB_OUT   : OUT STD_LOGIC_VECTOR(31 downto 0);
    RD_WB_OUT           : OUT STD_LOGIC_VECTOR(4 downto 0);
    PCPLUS4_WB_OUT      : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity wb_pipeline;



architecture rtl of wb_pipeline is

begin

    process(CLK)
    begin
        if rising_edge(CLK) then
            if CLR = '1' then
                RegWrite_WB_OUT <= '0';                 -- a cleared stage writes no register
            else
                RegWrite_WB_OUT   <= RegWrite_WB_IN;
                ResultSRC_WB_OUT  <= ResultSRC_WB_IN;
                ALUResult_WB_OUT  <= ALUResult_WB_IN;
                DataMem_RD_WB_OUT <= DataMem_RD_WB_IN;  -- data memory read in the Memory stage
                RD_WB_OUT         <= RD_WB_IN;
                PCPLUS4_WB_OUT    <= PCPLUS4_WB_IN;
            end if;
        end if;
    end process;

end architecture rtl;
