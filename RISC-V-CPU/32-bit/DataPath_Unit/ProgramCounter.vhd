library ieee;
use ieee.std_logic_1164.all;


entity program_counter is
port
(
    CLKIN   : IN  STD_LOGIC;
    RST     : IN  STD_LOGIC;                        -- active-high
    STALLF  : IN  STD_LOGIC;
    PC_NEXT : IN  STD_LOGIC_VECTOR(31 downto 0);
    PC      : OUT STD_LOGIC_VECTOR(31 downto 0) := (others => '0')
);
end entity program_counter;

architecture RTL of program_counter is
    
begin


    process(CLKIN, RST)
    begin
        if RST = '1' then
            PC <= (others => '0');                  -- start fetching at address 0
        elsif rising_edge(CLKIN) then
            if (STALLF = '0') then 
                PC <= PC_NEXT;
            end if;
        end if;
    end process;

end architecture RTL;
