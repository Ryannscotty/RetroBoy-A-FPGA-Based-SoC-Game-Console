library ieee;
use ieee.std_logic_1164.all;


entity program_counter is
port
(
    CLKIN   : IN  STD_LOGIC;
    RST     : IN  STD_LOGIC;                        -- active-high
    EN      : IN  STD_LOGIC;
    PC_NEXT : IN  STD_LOGIC_VECTOR(31 downto 0);
    PC      : OUT STD_LOGIC_VECTOR(31 downto 0) := (others => '0')
);
end entity program_counter;

architecture RTL of program_counter is
    signal STALL_F : STD_LOGIC := '0';
begin

    STALL_F <= NOT EN;

    process(CLKIN, RST)
    begin
        if RST = '1' then
            PC <= (others => '0');                  -- start fetching at address 0
        elsif rising_edge(CLKIN) then
            if (STALL_F = '1') then 
                PC <= PC_NEXT;
            end if;
        end if;
    end process;

end architecture RTL;
