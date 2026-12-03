
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;
use std.textio.all;
 
 
entity instr_mem is
port
(
    PC           : IN  STD_LOGIC_VECTOR(31 downto 0);
    INSTRUCTIONS : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity instr_mem;
 
architecture RTL of instr_mem is
---------------------------------------------------------------------------------
------------------ RISCV INSTRUCTIONS -------------------------------------------
----------  10 BASE ISA ---------------
--signal isALUreg     : STD_LOGIC := '0';
--signal isALUimm     : STD_LOGIC := '0';
--signal isBranch     : STD_LOGIC := '0';
--signal isJALR       : STD_LOGIC := '0';
--signal isJAL        : STD_LOGIC := '0';
--signal isAUIPC      : STD_LOGIC := '0';
--signal isLUI        : STD_LOGIC := '0';
--signal isLoad       : STD_LOGIC := '0';
--signal isStore      : STD_LOGIC := '0';
--signal isSYSTEM     : STD_LOGIC := '0';
-----------------------------------------------
---------- TYPE INSTRUCTIONS ------------------
--signal R_TYPE       : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
--signal I_TYPE       : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
--signal S_TYPE       : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
--signal B_TYPE       : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
--signal U_TYPE       : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
--signal J_TYPE       : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
-------- SOURCE AND DESTINATION REGISTERS -----
--signal rs1ID        : STD_LOGIC_VECTOR(4 downto 0) := instructions(19 downto 15);
--signal rs2ID        : STD_LOGIC_VECTOR(4 downto 0) := instructions(24 downto 20);
--signal rdID         : STD_LOGIC_VECTOR(4 downto 0) := instructions(11 downto 7);
------------  FUNCTION CODES  -----------------
--signal funct3       : STD_LOGIC_VECTOR(2 downto 0) := instructions(14 downto 12);
--signal funct7       : STD_LOGIC_VECTOR(6 downto 0) := instructions(31 downto 25);

------------- MEM TEST ------------------------
 
    constant ADDR_BITS : integer := 6;                          -- 2**6 = 64 words
    type RAM_TYPE is array (0 to 2**ADDR_BITS - 1) of STD_LOGIC_VECTOR(31 downto 0);
 
---------------------- GET MEMORY FROM FILE FUNCTION ---------------------------
    -- One 8-digit hex word per line. Words not in the file stay 0.
    impure function init_ram_hex(file_name : string) return RAM_TYPE is
        file txt_file        : text open read_mode is file_name;
        variable text_line   : line;
        variable ram_content : RAM_TYPE := (others => (others => '0'));
        variable i           : integer := 0;
    begin
        while not endfile(txt_file) and i <= RAM_TYPE'high loop
            readline(txt_file, text_line);
            if text_line'length > 0 then                        -- skip blank lines
                hread(text_line, ram_content(i));
                i := i + 1;
            end if;
        end loop;
        return ram_content;
    end function;
--------------------------------------------------------------------------------
 
    signal memory : RAM_TYPE := init_ram_hex("TestBench/RAMTEST.txt");
 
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

 
INSTRUCTIONS <= memory(TO_INTEGER(UNSIGNED(PC(ADDR_BITS + 1 downto 2))));



end architecture RTL;
