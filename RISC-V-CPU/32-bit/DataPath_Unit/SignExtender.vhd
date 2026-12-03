library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity signextender is
port
(
    INSTR_SRC     : IN STD_LOGIC_VECTOR(31 downto 7);
    ImmSrc  : IN STD_LOGIC_VECTOR(2 downto 0);
    ImmExt  : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity signextender;

architecture RTL of signextender is

begin

    process(INSTR_SRC,ImmSrc)
    begin 
        case ImmSrc is 
            -- I-TYPE --
            when "000" => 
                ImmExt <= (19 downto 0 => INSTR_SRC(31)) & INSTR_SRC(31 downto 20);
            -- S-TYPE --
            when "001" => 
                ImmExt <= (19 downto 0 => INSTR_SRC(31)) & INSTR_SRC(31 downto 25) & INSTR_SRC(11 downto 7);
            -- B-TYPE --
            when "010" =>
                ImmExt <= (19 downto 0 => INSTR_SRC(31)) & INSTR_SRC(7) & INSTR_SRC(30 downto 25) & INSTR_SRC(11 downto 8) & '0';
            -- J-TYPE --
            when "011" =>
                ImmExt <= (11 downto 0 => INSTR_SRC(31)) & INSTR_SRC(19 downto 12) & INSTR_SRC(20) & INSTR_SRC(30 downto 21) & '0';
            when "100" =>
            -- U-TYPE --
                ImmExt <= INSTR_SRC(31 downto 12) & X"000";
            when others =>
                ImmExt <= (others => '0');
        end case;
    end process;
    
end architecture RTL;
