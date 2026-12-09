library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity two_digit_decode_counter is
    port
    (
        CLK     : IN STD_LOGIC;
        RESET   : IN STD_LOGIC;
        D_INC   : IN STD_LOGIC;
        D_CLR   : IN STD_LOGIC;

        Dig0    : OUT STD_LOGIC_VECTOR(3 downto 0);
        Dig1    : OUT STD_LOGIC_VECTOR(3 downto 0)
    );
end entity two_digit_decode_counter;


architecture RTL of two_digit_decode_counter is

signal Dig0_Reg,Dig1_Reg    : UNSIGNED(3 downto 0) := (others => '0');
signal Dig0_next,Dig1_next  : UNSIGNED(3 downto 0) := (others => '0');
begin

    --- keep track of current and next state ------
    process(CLK,RESET)
    begin
        if RESET = '1' then
            Dig0_Reg <= (others => '0');
            Dig1_Reg <= (others => '0');
        elsif rising_edge(CLK) then
            Dig0_Reg <= Dig0_next;
            Dig1_Reg <= Dig1_next;
        end if;
    end process;
---------------------------------------------------


------ digit increment logic circuits --------------
    process(D_INC,D_CLR,Dig0_Reg,Dig1_Reg)
    begin
        Dig0_next <= Dig0_Reg;
        Dig1_next <= Dig1_Reg;
        if (D_CLR = '1') then 
            Dig0_next <= (others => '0');
            Dig1_next <= (others => '0');
        elsif (D_INC = '1') then
            if Dig0_Reg = 9 then 
                Dig0_next <= (others => '0');
                if Dig1_Reg = 9 then 
                    Dig1_next <= (others => '0');
                else
                    Dig1_next <= Dig1_reg + 1;
                end if;
            else
                Dig0_next <= Dig0_Reg + 1;
            end if;
        end if;
    end process;
---------------------------------------------------

Dig0 <= STD_LOGIC_VECTOR(Dig0_Reg);
Dig1 <= STD_LOGIC_VECTOR(Dig1_Reg);
    
end architecture RTL;
