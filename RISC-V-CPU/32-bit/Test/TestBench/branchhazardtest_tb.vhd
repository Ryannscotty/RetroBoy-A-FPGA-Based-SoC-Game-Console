library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.print_pkg.all;

-- Branch and jump test (control hazards).
--
-- branchpacket.txt holds this program in machine code:
--   0x00         addi s1, zero, 0       loop counter = 0
--   0x04         addi s2, zero, 3       loop limit = 3
--   0x08         addi s3, zero, 0       sum = 0
--   0x0C  loop:  addi s1, s1, 1         counter += 1
--   0x10         add  s3, s3, s1        sum += counter  (1 + 2 + 3 = 6)
--   0x14         bne  s1, s2, loop      backward branch: taken twice, then not taken
--   0x18         beq  zero, zero, skip  forward branch: always taken
--   0x1C         addi t0, zero, -1      POISON (skipped)
--   0x20         addi t1, zero, -1      POISON (skipped)
--   0x24  skip:  jal  ra, func          ra must become 0x28 (this jal's PC + 4)
--   0x28         addi s5, zero, 0x55    runs after the return
--   0x2C         beq  s5, zero, bad     not taken (s5 /= 0)
--   0x30  done:  jal  zero, done        stops here, jumping to itself
--   0x34  bad:   addi t2, zero, -1      POISON (only if the beq is wrongly taken)
--   0x38         addi t3, zero, -1      POISON
--   0x3C  func:  addi s4, zero, 0x44
--   0x40         jalr zero, 0(ra)       return to 0x28
--   0x44         addi t4, zero, -1      POISON (right after the return)
--   0x48         addi t5, zero, -1      POISON
--
-- What it catches:
--   * a taken branch or jump that lets the next instruction(s) run: a poison
--     register gets written, or a counter is written too many times
--   * a branch that is taken when it should not be, or the other way round
--   * a wrong jal link value (ra) or a wrong jalr target
--   * an instruction paired with the wrong PC in Decode (the C2 risk): ra and
--     the branch targets come out wrong
--
-- How it checks: every register write in Writeback is copied into a model of
-- the register file, at the falling edge (when reg_file writes). At the end the
-- model is compared with the expected values, and so is the number of writes
-- to each register. A mismatch is reported with severity error, so the
-- simulator prints "Error:" and RunSimulationSuite.py marks the test as failed.

entity branchhazardtest_tb is
    generic
    (
        Program     : STRING := "branchpacket.txt"
    );
end entity branchhazardtest_tb;


architecture rtl of branchhazardtest_tb is

constant MHZ_5      : time    := 200 ns;
constant RUN_CYCLES : natural := 120;      -- the program reaches "done" in about 50

signal INT_CLK      : STD_LOGIC := '0';
signal RESET        : STD_LOGIC := '1';

type REG_ARRAY  is array (0 to 31) of STD_LOGIC_VECTOR(31 downto 0);
type WRITE_COUNT is array (0 to 31) of natural;

type EXPECT_T is record
    name    : STRING(1 to 2);
    reg     : natural;
    value   : STD_LOGIC_VECTOR(31 downto 0);
    writes  : natural;                      -- how many times it must be written
end record;
type EXPECT_LIST is array (natural range <>) of EXPECT_T;

constant EXPECTED : EXPECT_LIST :=
(
    ("s1",  9, x"00000003", 4),     -- set to 0, then +1 three times
    ("s2", 18, x"00000003", 1),
    ("s3", 19, x"00000006", 4),     -- set to 0, then three adds
    ("ra",  1, x"00000028", 1),     -- jal link = 0x24 + 4
    ("s4", 20, x"00000044", 1),     -- jal reached func
    ("s5", 21, x"00000055", 1),     -- jalr came back to 0x28
    ("t0",  5, x"00000000", 0),     -- poison registers: never written
    ("t1",  6, x"00000000", 0),
    ("t2",  7, x"00000000", 0),
    ("t3", 28, x"00000000", 0),
    ("t4", 29, x"00000000", 0),
    ("t5", 30, x"00000000", 0)
);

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
    dut: entity work.branchhazardtest
        generic map
        (
            INSTRUC_MEM_HEXFILE => Program,
            DATA_MEM_HEXFILE    => ""       -- no loads or stores
        )
        port map
        (
            CLKIN   => INT_CLK,
            RESET   => RESET
        );

-------------------------- TEST -------------------------------------------
branchTest: process
    alias REG_WRITE is << signal .branchhazardtest_tb.dut.RegWrite_WB_INT : STD_LOGIC >>;
    alias RD_WB     is << signal .branchhazardtest_tb.dut.RD_WB_INT       : STD_LOGIC_VECTOR(4 downto 0) >>;
    alias RESULT_WB is << signal .branchhazardtest_tb.dut.DATAPATH.RESULT : STD_LOGIC_VECTOR(31 downto 0) >>;

    variable regs   : REG_ARRAY   := (others => (others => '0'));
    variable count  : WRITE_COUNT := (others => 0);
    variable rd     : natural;
    variable errors : natural := 0;
begin
    print(" starting branch test ......");
    wait until RESET = '0';

    -- copy every register write the CPU makes into the model
    for cycle in 1 to RUN_CYCLES loop
        wait until falling_edge(INT_CLK);
        if REG_WRITE = '1' then
            rd := to_integer(unsigned(RD_WB));
            if rd /= 0 then
                regs(rd)  := RESULT_WB;
                count(rd) := count(rd) + 1;
                print("x" & integer'image(rd) & " <= " & to_hstring(RESULT_WB));
            end if;
        end if;
    end loop;

    -- compare with what the program should have done
    for i in EXPECTED'range loop
        if regs(EXPECTED(i).reg) /= EXPECTED(i).value then
            report EXPECTED(i).name & " = " & to_hstring(regs(EXPECTED(i).reg))
                 & ", expected " & to_hstring(EXPECTED(i).value) severity error;
            errors := errors + 1;
        end if;
        if count(EXPECTED(i).reg) /= EXPECTED(i).writes then
            report EXPECTED(i).name & " was written " & integer'image(count(EXPECTED(i).reg))
                 & " time(s), expected " & integer'image(EXPECTED(i).writes) severity error;
            errors := errors + 1;
        end if;
    end loop;

    if errors = 0 then
        print("PASS: branches, jal and jalr went to the right places, and no skipped instruction ran");
    else
        print("FAIL: " & integer'image(errors) & " error(s)");
    end if;
    std.env.stop;
end process;

end architecture rtl;
