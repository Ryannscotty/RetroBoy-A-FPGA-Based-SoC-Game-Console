library ieee;
use ieee.std_logic_1164.all;
use work.riscv_asm.all;     -- register names: s2, s7, s8, s9
use work.print_pkg.all;
use work.asm_packet.all;

entity stallhazardtest_tb is
    generic(
               Stall     : STRING := "stallpacket.txt"
            );
end entity stallhazardtest_tb;




architecture rtl of stallhazardtest_tb is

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
constant S7_EXPECTED : STD_LOGIC_VECTOR(31 downto 0) := x"FFFFFFFF";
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

-------------------------- DUT PLUG-IN --------------------------------------------
    dut: entity work.stallhazardtest
        generic map
        (
            INSTRUC_MEM_HEXFILE => Stall,
            --INSTRUCT_PACKET => ,
            DATA_MEM_HEXFILE    => ""       -- no loads, so no data file
        )
        port map
        (
            CLKIN         => INT_CLK,
            RESET         => RESET,
            WriteBack_OUT => OPEN
        );


---------------------------------  TEST ------------------------------------------------------

stalltest: process 


alias RD_M     is << signal .stallhazardtest_tb.dut.RD_MEM_INT        : STD_LOGIC_VECTOR(4 downto 0) >>;
-- The lw is checked in Writeback, where its value reaches the register file.
-- Since C3 the data memory output is a raw word that arrives one edge after the
-- load's Memory cycle, so it can't be checked while the lw is in Memory.
alias RD_WB     is << signal .stallhazardtest_tb.dut.RD_WB_INT         : STD_LOGIC_VECTOR(4 downto 0) >>;
alias REG_WRITE_WB is << signal .stallhazardtest_tb.dut.RegWrite_WB_INT : STD_LOGIC >>;
alias RESULT_WB is << signal .stallhazardtest_tb.dut.DATAPATH.RESULT   : STD_LOGIC_VECTOR(31 downto 0) >>;
alias RESULT_M is << signal .stallhazardtest_tb.dut.ALURes_INT        : STD_LOGIC_VECTOR(31 downto 0) >>;
alias RS1_E    is << signal .stallhazardtest_tb.dut.DATAPATH.RD1_EXE_OUT_INT       : STD_LOGIC_VECTOR(31 downto 0) >>;
alias RS2_D    is << signal .stallhazardtest_tb.dut.DATAPATH.RD2_INT       : STD_LOGIC_VECTOR(31 downto 0) >>;
alias RS1_D       is << signal .stallhazardtest_tb.dut.DATAPATH.RD1_INT   : STD_LOGIC_VECTOR(31 downto 0) >>;
variable fwd    : STD_LOGIC_VECTOR(1 downto 0) := "00";
variable seen   : natural := 0;     -- how many of the 4 instructions reached Memory
variable errors : natural := 0;
------------------------------- STALL PROCEDURE ----------------------------------------------------------
    PROCEDURE stalltest is 
    begin 
        for cycle in 1 to 20 loop
        wait until falling_edge(INT_CLK);

        -- the lw, checked in Writeback: the value written to s7
        if REG_WRITE_WB = '1' and RD_WB = s7 then
            print("lw s7, 40(s5)    s7 = " & to_hstring(RESULT_WB));
            seen := seen + 1;
            if RESULT_WB /= S7_EXPECTED then
                print("    should be " & to_hstring(S7_EXPECTED));
                errors := errors + 1;
            end if;
        end if;

        -- the instructions after it, in Memory, and the s7 each one used
        if RD_M = s8 then
            print("and s8, s7, t3   s7 = " & to_hstring(RESULT_M));
        elsif RD_M = t2 then
            print("or  t2, s6, s7   s7 = " & to_hstring(RESULT_M));
        elsif RD_M = s3 then
            print("and s3, s7, s2   s7 = " & to_hstring(RESULT_M));
        end if;

        if(RD_M = s8) then 
            seen := seen + 1;
            if RESULT_M /= S7_EXPECTED then
                print("    should be " & to_hstring(S7_EXPECTED));
                errors := errors + 1;
            end if;
        elsif(RD_M = s3) then
            seen := seen + 1;
            if RESULT_M /= S7_EXPECTED then
                print("    should be " & to_hstring(S7_EXPECTED));
                errors := errors + 1;
            end if;
        elsif(RD_M = t2) then
            seen := seen + 1;
            if RESULT_M /= S7_EXPECTED then
                print("    should be " & to_hstring(S7_EXPECTED));
                errors := errors + 1;
            end if;
        end if;

    end loop;

    if seen /= 4 then
        print("only " & integer'image(seen) & " of the 4 instructions were seen (the lw in Writeback, the other 3 in Memory)");
        errors := errors + 1;
    end if;
    if errors = 0 then
        print("PASS: s7 kept its value through all 4 instructions");
    else
        print("FAIL: " & integer'image(errors) & " error(s)");
        -- severity error makes the simulator print "Error:", so RunSimulationSuite.py marks the test as failed
        report "load-use stall test failed with " & integer'image(errors) & " error(s)" severity error;
    end if;
    end PROCEDURE;
begin
-----------------------------------------------------------
if (Stall /= "stallpacket.txt") then
        print("error in packet file");
        std.env.stop;
    end if;

print("Starting stall test ..........");
stalltest;
std.env.stop;

end process;





end architecture rtl;
