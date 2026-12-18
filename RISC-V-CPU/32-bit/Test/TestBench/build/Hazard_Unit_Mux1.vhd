library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity hazard_unit_mux1 is
port 
(
------------------- INPUTS -----------------------------
    ForwardA_E  : IN STD_LOGIC_VECTOR(1 downto 0);
    RD1         : IN STD_LOGIC_VECTOR(31 downto 0);
    WB_Result   : IN STD_LOGIC_VECTOR(31 downto 0);
    ALUResult   : IN STD_LOGIC_VECTOR(31 downto 0);
------------------ OUTPUT ------------------------------
    SRCA        : OUT STD_LOGIC_VECTOR(31 downto 0)

);
end entity hazard_unit_mux1;







architecture rtl of hazard_unit_mux1 is




begin



    process(ForwardA_E,RD1,WB_Result,ALUResult)
    begin 
        case (ForwardA_E) is
            when "00" => 
                SRCA <= RD1;
            when "01" =>
                SRCA <= WB_Result;
            when "10" =>
                SRCA <= ALUResult;
            when others =>                      -- "11" (unused): no forwarding
                SRCA <= RD1;
        end case;
    end process;




end architecture rtl;    

