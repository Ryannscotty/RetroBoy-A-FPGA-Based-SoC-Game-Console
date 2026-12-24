library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.print_pkg.all;

-- Load and store test (every RV32I load and store width).
--
-- loadstorepacket.txt holds this program in machine code. Data addresses are
-- 0x40-0x4B (data memory words 16-18), reached as offset(zero).
--   0x00  lui  t0, 0x8BF31        t0 = 8BF31000
--   0x04  addi t0, t0, 0x2A1      t0 = 8BF312A1: bytes A1 12 F3 8B, all different,
--                                 two negative, one positive in each half
--   0x08  sw   t0, 0x40(zero)     word 0x40 = 8BF312A1
--   0x0C  lw   s1, 0x40(zero)     store then load, same address    s1  = 8BF312A1
--   0x10  lb   s2, 0x40(zero)     byte 0, sign-extended            s2  = FFFFFFA1
--   0x14  lbu  s3, 0x40(zero)     byte 0, zero-extended            s3  = 000000A1
--   0x18  lb   s4, 0x41(zero)     byte 1 (positive)                s4  = 00000012
--   0x1C  lb   s5, 0x42(zero)     byte 2, sign-extended            s5  = FFFFFFF3
--   0x20  lbu  s6, 0x43(zero)     byte 3, zero-extended            s6  = 0000008B
--   0x24  lb   s7, 0x43(zero)     byte 3, sign-extended            s7  = FFFFFF8B
--   0x28  lh   s8, 0x40(zero)     low half (positive)              s8  = 000012A1
--   0x2C  lh   s9, 0x42(zero)     high half, sign-extended         s9  = FFFF8BF3
--   0x30  lhu  s10, 0x42(zero)    high half, zero-extended         s10 = 00008BF3
--   0x34  lbu  a0, 0x42(zero)     byte 2, zero-extended            a0  = 000000F3
--   0x38  addi t1, zero, 0x5C     byte to store                    t1  = 0000005C
--   0x3C  addi t2, zero, -1234    halfword to store (FB2E)         t2  = FFFFFB2E
--   0x40  sb   t1, 0x41(zero)     word 0x40 = 8BF35CA1
--   0x44  sh   t2, 0x42(zero)     word 0x40 = FB2E5CA1
--   0x48  lw   s11, 0x40(zero)    the other bytes were kept        s11 = FB2E5CA1
--   0x4C  sw   t0, 0x44(zero)     word 0x44 = 8BF312A1
--   0x50  sh   t2, 0x44(zero)     word 0x44 = 8BF3FB2E  (sh at offset 0)
--   0x54  sb   t1, 0x47(zero)     word 0x44 = 5CF3FB2E  (sb at offset 3)
--   0x58  lw   a1, 0x44(zero)                                      a1  = 5CF3FB2E
--   0x5C  lw   a2, 0x40(zero)     load ...
--   0x60  addi a3, a2, 1          ... used by the next instruction a3  = FB2E5CA2
--   0x64  lb   a4, 0x40(zero)     sub-word load ...                a4  = FFFFFFA1
--   0x68  add  a5, a4, a4         ... used next, both operands     a5  = FFFFFF42
--   0x6C  lbu  a6, 0x47(zero)     two loads in a row ...           a6  = 0000005C
--   0x70  lhu  a7, 0x46(zero)                                      a7  = 00005CF3
--   0x74  add  t3, a6, a7         ... both used                    t3  = 00005D4F
--   0x78  lw   t4, 0x40(zero)     load ...                         t4  = FB2E5CA1
--   0x7C  sw   t4, 0x48(zero)     ... used as store data next
--   0x80  lw   t5, 0x48(zero)                                      t5  = FB2E5CA1
--   0x84  done: jal zero, done    stops here, jumping to itself
--
-- What it catches:
--   * a wrong byte or halfword picked for an address offset
--   * sign extension where zero extension belongs, or the other way round
--   * sb/sh writing more or fewer bytes than they should
--   * a load right after a store to the same address reading the old value
--   * load data arriving a cycle late or early (C3's risk): a load-use result,
--     or a value assembled with the next instruction's offset or funct3
--   * a load-use stall that loses or repeats an instruction (write counts)
--
-- How it checks: the same way as branchhazardtest_tb. Every register write in
-- Writeback is copied into a model of the register file, at the falling edge.
-- At the end the model is compared with the expected values, and so is the
-- number of writes to each register. A mismatch is reported with severity
-- error, so RunSimulationSuite.py marks the test as failed.

entity loadstoretest_tb is
    generic
    (
        Program     : STRING := "loadstorepacket.txt"
    );
end entity loadstoretest_tb;


architecture rtl of loadstoretest_tb is

constant MHZ_5      : time    := 200 ns;
constant RUN_CYCLES : natural := 120;      -- the program reaches "done" in about 45

signal INT_CLK      : STD_LOGIC := '0';
signal RESET        : STD_LOGIC := '1';

type REG_ARRAY  is array (0 to 31) of STD_LOGIC_VECTOR(31 downto 0);
type WRITE_COUNT is array (0 to 31) of natural;

type EXPECT_T is record
    name    : STRING(1 to 3);
    reg     : natural;
    value   : STD_LOGIC_VECTOR(31 downto 0);
    writes  : natural;                      -- how many times it must be written
end record;
type EXPECT_LIST is array (natural range <>) of EXPECT_T;

constant EXPECTED : EXPECT_LIST :=
(
    ("t0 ",  5, x"8BF312A1", 2),    -- lui, then addi
    ("t1 ",  6, x"0000005C", 1),
    ("t2 ",  7, x"FFFFFB2E", 1),
    ("s1 ",  9, x"8BF312A1", 1),    -- lw right after sw
    ("s2 ", 18, x"FFFFFFA1", 1),    -- lb  offset 0
    ("s3 ", 19, x"000000A1", 1),    -- lbu offset 0
    ("s4 ", 20, x"00000012", 1),    -- lb  offset 1
    ("s5 ", 21, x"FFFFFFF3", 1),    -- lb  offset 2
    ("s6 ", 22, x"0000008B", 1),    -- lbu offset 3
    ("s7 ", 23, x"FFFFFF8B", 1),    -- lb  offset 3
    ("s8 ", 24, x"000012A1", 1),    -- lh  offset 0
    ("s9 ", 25, x"FFFF8BF3", 1),    -- lh  offset 2
    ("s10", 26, x"00008BF3", 1),    -- lhu offset 2
    ("a0 ", 10, x"000000F3", 1),    -- lbu offset 2
    ("s11", 27, x"FB2E5CA1", 1),    -- sb offset 1 and sh offset 2 kept the other bytes
    ("a1 ", 11, x"5CF3FB2E", 1),    -- sh offset 0 and sb offset 3
    ("a2 ", 12, x"FB2E5CA1", 1),
    ("a3 ", 13, x"FB2E5CA2", 1),    -- load-use
    ("a4 ", 14, x"FFFFFFA1", 1),
    ("a5 ", 15, x"FFFFFF42", 1),    -- sub-word load-use
    ("a6 ", 16, x"0000005C", 1),    -- lbu offset 3
    ("a7 ", 17, x"00005CF3", 1),    -- lhu offset 2
    ("t3 ", 28, x"00005D4F", 1),    -- two loads in a row, both used
    ("t4 ", 29, x"FB2E5CA1", 1),
    ("t5 ", 30, x"FB2E5CA1", 1)     -- load fed straight into store data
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
    dut: entity work.loadstoretest
        generic map
        (
            INSTRUC_MEM_HEXFILE => Program,
            DATA_MEM_HEXFILE    => ""       -- data memory starts all zero; the program fills it
        )
        port map
        (
            CLKIN   => INT_CLK,
            RESET   => RESET
        );

-------------------------- TEST -------------------------------------------
loadStoreTest: process
    alias REG_WRITE is << signal .loadstoretest_tb.dut.RegWrite_WB_INT : STD_LOGIC >>;
    alias RD_WB     is << signal .loadstoretest_tb.dut.RD_WB_INT       : STD_LOGIC_VECTOR(4 downto 0) >>;
    alias RESULT_WB is << signal .loadstoretest_tb.dut.DATAPATH.RESULT : STD_LOGIC_VECTOR(31 downto 0) >>;

    variable regs   : REG_ARRAY   := (others => (others => '0'));
    variable count  : WRITE_COUNT := (others => 0);
    variable rd     : natural;
    variable errors : natural := 0;
begin
    print(" starting load/store test ......");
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
        print("PASS: every load width, offset and extension, and every store width, gave the right value");
    else
        print("FAIL: " & integer'image(errors) & " error(s)");
    end if;
    std.env.stop;
end process;

end architecture rtl;
