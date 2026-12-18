library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity hazard_unit_mux2 is
port
(
-------------- INPUTS --------------------------------
    ForwardB_E      : IN STD_LOGIC_VECTOR(1 downto 0);
    RD2             : IN STD_LOGIC_VECTOR(31 downto 0);
    WB_Result       : IN STD_LOGIC_VECTOR(31 downto 0);
    ALUResult       : IN STD_LOGIC_VECTOR(31 downto 0);
---------------- OUTPUTS ------------------------------
    RD2_MUX2_IN     : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity hazard_unit_mux2;





architecture rtl of hazard_unit_mux2 is




begin




    process(ForwardB_E,RD2,WB_Result,ALUResult)
    begin 
        case (ForwardB_E) is
            when "00" =>
                RD2_MUX2_IN <= RD2;
            when "01" => 
                RD2_MUX2_IN <= WB_Result;
            when "10" =>
                RD2_MUX2_IN <= ALUResult;
            when others =>                      -- "11" (unused): no forwarding
                RD2_MUX2_IN <= RD2;
        end case;
    end process;







end architecture rtl;


