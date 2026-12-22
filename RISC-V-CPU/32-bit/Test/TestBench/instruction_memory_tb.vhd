library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_textio.all;
use std.textio.all;


entity instruction_mem is
end entity instruction_mem;

architecture sim of instruction_mem is
    signal CLK     : STD_LOGIC := '0';
    signal RST     : STD_LOGIC := '1';
    signal RUNNING : BOOLEAN   := TRUE;
    signal PC      : STD_LOGIC_VECTOR(31 downto 0);
    signal PC_NEXT : STD_LOGIC_VECTOR(31 downto 0);
    signal INSTR   : STD_LOGIC_VECTOR(31 downto 0);
    signal STALLF   : STD_LOGIC;
begin

    CLK     <= not CLK after 5 ns when RUNNING else '0';
    RST     <= '1', '0' after 12 ns;
    RUNNING <= FALSE after 200 ns;                  -- stops the clock, ending the simulation

    U_ADDER : entity work.adder1
        port map (PC => PC, PC_NEXT => PC_NEXT);

    U_PC : entity work.program_counter
        port map (CLKIN => CLK,STALLF => '0',RST => RST, PC_NEXT => PC_NEXT, PC => PC);

    U_IMEM : entity work.instr_mem
        port map (PC => PC, INSTRUCTIONS => INSTR);

    -- print the instruction fetched at each clock edge
    process(CLK)
        variable L : line;
    begin
        if rising_edge(CLK) and RST = '0' then
            write(L, string'("PC = "));
            hwrite(L, PC);
            write(L, string'("   INSTRUCTION = "));
            hwrite(L, INSTR);
            writeline(output, L);
        end if;
    end process;

end architecture sim;
