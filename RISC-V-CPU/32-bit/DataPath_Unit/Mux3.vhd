library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity mux3 is
port
(
    RESULT_Src      : IN STD_LOGIC_VECTOR(1 downto 0);
    ALU_RESULT      : IN STD_LOGIC_VECTOR(31 downto 0);
    READ_MEM_DATA   : IN STD_LOGIC_VECTOR(31 downto 0);
    PCPLus4         : IN STD_LOGIC_VECTOR(31 downto 0);
--    PCTarget        : IN STD_LOGIC_VECTOR(31 downto 0);
    RESULT_OUT      : OUT STD_LOGIC_VECTOR(31 downto 0)   
);
end entity mux3;

architecture RTL of mux3 is 

begin

    process(RESULT_Src,ALU_RESULT,READ_MEM_DATA,PCPLus4)
    begin 

        case (RESULT_Src) is 

            when "00" =>
                RESULT_OUT <= ALU_RESULT;
            when "01" =>
                RESULT_OUT <= READ_MEM_DATA;
            when "10" =>
                RESULT_OUT <= PCPLus4;
            when OTHERS =>
                RESULT_OUT <= ALU_RESULT; -- "11" is unused; assigning here keeps it from inferring a latch
        end case;
    end process;

end architecture RTL;
