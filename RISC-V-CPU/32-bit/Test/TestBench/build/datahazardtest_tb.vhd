library ieee;
use ieee.std_logic_1164.all;
use work.riscv_asm.all;     -- register names: s2, s7, s8, s9
use work.print_pkg.all;

entity datahazardtest_tb is
end entity datahazardtest_tb;




architecture rtl of datahazardtest_tb is

-- s8_forwarding.txt holds this program, already in machine code:
--   addi s4, zero, 5      s4 = 5
--   addi s5, zero, 7      s5 = 7
--   addi s3, zero, 0      s3 = 0
--   addi t6, zero, 0      t6 = 0
--   addi t2, zero, -1     t2 = FFFFFFFF
--   add  s8, s4, s5       s8 = 5 + 7 = 0000000C
--   sub  s2, s8, s3       s8 - 0           = s8
--   or   s9, t6, s8       0 or s8          = s8
--   and  s7, s8, t2       s8 and FFFFFFFF  = s8
-- So each of the last four results is s8 as that instruction saw it, and all
-- four should be 0000000C. If a forward is missing, that instruction gets the
-- old s8 instead (00000000 here).
--
-- RunSimulationSuite.py copies data files into build/ (where the simulator
-- runs), so the file name alone is enough.
constant IMEM_FILE   : STRING := "asmpacket.txt";
constant S8_EXPECTED : STD_LOGIC_VECTOR(31 downto 0) := x"0000000C";

signal INT_CLK      : STD_LOGIC := '0';
signal RESET        : STD_LOGIC := '1';
constant MHZ_5      : time := 200 ns;


begin

--------------------------- CLK -------------------------------------------
    process
    begin
        INT_CLK <= '0';
        wait for MHZ_5 / 2;
        INT_CLK <= '1';
        wait for MHZ_5 / 2;
    end process;

    RESET <= '1', '0' after 2 * MHZ_5;      -- reset for the first two cycles

-------------------------- DUT --------------------------------------------
    dut: entity work.datahazardtest
        generic map
        (
            INSTRUC_MEM_HEXFILE => IMEM_FILE,
            DATA_MEM_HEXFILE    => ""       -- no loads, so no data file
        )
        port map
        (
            CLKIN         => INT_CLK,
            RESET         => RESET,
            WriteBack_OUT => OPEN
        );

------------------- WATCH s8 ----------------------------------------------
-- Once a cycle, look at the instruction in the Memory stage: its ALU result
-- is the s8 it used. Also note which forward the instruction in Execute gets
-- for s8; one cycle later that instruction is the one in Memory.
Test: process
    alias RD_M     is << signal .datahazardtest_tb.dut.RD_MEM_INT        : STD_LOGIC_VECTOR(4 downto 0) >>;
    alias RESULT_M is << signal .datahazardtest_tb.dut.ALURes_INT        : STD_LOGIC_VECTOR(31 downto 0) >>;
    alias RS1_E    is << signal .datahazardtest_tb.dut.RS1_EXE_INT       : STD_LOGIC_VECTOR(4 downto 0) >>;
    alias RS2_E    is << signal .datahazardtest_tb.dut.RS2_EXE_INT       : STD_LOGIC_VECTOR(4 downto 0) >>;
    alias FWD_A    is << signal .datahazardtest_tb.dut.ForwardA_E_IN_INT : STD_LOGIC_VECTOR(1 downto 0) >>;
    alias FWD_B    is << signal .datahazardtest_tb.dut.ForwardB_E_IN_INT : STD_LOGIC_VECTOR(1 downto 0) >>;
    variable fwd    : STD_LOGIC_VECTOR(1 downto 0) := "00";
    variable seen   : natural := 0;     -- how many of the 4 instructions reached Memory
    variable errors : natural := 0;

------------------------ FORWARDING TEST PROCEDURE ------------------------------------
    PROCEDURE forwardtest(RD_M  : STD_LOGIC_VECTOR; RESULT_M : STD_LOGIC_VECTOR; RS1_E : STD_LOGIC_VECTOR;
                          RS2_E : STD_LOGIC_VECTOR; FWD_A : STD_LOGIC_VECTOR; FWD_B : STD_LOGIC_VECTOR
                          ) is 
    begin 
        for cycle in 1 to 20 loop
        wait until falling_edge(INT_CLK);

        -- the instruction in Memory, and the s8 it used
        if RD_M = s8 then
            print("add s8, s4, s5   s8 = " & to_hstring(RESULT_M));
        elsif RD_M = s2 then
            print("sub s2, s8, s3   s8 = " & to_hstring(RESULT_M) & "   ForwardA = " & to_string(fwd));
        elsif RD_M = s9 then
            print("or  s9, t6, s8   s8 = " & to_hstring(RESULT_M) & "   ForwardB = " & to_string(fwd));
        elsif RD_M = s7 then
            print("and s7, s8, t2   s8 = " & to_hstring(RESULT_M) & "   ForwardA = " & to_string(fwd));
        end if;

        if RD_M = s8 or RD_M = s2 or RD_M = s9 or RD_M = s7 then
            seen := seen + 1;
            if RESULT_M /= S8_EXPECTED then
                report "    should be " & to_hstring(S8_EXPECTED) severity error;
                errors := errors + 1;
            end if;
        end if;

        -- the instruction in Execute: which forward it gets for s8
        if RS1_E = s8 then
            fwd := FWD_A;
        elsif RS2_E = s8 then
            fwd := FWD_B;
        end if;
    end loop;

    if seen /= 4 then
        report "only " & integer'image(seen) & " of the 4 instructions reached Memory" severity error;
        errors := errors + 1;
    end if;
    if errors = 0 then
        print("PASS: s8 kept its value through all 4 instructions");
    else
        report "FAIL: " & integer'image(errors) & " error(s)" severity error;
    end if;
    end PROCEDURE;
--------------------------- STALLS TEST PROCEDURE ------------------------------------------



begin
----------------------------------------------------------------------------------------
    print(" starting forwarding test ......");

    forwardtest(RD_M,RESULT_M,RS1_E,RS2_E,FWD_A,FWD_B);

    std.env.stop;
end process;
--------------------------------------------------------------------------------------------



end architecture rtl;
