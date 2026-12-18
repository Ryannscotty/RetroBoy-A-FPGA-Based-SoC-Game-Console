library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity control_unit_top is
port
(
----------------------      INPUTS      ---------------------------------
    INSTRUCTION_MEMORY_DEC_IN   : IN STD_LOGIC_VECTOR(31 downto 0);
---------------------       OUTPUTS     ---------------------------------
    BRANCH                  : OUT STD_LOGIC;
    JUMP                    : OUT STD_LOGIC;
    ResultSrc               : OUT STD_LOGIC_VECTOR(1 downto 0);
    Memory_Write_Enable     : OUT STD_LOGIC;
    ALUSrc                  : OUT STD_LOGIC;
    ImmSrc                  : OUT STD_LOGIC_VECTOR(2 downto 0);
    Register_Write_Enable   : OUT STD_LOGIC;
    JALR_SEL                : OUT STD_LOGIC;
    Funct7_out              : OUT STD_LOGIC;
    ALUControl              : OUT STD_LOGIC_VECTOR(4 downto 0)
);
end entity control_unit_top;



architecture rtl of control_unit_top is

    signal ALU_OP_BUF       : STD_LOGIC_VECTOR(2 downto 0) := "000";

begin




Main_Decoder: entity work.main_dec(RTL)
            port map
            (
                OP => INSTRUCTION_MEMORY_DEC_IN(6 downto 0),
                ResultSrc => ResultSrc,
                MEM_WR => Memory_Write_Enable,
                JUMP_OUT => JUMP,
                BRANCH_OUT => BRANCH,
                ALUSrc => ALUSrc,
                JALR_SEL => JALR_SEL,
                IMMSrc => ImmSrc,
                ALU_OP => ALU_OP_BUF,
                REG_WR => Register_Write_Enable

            );

ALU_Decoder: entity work.alu_dec(RTL)
            port map
            (
            --------------------- INPUTS --------------------------
                OP_BIT_5 => INSTRUCTION_MEMORY_DEC_IN(5),
                Funct7  => INSTRUCTION_MEMORY_DEC_IN(31 downto 25),
                Funct3  => INSTRUCTION_MEMORY_DEC_IN(14 downto 12),
                ALU_OP_IN => ALU_OP_BUF,
            --------------------- OUTPUTS ------------------------
                Funct7_out => Funct7_out,
                ALU_CTRL => ALUControl
            );


end architecture rtl;
