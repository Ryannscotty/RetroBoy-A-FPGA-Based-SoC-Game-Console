library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity exe_pipeline is
port
(
    CLK                              : IN STD_LOGIC;
    CLR                              : IN STD_LOGIC;  -- '1' loads a bubble: RESET now, (RESET or FlushE) with a hazard unit
    RESET                            : IN STD_LOGIC;
----------- INPUTS FROM CONTROL UNIT DECODE STAGE PIPELINE ----------
    ResultSrc_DEC_IN                 : IN STD_LOGIC_VECTOR(1 downto 0);
    Memory_Write_Enable_DEC_IN       : IN STD_LOGIC;
    JUMP_DEC_IN                      : IN STD_LOGIC;
    BRANCH_DEC_IN                    : IN STD_LOGIC;
    ALUSrc_DEC_IN                    : IN STD_LOGIC;
    Register_Write_Enable_DEC_IN     : IN STD_LOGIC;
    JALR_SEL_DEC_IN                  : IN STD_LOGIC;
    Funct7_out_DEC_IN                : IN STD_LOGIC;
    ALUControl_DEC_IN                : IN STD_LOGIC_VECTOR(4 downto 0);
    Funct3_DEC_IN                    : IN STD_LOGIC_VECTOR(2 downto 0);  -- load/store size (instr 14:12)

----------- INPUTS FROM REGISTER FILE -------------------------------
    RD1_IN          : IN STD_LOGIC_VECTOR(31 downto 0);
    RD2_IN          : IN STD_LOGIC_VECTOR(31 downto 0);
----------- INPUTS FROM FETCH PIPELINE -------------------------------
    PC_DEC_IN       : IN STD_LOGIC_VECTOR(31 downto 0);
    RD_DEC_IN       : IN STD_LOGIC_VECTOR(4 downto 0);
    PCPlus4_DEC_IN  : IN STD_LOGIC_VECTOR(31 downto 0);
----------- INPUTS FROM FETCH PIPELINE -------------------------------
    ImmExt_IN       : IN STD_LOGIC_VECTOR(31 downto 0);
--------------------- OUTPUTS TO EXECUTE PIPELINE --------------------
    RD1_EXE_OUT     : OUT STD_LOGIC_VECTOR(31 downto 0);
    RD2_EXE_OUT     : OUT STD_LOGIC_VECTOR(31 downto 0);
    PC_EXE_OUT      : OUT STD_LOGIC_VECTOR(31 downto 0);
    RD_EXE_OUT      : OUT STD_LOGIC_VECTOR(4 downto 0);
    ImmExt_EXE_OUT  : OUT STD_LOGIC_VECTOR(31 downto 0);
    PCPlus4_EXE_OUT : OUT STD_LOGIC_VECTOR(31 downto 0);
    ResultSrc_EXE_OUT                 : OUT STD_LOGIC_VECTOR(1 downto 0);
    Memory_Write_Enable_EXE_OUT       : OUT STD_LOGIC;
    JUMP_EXE_OUT                      : OUT STD_LOGIC;
    BRANCH_EXE_OUT                    : OUT STD_LOGIC;
    ALUSrc_EXE_OUT                    : OUT STD_LOGIC;
    Register_Write_Enable_EXE_OUT     : OUT STD_LOGIC;
    JALR_SEL_EXE_OUT                  : OUT STD_LOGIC;
    Funct7_out_EXE_OUT                : OUT STD_LOGIC;
    ALUControl_EXE_OUT                : OUT STD_LOGIC_VECTOR(4 downto 0);
    Funct3_EXE_OUT                    : OUT STD_LOGIC_VECTOR(2 downto 0);
-------------------- INPUTS FROM EXECUTE STAGE PIPELINE ----------------------------
    RS1_D           : IN STD_LOGIC_VECTOR(4 downto 0);
    RS2_D           : IN STD_LOGIC_VECTOR(4 downto 0);
-------------------- OUTPUTS TO HARZARD UNIT ---------------------------------------
    RS1_E           : OUT STD_LOGIC_VECTOR(4 downto 0);
    RS2_E           : OUT STD_LOGIC_VECTOR(4 downto 0)

);
end entity exe_pipeline;




architecture rtl of exe_pipeline is

begin


process(CLK)
begin

    if rising_edge(CLK) then
        if CLR = '1' OR RESET = '1' then
            RD1_EXE_OUT <= (others => '0');
            RD2_EXE_OUT <= (others => '0');
            PC_EXE_OUT <= (others => '0');
            RD_EXE_OUT <= (others => '0');
            ImmExt_EXE_OUT <= (others => '0');
            PCPlus4_EXE_OUT <= (others => '0');
            ResultSrc_EXE_OUT <= (others => '0');
            Memory_Write_Enable_EXE_OUT <= '0';
            JUMP_EXE_OUT <= '0';
            BRANCH_EXE_OUT <= '0';
            ALUSrc_EXE_OUT <= '0';
            Register_Write_Enable_EXE_OUT <= '0';
            JALR_SEL_EXE_OUT <= '0';
            Funct7_out_EXE_OUT <= '0';
            ALUControl_EXE_OUT <= (others => '0');
            Funct3_EXE_OUT <= (others => '0');
            RS1_E       <= (others => '0');
            RS2_E       <= (others => '0');
        else
            RD1_EXE_OUT <= RD1_IN;
            RD2_EXE_OUT <= RD2_IN;
            PC_EXE_OUT <= PC_DEC_IN;
            RD_EXE_OUT <= RD_DEC_IN;
            ImmExt_EXE_OUT <= ImmExt_IN;
            PCPlus4_EXE_OUT <= PCPlus4_DEC_IN;
            ResultSrc_EXE_OUT <= ResultSrc_DEC_IN;
            Memory_Write_Enable_EXE_OUT <= Memory_Write_Enable_DEC_IN;
            JUMP_EXE_OUT <= JUMP_DEC_IN;
            BRANCH_EXE_OUT <= BRANCH_DEC_IN;
            ALUSrc_EXE_OUT <= ALUSrc_DEC_IN;
            Register_Write_Enable_EXE_OUT <= Register_Write_Enable_DEC_IN;
            JALR_SEL_EXE_OUT <= JALR_SEL_DEC_IN;
            Funct7_out_EXE_OUT <= Funct7_out_DEC_IN;
            ALUControl_EXE_OUT <= ALUControl_DEC_IN;
            Funct3_EXE_OUT <= Funct3_DEC_IN;
            RS1_E       <= RS1_D;
            RS2_E       <= RS2_D;
        end if;
    end if;
end process;

end architecture rtl;





