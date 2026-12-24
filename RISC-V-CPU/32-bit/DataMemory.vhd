library ieee;
library std;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;
use std.textio.all;
use work.riscv_asm.all;
use work.asm_packet.all;
-- Data memory with byte and halfword access (RV32I loads and stores).
--   FUNCT3 (instr 14:12): 000 lb/sb, 001 lh/sh, 010 lw/sw, 100 lbu, 101 lhu
-- Accesses are assumed to be aligned (halfwords on even addresses, words on
-- multiples of 4), which is what the compiler produces.
entity data_mem is
    generic
    (
        DATA_MEM_HEXFILE         : STRING := "";
        BITS                     : INTEGER := 6
    );
    port
    (
        CLKIN           : IN STD_LOGIC;
        MEM_WR_EN       : IN STD_LOGIC;
        FUNCT3          : IN STD_LOGIC_VECTOR(2 downto 0);
        ALU_RESULT_ADDR : IN STD_LOGIC_VECTOR(31 downto 0);
        WR_DATA         : IN STD_LOGIC_VECTOR(31 downto 0);
        RD              : OUT STD_LOGIC_VECTOR(31 downto 0)
    );
end entity data_mem;



architecture RTL of data_mem is

------------- MEM TEST ------------------------
 
    constant ADDR_BITS : integer := BITS;                          -- 2**6 = 64 words
    type RAM_TYPE is array (0 to 2**ADDR_BITS - 1) of STD_LOGIC_VECTOR(31 downto 0);
 
---------------------- GET MEMORY FROM FILE FUNCTION ---------------------------
    -- One 8-digit hex word per line. Words not in the file stay 0.
    impure function init_ram_hex(file_name : string) return RAM_TYPE is
        file txt_file        : text;
        variable text_line   : line;
        variable ram_content : RAM_TYPE := (others => (others => '0'));
        variable i           : integer := 0;
    begin
        if file_name = "" then                                  -- no file: all zeros
            return ram_content;
        end if;
        file_open(txt_file, file_name, read_mode);
        while not endfile(txt_file) and i <= RAM_TYPE'high loop
            readline(txt_file, text_line);
            if text_line'length > 0 then                        -- skip blank lines
                hread(text_line, ram_content(i));
                i := i + 1;
            end if;
        end loop;
        file_close(txt_file);
        return ram_content;
    end function;
--------------------------------------------------------------------------------
    signal memory : RAM_TYPE := init_ram_hex(DATA_MEM_HEXFILE);

    signal word_addr : INTEGER range 0 to 2**ADDR_BITS - 1;   -- which 32-bit word
    signal word      : STD_LOGIC_VECTOR(31 downto 0);         -- that word, as stored
    signal rd_byte   : STD_LOGIC_VECTOR(7 downto 0);          -- byte picked by address bits 1:0
    signal rd_half   : STD_LOGIC_VECTOR(15 downto 0);         -- halfword picked by address bit 1
    signal byte_en   : STD_LOGIC_VECTOR(3 downto 0);          -- bytes a store writes
    signal wr_lanes  : STD_LOGIC_VECTOR(31 downto 0);         -- store data copied into the byte lanes
 
----------------------------------------------------------------------------------
begin 

    word_addr <= to_integer(UNSIGNED(ALU_RESULT_ADDR(ADDR_BITS + 1 downto 2)));

    ----------------------------- STORES: sb / sh / sw -----------------------------
    process(FUNCT3, ALU_RESULT_ADDR, WR_DATA)
    begin
        case FUNCT3(1 downto 0) is
            when "00" =>                                    -- sb: one byte
                wr_lanes <= WR_DATA(7 downto 0) & WR_DATA(7 downto 0) &
                            WR_DATA(7 downto 0) & WR_DATA(7 downto 0);
                case ALU_RESULT_ADDR(1 downto 0) is
                    when "00"   => 
                        byte_en <= "0001";
                    when "01"   => 
                        byte_en <= "0010";
                    when "10"   => 
                        byte_en <= "0100";
                    when others => 
                        byte_en <= "1000";
                end case;
            when "01" =>                                    -- sh: one halfword
                wr_lanes <= WR_DATA(15 downto 0) & WR_DATA(15 downto 0);
                if ALU_RESULT_ADDR(1) = '1' then
                    byte_en <= "1100";
                else
                    byte_en <= "0011";
                end if;
            when others =>                                  -- sw: the whole word
                wr_lanes <= WR_DATA;
                byte_en  <= "1111";
        end case;
    end process;
---------------------------------------------------------------------------------------------
    process(CLKIN) 
    begin 
        if rising_edge(CLKIN) then 
            if (MEM_WR_EN = '1') then 
                for i in 0 to 3 loop
                    if byte_en(i) = '1' then
                        memory(word_addr)(8*i + 7 downto 8*i) <= wr_lanes(8*i + 7 downto 8*i);
                    end if;
                end loop;
            end if;
            word <= memory(word_addr);
        end if;
    end process;

    RD <= word;
    ----------------------- LOADS: lb / lh / lw / lbu / lhu ------------------------
   -- word <= memory(word_addr);

--    with ALU_RESULT_ADDR(1 downto 0) select
--        rd_byte <= word(7 downto 0)   when "00",
--                   word(15 downto 8)  when "01",
--                   word(23 downto 16) when "10",
--                   word(31 downto 24) when others;

--    rd_half <= word(31 downto 16) when ALU_RESULT_ADDR(1) = '1' else word(15 downto 0);

--    process(FUNCT3, word, rd_byte, rd_half)
--    begin
--        case FUNCT3 is
--            when "000"  => RD <= STD_LOGIC_VECTOR(RESIZE(SIGNED(rd_byte), 32));    -- lb:  sign-extend
--            when "001"  => RD <= STD_LOGIC_VECTOR(RESIZE(SIGNED(rd_half), 32));    -- lh:  sign-extend
--            when "100"  => RD <= STD_LOGIC_VECTOR(RESIZE(UNSIGNED(rd_byte), 32));  -- lbu: zero-extend
--            when "101"  => RD <= STD_LOGIC_VECTOR(RESIZE(UNSIGNED(rd_half), 32));  -- lhu: zero-extend
--            when others => RD <= word;                                             -- lw
--        end case;
--    end process;


end architecture RTL;
