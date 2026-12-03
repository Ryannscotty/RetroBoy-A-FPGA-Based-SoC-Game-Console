library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity alu_dec is
port
(
    OP_BIT_5    : IN STD_LOGIC;
    Funct7      : IN STD_LOGIC_VECTOR(6 downto 0);
    Funct3      : IN STD_LOGIC_VECTOR(2 downto 0);
    ALU_OP_IN   : IN STD_LOGIC_VECTOR(2 downto 0);
    Funct7_out  : OUT STD_LOGIC;
    ALU_CTRL    : OUT STD_LOGIC_VECTOR(4 downto 0)
);
end entity alu_dec;


architecture RTL of alu_dec is

--signal combined     : STD_LOGIC_VECTOR(1 downto 0) := (OP_BIT_5 & Funct7(5));
signal Funct7_i     : STD_LOGIC;

begin

    Funct7_i <= Funct7(5);

    process(ALU_OP_IN,Funct3,Funct7_i,OP_BIT_5)
    begin 
        
        ALU_CTRL   <= "01000";   -- default: plain add
        Funct7_out <= '0';         -- default: no SUB or SRA

        case (ALU_OP_IN) is
            when "000" => -- load & Store INSTRUCTIONS

                    ALU_CTRL <= "01000"; -- LW/SW

            when "001" => -- Branch TYPE INSTRUCTION
                case (Funct3) is
                        when "000" =>
                            ALU_CTRL <= "01010"; -- beq
                        when "001" =>
                            ALU_CTRL <= "01011"; -- bne
                        when "100" =>
                            ALU_CTRL <= "01100"; -- blt
                        when "101" =>
                            ALU_CTRL <= "01101"; -- bge
                        when "110" =>
                            ALU_CTRL <= "01110"; -- bltu
                        when "111" =>
                            ALU_CTRL <= "01111"; -- bgeu
                        when others => null;
                end case;
            when "010" => -- R-TYPE INSTRUCTIONS
                case (Funct3) is
                        when "000" => -- ADD / SUB INSTRUCTION

                            if (Funct7_i = '1' AND OP_BIT_5 = '1') then
                                Funct7_out <= '1'; -- SUBTRACT operation
                            else 
                                Funct7_out <= '0';
                            end if;

                            ALU_CTRL <= "00000"; -- ALU ADD / SUB 

                        when "001" => -- SLL 

                            ALU_CTRL <= "00100";

                        when "010" => -- SLT INSTRUCTION

                            ALU_CTRL <= "00110";

                        when "011" => -- SLTU INSTRUCTION

                            ALU_CTRL <= "00111";

                        when "100" => -- XOR INSTRUCTION

                            ALU_CTRL <= "00001";

                        when "101" => -- SRL / SRA INSTRUCTION

                            if(Funct7_i = '1') then
                                Funct7_out <= '1';
                            else
                                Funct7_out <= '0';
                            end if;

                            ALU_CTRL <= "00101";

                        when "110" => -- OR INSTRUCTION

                            ALU_CTRL <= "00010";

                        when "111" => -- AND INSTRUCTION

                            ALU_CTRL <= "00011";
                        when others => null;
                end case;
            when "011" => -- LUI INSTRUCTION

                ALU_CTRL <= "10010";

            when "100" => -- AUIPC INSTRUCTION

               ALU_CTRL <= "10011"; 
            when others => null;
                
        end case;
    end process;


end architecture RTL;
