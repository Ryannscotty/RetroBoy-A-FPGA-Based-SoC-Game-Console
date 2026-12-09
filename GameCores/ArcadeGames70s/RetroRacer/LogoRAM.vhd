library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity logoram is
    generic
    (
        constant ADDR_WIDTH : INTEGER;
        constant DATA_WIDTH : INTEGER
    );
    port
    (
        CLKIN       : IN std_logic;
        W_E         : IN std_logic;
        ADDR_W      : IN std_logic_vector(ADDR_WIDTH - 1 downto 0);
        ADDR_R      : IN std_logic_vector(ADDR_WIDTH - 1 downto 0);
        DATA_IN     : IN std_logic_vector(DATA_WIDTH - 1 downto 0);
        DATA_OUT    : OUT std_logic_vector(DATA_WIDTH - 1 downto 0)
    );

end entity logoram;


architecture RTL of logoram is
    type ram_type is array (0 to 2**ADDR_WIDTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal BRAM : ram_type := (others => (others => '0'));
    attribute ram_style : STRING;
    attribute ram_style of BRAM : signal is "block";
    signal addr_read_buff : std_logic_vector(ADDR_WIDTH - 1 downto 0) := (others => '0');
    
begin

    process(CLKIN)
    begin
        if rising_edge(CLKIN) then 
            if W_E = '1' then 
                BRAM(to_integer(unsigned(ADDR_W))) <= DATA_IN;
            end if;
            addr_read_buff <= ADDR_R;
        end if;
    end process;

DATA_OUT <= BRAM(to_integer(unsigned(addr_read_buff)));

end architecture RTL;
