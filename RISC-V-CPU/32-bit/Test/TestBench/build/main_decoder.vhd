library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity main_dec is
port 
(
    OP          : IN STD_LOGIC_VECTOR(6 downto 0);
    RESULTSrc   : OUT STD_LOGIC_VECTOR(1 downto 0);
    MEM_WR      : OUT STD_LOGIC;
    ALUSrc      : OUT STD_LOGIC;
    JALR_SEL    : OUT STD_LOGIC;
    IMMSrc      : OUT STD_LOGIC_VECTOR(2 downto 0);
    ALU_OP      : OUT STD_LOGIC_VECTOR(2 downto 0);
    BRANCH_OUT  : OUT STD_LOGIC;
    JUMP_OUT    : OUT STD_LOGIC;
    REG_WR      : OUT STD_LOGIC
);
end entity main_dec;


architecture RTL of main_dec is 

signal BRANCH,JUMP       : STD_LOGIC := '0';

begin 


    process(OP)
    begin 
             -- defaults ("do nothing"); each opcode overrides what it uses
            REG_WR    <= '0';
            IMMSrc    <= "000";
            ALUSrc    <= '0';
            MEM_WR    <= '0';
            RESULTSrc <= "00";
            BRANCH    <= '0';
            ALU_OP    <= "000";
            JUMP      <= '0';
        case (OP) is 
            when "0000011" => -- I-TYPE instruction
                REG_WR <= '1';
                IMMSrc <= "000";
                ALUSrc <= '1';
                MEM_WR <= '0';
                RESULTSrc <= "01";
                BRANCH <= '0';
                ALU_OP <= "000";
                JUMP <= '0';
            when "0100011" => -- S-TYPE instruction
                REG_WR <= '0';
                IMMSrc <= "001";
                ALUSrc <= '1';
                MEM_WR <= '1';
                BRANCH <= '0';
                ALU_OP <= "000";
                JUMP <= '0';
            when "0110011" => -- R-Type (ALU) instruction
                REG_WR <= '1';
                ALUSrc <= '0';
                MEM_WR <= '0';
                RESULTSrc <= "00";
                BRANCH <= '0';
                ALU_OP <= "010";
                JUMP <= '0';
            when "1100011" => -- B-TYPE instruction
                REG_WR <= '0';
                IMMSrc <= "010";
                ALUSrc <= '0';
                MEM_WR <= '0';
                BRANCH <= '1';
                ALU_OP <= "001";
                JUMP <= '0';
            when "0010011" => -- ALU I-TYPE instruction
                REG_WR <= '1';
                IMMSrc <= "000";
                ALUSrc <= '1';
                MEM_WR <= '0';
                RESULTSrc <= "00";
                BRANCH <= '0';
                ALU_OP <= "010";
                JUMP <= '0';
            when "1101111" => -- jal (jump and link) instruction
                REG_WR <= '1';
                IMMSrc <= "011";
                MEM_WR <= '0';
                RESULTSrc <= "10";
                BRANCH <= '0';
                JUMP <= '1';
            when "1100111" => -- jalr (jump and link register) instruction
                REG_WR <= '1';
                IMMSrc <= "000";
                MEM_WR <= '0';
                ALUSrc <= '1';
                RESULTSrc <= "10";
                ALU_OP <= "000";
                BRANCH <= '0';
                JUMP <= '1';
            when "0110111" => -- lui (load upper imm) 
                REG_WR <= '1'; --- write to rd 
                ALUSrc <= '1'; -- sign extender choosen
                ALU_OP <= "011"; -- LUI instruction
                IMMSrc <= "100"; -- U - TYPE instruction
                RESULTSrc <= "00"; -- ALU Result 
            when "0010111" => -- auipc (add upper imm to PC)
                REG_WR <= '1'; --- write to rd
                ALUSrc <= '1'; -- SrcB = U-type immediate
                ALU_OP <= "100"; -- AUIPC: ALU computes PC + imm (DataPath_Top makes SrcA the PC)
                RESULTSrc <= "00"; -- ALU Result
                IMMSrc <= "100"; -- U - TYPE instruction
            when "1110011" => -- ecall / ebreak 
            when others => null;

        end case;
    end process;

--********* TODO: FIX PCSrc, These need to be implemented in the EXECUTE PIPEPINE Section *************--
--PCSrc <= (JUMP OR (ZERO AND BRANCH));
JUMP_OUT <= JUMP;
BRANCH_OUT <= BRANCH;
---------------------------------------------------------------------------------------------------------

JALR_SEL <= '1' when OP = "1100111" else '0'; 

end architecture RTL;
