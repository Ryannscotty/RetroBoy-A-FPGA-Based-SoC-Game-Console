library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dec_pipeline is
port
(
    CLKIN                   : IN STD_LOGIC;
    EN                      : IN STD_LOGIC;
    CLR                     : IN STD_LOGIC := '0';  -- '1' loads a bubble: RESET now, (RESET or FlushD) with a hazard unit
    INSTRUCTION_MEM_IN      : IN STD_LOGIC_VECTOR(31 downto 0);
    PC_IN                   : IN STD_LOGIC_VECTOR(31 downto 0);
    PCPLUS4_IN              : IN STD_LOGIC_VECTOR(31 downto 0);
    INSTRUCTION_MEM_OUT_D   : OUT STD_LOGIC_VECTOR(31 downto 0);
    PC_OUT_D                : OUT STD_LOGIC_VECTOR(31 downto 0);
    PCPLUS4_OUT_D           : OUT STD_LOGIC_VECTOR(31 downto 0)
    
    
);
end entity dec_pipeline;



architecture rtl of dec_pipeline is 

signal STALL_D  : STD_LOGIC := '0';



begin 

    STALL_D <= NOT EN;

    process(CLKIN)
    begin
        if rising_edge(CLKIN) then
            if CLR = '1' then
                INSTRUCTION_MEM_OUT_D <= (others => '0');  -- all zeros decodes as "do nothing" in main_dec
                PC_OUT_D <= (others => '0');
                PCPLUS4_OUT_D <= (others => '0');
            else
                if (STALL_D = '1') then 
                    INSTRUCTION_MEM_OUT_D <= INSTRUCTION_MEM_IN;
                    PC_OUT_D <= PC_IN;
                    PCPLUS4_OUT_D <= PCPLUS4_IN;
                end if;
            end if;
        end if;
    end process;























end architecture rtl;




