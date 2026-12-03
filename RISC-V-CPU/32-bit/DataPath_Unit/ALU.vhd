library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity alu is
port
(
    SrcA        : IN STD_LOGIC_VECTOR(31 downto 0);
    SrcB        : IN STD_LOGIC_VECTOR(31 downto 0);
    ALUControl  : IN STD_LOGIC_VECTOR(4 downto 0);
    Funct7_IN   : IN STD_LOGIC;
    ALUResult   : OUT STD_LOGIC_VECTOR(31 downto 0);
    Zero        : OUT STD_LOGIC
);
end entity alu;

architecture RTL of alu is 
--------------------------------------------------------------------------------
-- RV32I ALU
--
-- ALUControl is the 5-bit code from alu_dec. Funct7_IN = '1' picks SUB
-- instead of ADD and SRA instead of SRL.
--
--   ALUControl   operation   result
--   00000        ADD / SUB   SrcA + SrcB, or SrcA - SrcB
--   00001        XOR         SrcA xor SrcB
--   00010        OR          SrcA or SrcB
--   00011        AND         SrcA and SrcB
--   00100        SLL         SrcA shifted left by SrcB(4 downto 0)
--   00101        SRL / SRA   SrcA shifted right by SrcB(4 downto 0),
--                            zero fill (SRL) or sign fill (SRA)
--   00110        SLT         1 if SrcA < SrcB as signed numbers, else 0
--   00111        SLTU        1 if SrcA < SrcB as unsigned numbers, else 0
--   01000        ADD         address for loads, stores and jalr
--   01010-01111  branches    beq, bne, blt, bge, bltu, bgeu
--   10010        LUI         SrcB, passed straight through
--
-- For the branch codes, Result is 0 (so Zero = '1') when the branch is taken.
----------------------------------------------------------------------------------
--------------------------------------------------------------------------------
signal Result       : STD_LOGIC_VECTOR(31 downto 0);
signal shamt        : INTEGER range 0 to 31;
--------------------------------------------------------------------------------


begin

shamt <= TO_INTEGER(UNSIGNED(SrcB(4 downto 0)));
-------------------------------------------------------------------------------------
    process(SrcA,SrcB,ALUControl,Funct7_IN,shamt)
    begin

        Result <= (others => '0');

        case ALUControl is 

            when "00000" => -- ADD / SUB 

                if ( Funct7_IN = '1' ) then

                    Result <= STD_LOGIC_VECTOR(UNSIGNED(SrcA) - UNSIGNED(SrcB));

                else

                    Result <= STD_LOGIC_VECTOR(UNSIGNED(SrcA) + UNSIGNED(SrcB)); 

                end if;

            when "00001" => -- XOR  

                Result <= SrcA XOR SrcB;

            when "00010" => -- OR

                Result <= SrcA OR SrcB;

            when "00011" => -- AND

                Result <= SrcA AND SrcB;

            when "00100" => -- SLL / SLLi 

                Result <= STD_LOGIC_VECTOR(SHIFT_LEFT(UNSIGNED(SrcA),shamt));

            when "00101" => -- SRL / SRA  &  SRLi / SRAi

                if(Funct7_IN = '1') then

                    Result <= STD_LOGIC_VECTOR(SHIFT_RIGHT(SIGNED(SrcA),shamt));
                else 
                    Result <= STD_LOGIC_VECTOR(SHIFT_RIGHT(UNSIGNED(SrcA),shamt));
                end if;

            when "00110" => -- SLT (signed) 

                if (SIGNED(SrcA) < SIGNED(SrcB)) then 
                    Result <= X"00000001";
                else 
                    Result <= X"00000000";
                end if;

            when "00111" => -- SLTU (UNSIGNED)

                if(UNSIGNED(SrcA) < UNSIGNED(SrcB)) then 
                    Result <= X"00000001";
                else 
                    Result <= X"00000000";
                end if;

            when "01000" => -- LW / SW 

                    Result <= STD_LOGIC_VECTOR(UNSIGNED(SrcA) + UNSIGNED(SrcB));

            when "01001" =>
            when "01010" => -- BEQ

                if (SrcA = SrcB) then 
                    Result <= X"00000000";
                else
                    Result <= X"00000001";
                end if;

            when "01011" => -- BNE

                if (SrcA /= SrcB) then 
                    Result <= X"00000000";
                else
                    Result <= X"00000001";
                end if;

            when "01100" => -- BLT 

                if (SIGNED(SrcA) < SIGNED(SrcB)) then 
                    Result <= X"00000000";
                else
                    Result <= X"00000001";
                end if;

            when "01101" => -- BGE

                if (SIGNED(SrcA) >= SIGNED(SrcB)) then 
                    Result <= X"00000000";
                else
                    Result <= X"00000001";
                end if;

            when "01110" => -- BLTU

                if (UNSIGNED(SrcA) < UNSIGNED(SrcB)) then 
                    Result <= X"00000000";
                else
                    Result <= X"00000001";
                end if;

            when "01111" => -- BGEU

                if (UNSIGNED(SrcA) >= UNSIGNED(SrcB)) then
                    Result <= X"00000000";
                else
                    Result <= X"00000001";
                end if;           
            when "10000" => -- JAL
            when "10001" => -- JALR
            when "10010" => -- LUI

                Result <= SrcB;

            when "10011" => -- AUIPC
                Result <= STD_LOGIC_VECTOR(UNSIGNED(SrcA) + UNSIGNED(SrcB));
            when "10100" => -- ECALL
            when "10101" => -- EBREAK

            when others =>  

        end case;
    end process;



------------------------------------------------------------------------------------------------
ALUResult <= Result;

Zero <= '1' when (Result = X"00000000") else '0';


end architecture RTL;
