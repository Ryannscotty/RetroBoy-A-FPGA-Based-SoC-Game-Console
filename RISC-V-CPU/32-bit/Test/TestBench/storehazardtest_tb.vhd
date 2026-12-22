library ieee;
use ieee.std_logic_1164.all;
use work.print_pkg.all;

entity storehazardtest_tb is
end entity storehazardtest_tb;


architecture rtl of storehazardtest_tb is

-- storepacket.txt holds this program, already in machine code:
--   addi t0, zero, 0x111   old t0
--   addi t1, zero, 0x222   old t1
--   addi t2, zero, 0       filler
--   addi t0, zero, 0x333   new t0
--   sw   t0, 0(zero)       1 after its producer: needs ForwardB = 10 (from Memory)
--   addi t1, zero, 0x444   new t1
--   addi t2, zero, 0       filler
--   sw   t1, 4(zero)       2 after its producer: needs ForwardB = 01 (from Writeback)
-- Each store should write the new value. If store data isn't forwarded, it
-- writes the register's old value instead (00000111 or 00000222).
constant ADDR_T0    : STD_LOGIC_VECTOR(31 downto 0) := x"00000000";
constant ADDR_T1    : STD_LOGIC_VECTOR(31 downto 0) := x"00000004";
constant NEW_T0     : STD_LOGIC_VECTOR(31 downto 0) := x"00000333";
constant NEW_T1     : STD_LOGIC_VECTOR(31 downto 0) := x"00000444";
constant OLD_T0     : STD_LOGIC_VECTOR(31 downto 0) := x"00000111";
constant OLD_T1     : STD_LOGIC_VECTOR(31 downto 0) := x"00000222";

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
    -- both wrappers are the same CPU; this one is used with the store program
    dut: entity work.stallhazardtest
        generic map
        (
            INSTRUC_MEM_HEXFILE => "storepacket.txt",
            DATA_MEM_HEXFILE    => ""       -- the test only checks what gets written
        )
        port map
        (
            CLKIN         => INT_CLK,
            RESET         => RESET,
            WriteBack_OUT => OPEN
        );

---------------------------------  TEST ------------------------------------------------------
-- Everything is read in the Memory stage: the write enable says a store is
-- happening, ALURes is its address and WriteData is the data being written.
-- The paths start at this testbench's name, so rename them if you rename it.

storetest: process
    alias WR_EN_M  is << signal .storehazardtest_tb.dut.DataMEM_WR_EN_INT : STD_LOGIC >>;
    alias ADDR_M   is << signal .storehazardtest_tb.dut.ALURes_INT        : STD_LOGIC_VECTOR(31 downto 0) >>;
    alias WDATA_M  is << signal .storehazardtest_tb.dut.WriteData_INT     : STD_LOGIC_VECTOR(31 downto 0) >>;
    variable stores : natural := 0;
    variable errors : natural := 0;
begin
    print("Starting store forwarding test ..........");

    for cycle in 1 to 20 loop
        wait until falling_edge(INT_CLK);

        -- after reset the write enable must always be a clean 0 or 1
        if RESET = '0' and WR_EN_M /= '0' and WR_EN_M /= '1' then
            print("data memory write enable is " & to_string(WR_EN_M));
            errors := errors + 1;
        end if;

        if WR_EN_M = '1' then
            stores := stores + 1;
            print("store to " & to_hstring(ADDR_M) & ":  " & to_hstring(WDATA_M));

            if ADDR_M = ADDR_T0 then
                if WDATA_M = OLD_T0 then
                    print("    t0's old value: store data not forwarded from Memory (ForwardB = 10)");
                    errors := errors + 1;
                elsif WDATA_M /= NEW_T0 then
                    print("    should be " & to_hstring(NEW_T0));
                    errors := errors + 1;
                end if;
            elsif ADDR_M = ADDR_T1 then
                if WDATA_M = OLD_T1 then
                    print("    t1's old value: store data not forwarded from Writeback (ForwardB = 01)");
                    errors := errors + 1;
                elsif WDATA_M /= NEW_T1 then
                    print("    should be " & to_hstring(NEW_T1));
                    errors := errors + 1;
                end if;
            else
                print("    this program never stores to that address");
                errors := errors + 1;
            end if;
        end if;
    end loop;

    if stores /= 2 then
        print("expected exactly 2 stores, saw " & integer'image(stores));
        errors := errors + 1;
    end if;
    if errors = 0 then
        print("PASS: both stores wrote the forwarded value");
    else
        print("FAIL: " & integer'image(errors) & " error(s)");
        -- severity error makes the simulator print "Error:", so RunSimulationSuite.py marks the test as failed
        report "store forwarding test failed with " & integer'image(errors) & " error(s)" severity error;
    end if;
    std.env.stop;

end process;

end architecture rtl;
