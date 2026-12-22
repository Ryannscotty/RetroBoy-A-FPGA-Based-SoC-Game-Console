library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity reg_file is
port
(   
    CLKIN       : IN STD_LOGIC;
    nRST        : IN STD_LOGIC;
    rs1         : IN STD_LOGIC_VECTOR(4 downto 0); -- A1
    rs2         : IN STD_LOGIC_VECTOR(4 downto 0); -- A2
    rd          : IN STD_LOGIC_VECTOR(4 downto 0); -- A3
    WD3         : IN STD_LOGIC_VECTOR(31 downto 0); 
    WE3         : IN STD_LOGIC;
------------------------------------------------------
    RD1         : OUT STD_LOGIC_VECTOR(31 downto 0);
    RD2         : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity reg_file;


architecture RTL of reg_file is

type ARRAY_TYPE is array (0 to 31) of STD_LOGIC_VECTOR(31 downto 0);
signal Registers    : ARRAY_TYPE;
begin


    process(CLKIN,nRST) 
    begin 
        if (nRST = '0') then 
            for i in 0 to 31 loop 
                Registers(i) <= (others => '0');
            end loop;
        elsif falling_edge(CLKIN) then 
            if (WE3 = '1' AND rd /= "00000") then 
                Registers(TO_INTEGER(UNSIGNED(rd))) <= WD3;
            end if;
        end if;
    end process;

    RD1 <= Registers(TO_INTEGER(UNSIGNED(rs1)));
    RD2 <= Registers(TO_INTEGER(UNSIGNED(rs2)));


end architecture RTL;
