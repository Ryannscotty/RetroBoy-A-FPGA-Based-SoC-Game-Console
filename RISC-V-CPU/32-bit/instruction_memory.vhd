
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;
use std.textio.all;
use work.riscv_asm.all;
use work.asm_packet.all;
 
entity instr_mem is
generic
(
    INSTRUC_MEM_HEXFILE     :  STRING := "";
    BITS                    : INTEGER := 6
);
port
(
    CLK          : IN   STD_LOGIC;
    FETCH_EN     : IN   STD_LOGIC;
    FETCHADDR_IN : IN  STD_LOGIC_VECTOR(31 downto 0);
    INSTRUCTIONS : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity instr_mem;
 
architecture RTL of instr_mem is
 
    constant ADDR_BITS : integer := BITS;                          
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
 
    signal memory : RAM_TYPE := init_ram_hex(INSTRUC_MEM_HEXFILE);
 
----------------------------------------------------------------------------------
begin 

----------------------------------------------------------------------------------------
--isALUreg <= '1' when (instructions(6 downto 0) = "0110011") else '0'; -- rd <- rs1 OP rs2
--isALUimm <= '1' when (instructions(6 downto 0) = "0010011") else '0'; -- rd <- rs1 OP Iimm 
--isBranch <= '1' when (instructions(6 downto 0) = "1100011") else '0'; -- if(rs1 OP rs2) PC <-PC+Bimm
--isJALR   <= '1' when (instructions(6 downto 0) = "1100111") else '0'; -- rd <- PC + 4; PC <- rs1 + Iimm 
--isJAL    <= '1' when (instructions(6 downto 0) = "1101111") else '0'; -- rd <- PC + 4; PC <- PC + Jimm
--isAUIPC  <= '1' when (instructions(6 downto 0) = "0010111") else '0'; -- rd <- Uimm
--isLoad   <= '1' when (instructions(6 downto 0) = "0000011") else '0'; -- rd <- mem[rs1 + Iimm]
--isStore  <= '1' when (instructions(6 downto 0) = "0100011") else '0'; -- mem[rs1 + Simm] <- rs2 
--isSYSTEM <= '1' when (instructions(6 downto 0) = "1110011") else '0'; -- special break-point
---------------------------------------------------------------------------------------------------------
---------------------------         TYPES       --------------------------------------------
--U_TYPE <= instructions(31) & instructions(30 downto 12) & (11 downto 0 => '0');
--I_TYPE <= (19 downto 0 => instructions(31)) & instructions(31 downto 20);
--S_TYPE <= (19 downto 0 => instructions(31)) & instructions(31 downto 25) & instructions(11 downto 7);
--B_TYPE <= (19 downto 0 => instructions(31)) & instructions(7) & instructions(30 downto 25) & instructions(11 downto 8) & '0';
--J_TYPE <= (11 downto 0 => instructions(31)) & instructions(19 downto 12) & instructions(20) & instructions(30 downto 21) & '0';

    process(CLK)
    begin 
        if rising_edge(CLK) then 
            if (FETCH_EN = '1') then 
                INSTRUCTIONS <= memory(TO_INTEGER(UNSIGNED(FETCHADDR_IN(ADDR_BITS + 1 downto 2))));
            end if;
        end if;
    end process;


end architecture RTL;
