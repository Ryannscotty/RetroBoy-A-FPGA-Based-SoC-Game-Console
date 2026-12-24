library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;




entity loadextender is 
port
(
    raw_word     : IN STD_LOGIC_VECTOR(31 downto 0);
    addr_WB     : IN STD_LOGIC_VECTOR(1 downto 0);
    funct3_WB   : IN STD_LOGIC_VECTOR(2 downto 0);
    ReadData    : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity loadextender;




architecture rtl of loadextender is 

signal rd_byte   : STD_LOGIC_VECTOR(7 downto 0);
signal rd_half   : STD_LOGIC_VECTOR(15 downto 0); 

begin 


    with addr_WB(1 downto 0) select
        rd_byte <= raw_word(7 downto 0)   when "00",
                   raw_word(15 downto 8)  when "01",
                   raw_word(23 downto 16) when "10",
                   raw_word(31 downto 24) when others;

    rd_half <= raw_word(31 downto 16) when addr_WB(1) = '1' else raw_word(15 downto 0);

    process(funct3_WB, raw_word, rd_byte, rd_half)
    begin
        case funct3_WB is
            when "000"  => ReadData <= STD_LOGIC_VECTOR(RESIZE(SIGNED(rd_byte), 32));    -- lb:  sign-extend
            when "001"  => ReadData <= STD_LOGIC_VECTOR(RESIZE(SIGNED(rd_half), 32));    -- lh:  sign-extend
            when "100"  => ReadData <= STD_LOGIC_VECTOR(RESIZE(UNSIGNED(rd_byte), 32));  -- lbu: zero-extend
            when "101"  => ReadData <= STD_LOGIC_VECTOR(RESIZE(UNSIGNED(rd_half), 32));  -- lhu: zero-extend
            when others => ReadData <= raw_word;                                             -- lw
        end case;
    end process;



end architecture rtl;
