--------------------------------------------------------------------------------
-- reg_file_tb.vhd
-- Self-checking testbench for reg_file (RV32I register file, 2 reads, 1 write)
--
-- Every read is compared against a reference model: a variable array that
-- holds what the 32 registers should contain. Mismatches print the expected
-- and actual values, each test prints PASS or FAIL, and a summary comes last.
--
-- Timing used by every cycle:
--   * inputs change 1 ns after a rising edge
--   * RD1 and RD2 are checked 2 ns before the next rising edge, which is the
--     value the ID/EX pipeline register would capture
--   * a write takes effect at that rising edge
--
-- Tests
--   1. Reset clears every register, and writes are ignored while nRST = '0'
--   2. x1..x31 each hold their own value (no address aliasing)
--   3. Every data bit can be set and cleared (walking one, walking zero)
--   4. x0 always reads 0, even after a write to it
--   5. WE3 = '0' never writes
--   6. nRST is asynchronous: it clears the registers without a clock edge
--   7. Read-during-write returns the new value (write-first)
--   8. Random cycles compared against the reference model
--
-- VHDL-93 compatible: runs in Vivado xsim, ModelSim/Questa and GHDL.
-- Run until it finishes ("run all"): the clock stops when the test ends.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity regfile_tb is
  generic (
    -- In the 5-stage pipeline, WB can write a register in the same cycle
    -- that ID reads it, so ID must see the new value (write-first).
    -- Set to false to skip those checks for a plain register file.
    CHECK_WRITE_FIRST : boolean := true;
    RANDOM_CYCLES     : natural := 2000;
    MAX_MESSAGES      : natural := 20       -- mismatches printed in full
  );
end entity regfile_tb;

architecture sim of regfile_tb is

  constant CLK_PERIOD : time := 10 ns;
  constant ZERO       : std_logic_vector(31 downto 0) := (others => '0');

  type word_array is array (0 to 31) of std_logic_vector(31 downto 0);

  signal CLKIN    : std_logic := '0';
  signal nRST     : std_logic := '0';
  signal rs1      : std_logic_vector(4 downto 0)  := (others => '0');
  signal rs2      : std_logic_vector(4 downto 0)  := (others => '0');
  signal rd       : std_logic_vector(4 downto 0)  := (others => '0');
  signal WD3      : std_logic_vector(31 downto 0) := (others => '0');
  signal WE3      : std_logic := '0';
  signal RD1      : std_logic_vector(31 downto 0);
  signal RD2      : std_logic_vector(31 downto 0);
  signal sim_done : boolean := false;
-----------------------------------------------------------------------------------------------------
  -- Value as hex digits; 'U' or 'X' marks a nibble with undefined bits
  function hex(v : std_logic_vector) return string is
    constant DIGITS : string(1 to 16) := "0123456789ABCDEF";
    variable w      : std_logic_vector(v'length - 1 downto 0) := v;
    variable nib    : std_logic_vector(3 downto 0);
    variable s      : string(1 to v'length / 4);
  begin
    for i in s'range loop
      nib := w(v'length - 4 * i + 3 downto v'length - 4 * i);
      if is_x(nib) then
        s(i) := 'X';
        for b in nib'range loop
          if nib(b) = 'U' then
            s(i) := 'U';
          end if;
        end loop;
      else
        s(i) := DIGITS(to_integer(unsigned(nib)) + 1);
      end if;
    end loop;
    return s;
  end function;
---------------------------------------------------------------------------------------------------
  -- A different value for every register, mixing ones and zeros
  function pattern(i : natural) return std_logic_vector is
    constant b : std_logic_vector(7 downto 0) := std_logic_vector(to_unsigned(i, 8));
  begin
    return b & not b & x"C3" & b;
  end function;
---------------------------------------------------------------------------------------------------
  function one_hot(bit_index : natural) return std_logic_vector is
    variable v : std_logic_vector(31 downto 0) := (others => '0');
  begin
    v(bit_index) := '1';
    return v;
  end function;
---------------------------------------------------------------------------------------------------
  function to_addr(i : natural) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned(i, 5));
  end function;
---------------------------------------------------------------------------------------------------

begin

  dut : entity work.reg_file
    port map (
      CLKIN => CLKIN,
      nRST  => nRST,
      rs1   => rs1,
      rs2   => rs2,
      rd    => rd,
      WD3   => WD3,
      WE3   => WE3,
      RD1   => RD1,
      RD2   => RD2
    );

  clock : process
  begin
    while not sim_done loop
      CLKIN <= '0';
      wait for CLK_PERIOD / 2;
      CLKIN <= '1';
      wait for CLK_PERIOD / 2;
    end loop;
    wait;
  end process;

  stimulus : process
    variable model      : word_array := (others => ZERO);  -- expected contents
    variable checks     : natural := 0;
    variable errors     : natural := 0;
    variable wf_errors  : natural := 0;   -- failures in read-during-write checks
    variable test_start : natural := 0;
    variable seed1      : positive := 42;
    variable seed2      : positive := 7;
    variable r_we       : std_logic;
    variable r_wd       : std_logic_vector(31 downto 0);
    variable r_wa       : natural;
    variable r_ra1      : natural;
    variable r_ra2      : natural;
---------------------------------------------------------------------------------------------
    procedure check(actual, expected : std_logic_vector(31 downto 0);
                    what             : string;
                    write_first      : boolean) is
    begin
      checks := checks + 1;
      --report what & LF;
      if actual /= expected then
        errors := errors + 1;
        if write_first then
          wf_errors := wf_errors + 1;
        end if;
        if errors <= MAX_MESSAGES then
          report what & ": expected 0x" & hex(expected) & ", got 0x" & hex(actual)
            severity error;
        end if;
      end if;
    end procedure;
---------------------------------------------------------------------------------------------
    -- One clock cycle: drive the inputs, check both read ports just before
    -- the rising edge, then let the edge happen and update the model.
    procedure cycle(we     : std_logic;
                    waddr  : natural;
                    wdata  : std_logic_vector(31 downto 0);
                    raddr1 : natural;
                    raddr2 : natural;
                    what   : string) is
      variable hit1, hit2 : boolean;
    begin
      WE3 <= we;
      rd  <= to_addr(waddr);
      WD3 <= wdata;
      rs1 <= to_addr(raddr1);
      rs2 <= to_addr(raddr2);
      wait for CLK_PERIOD - 3 ns;

      -- Is a port reading the register that is being written this cycle?
      hit1 := we = '1' and waddr /= 0 and waddr = raddr1 and nRST = '1';
      hit2 := we = '1' and waddr /= 0 and waddr = raddr2 and nRST = '1';

      if not hit1 then
        check(RD1, model(raddr1), what & ": RD1 reading x" & integer'image(raddr1), false);
      elsif CHECK_WRITE_FIRST then
        check(RD1, wdata, what & ": RD1 reading x" & integer'image(raddr1) &
              " while it is written", true);
      end if;

      if not hit2 then
        check(RD2, model(raddr2), what & ": RD2 reading x" & integer'image(raddr2), false);
      elsif CHECK_WRITE_FIRST then
        check(RD2, wdata, what & ": RD2 reading x" & integer'image(raddr2) &
              " while it is written", true);
      end if;

      wait until rising_edge(CLKIN);
      if nRST = '1' and we = '1' and waddr /= 0 then
        model(waddr) := wdata;
      end if;
      wait for 1 ns;
    end procedure;
------------------------------------------------------------------------------------------------
    procedure test_done(name : string) is
      variable n : natural;
    begin
      n := errors - test_start;
      if n = 0 then
        report "PASS  " & name;
      elsif n = 1 then
        report "FAIL  " & name & " (1 error)" severity error;
      else
        report "FAIL  " & name & " (" & integer'image(n) & " errors)" severity error;
      end if;
      test_start := errors;
    end procedure;
-------------------------------------------------------------------------------------------------
    impure function rand_int(lo, hi : integer) return integer is
      variable r : real;
    begin
      uniform(seed1, seed2, r);
      return lo + integer(trunc(r * real(hi - lo + 1)));
    end function;
-------------------------------------------------------------------------------------------------
    -- Half the time pick x0..x3, so x0 writes and read-during-write are common
    impure function rand_reg return natural is
    begin
      if rand_int(0, 1) = 0 then
        return rand_int(0, 3);
      else
        return rand_int(0, 31);
      end if;
    end function;
--------------------------------------------------------------------------------------------------
    impure function rand_word return std_logic_vector is
    begin
      return std_logic_vector(to_unsigned(rand_int(0, 65535), 16)) &
             std_logic_vector(to_unsigned(rand_int(0, 65535), 16));
    end function;
---------------------------------------------------------------------------------------------------
  begin
    report "reg_file_tb started";

    -- 1. Reset -----------------------------------------------------------------
    nRST <= '0';
    wait until rising_edge(CLKIN);
    wait for 1 ns;
    cycle('1', 5, x"FFFFFFFF", 0, 1, "write during reset");
    cycle('0', 0, ZERO, 5, 6, "during reset");
    nRST <= '1';
    for i in 0 to 31 loop
      cycle('0', 0, ZERO, i, 31 - i, "after reset");
    end loop;
    test_done("1. reset clears every register, writes ignored during reset");

    -- 2. Every register holds its own value ------------------------------------
    for i in 1 to 31 loop
      cycle('1', i, pattern(i), i - 1, 0, "fill");   -- also reads last cycle's write
    end loop;
    for i in 0 to 31 loop
      cycle('0', 0, ZERO, i, 31 - i, "read back");
    end loop;
    for i in 0 to 31 loop
      cycle('0', 0, ZERO, i, i, "same register on both ports");
    end loop;
    test_done("2. x1..x31 each hold their own value");

    -- 3. Every data bit --------------------------------------------------------
    for b in 0 to 31 loop
      cycle('1', 10, one_hot(b), 0, 0, "walking one, bit " & integer'image(b));
      cycle('1', 11, not one_hot(b), 10, 10, "walking one, bit " & integer'image(b));
      cycle('0', 0, ZERO, 11, 11, "walking zero, bit " & integer'image(b));
    end loop;
    test_done("3. every data bit can be set and cleared");

    -- 4. x0 is hardwired to zero ----------------------------------------------
    cycle('1', 0, x"FFFFFFFF", 0, 0, "write to x0");
    cycle('0', 0, ZERO, 0, 0, "x0 after write");
    test_done("4. x0 always reads 0");

    -- 5. WE3 = '0' never writes -----------------------------------------------
    for i in 0 to 31 loop
      cycle('0', i, x"DEADBEEF", i, 0, "WE3 = 0");
    end loop;
    for i in 0 to 31 loop
      cycle('0', 0, ZERO, i, 31 - i, "after WE3 = 0");
    end loop;
    test_done("5. WE3 = '0' never writes");

    -- 6. Reset is asynchronous ------------------------------------------------
    rs1 <= to_addr(31);
    rs2 <= to_addr(1);
    wait for 3 ns;                         -- middle of a cycle, no clock edge
    check(RD1, model(31), "before async reset: RD1 reading x31", false);
    check(RD2, model(1), "before async reset: RD2 reading x1", false);
    nRST <= '0';
    wait for 1 ns;
    model := (others => ZERO);
    check(RD1, ZERO, "async reset: RD1 reading x31 before the next clock edge", false);
    check(RD2, ZERO, "async reset: RD2 reading x1 before the next clock edge", false);
    wait until rising_edge(CLKIN);
    wait for 1 ns;
    nRST <= '1';
    for i in 0 to 31 loop
      cycle('0', 0, ZERO, i, 31 - i, "after async reset");
    end loop;
    test_done("6. reset is asynchronous");

    -- 7. Read-during-write (write-first) ---------------------------------------
    if CHECK_WRITE_FIRST then
      cycle('1', 12, x"12345678", 12, 3, "read-during-write");
      cycle('1', 13, x"CAFEF00D", 13, 13, "read-during-write");
      cycle('0', 0, ZERO, 12, 13, "after read-during-write");
      test_done("7. read-during-write returns the new value (write-first)");
    else
      report "SKIP  7. read-during-write (CHECK_WRITE_FIRST = false)";
    end if;

    -- 8. Random cycles against the reference model ----------------------------
    for n in 1 to RANDOM_CYCLES loop
      if rand_int(0, 3) = 0 then
        r_we := '0';
      else
        r_we := '1';
      end if;
      r_wa  := rand_reg;
      r_wd  := rand_word;
      r_ra1 := rand_reg;
      r_ra2 := rand_reg;
      cycle(r_we, r_wa, r_wd, r_ra1, r_ra2, "random cycle " & integer'image(n));
    end loop;
    test_done("8. " & integer'image(RANDOM_CYCLES) & " random cycles match the model");

    -- Summary ------------------------------------------------------------------
    report "Checks: " & integer'image(checks) & ", errors: " & integer'image(errors);
    if errors = 0 then
      report "TEST PASSED";
    else
      if wf_errors = errors then
        report "Every failure is a read-during-write check: RD1/RD2 return the old " &
               "value when rs1 or rs2 equals rd during a write. Make the register " &
               "file write-first, or set CHECK_WRITE_FIRST to false if WB is " &
               "forwarded to ID somewhere else.";
      end if;
      report "TEST FAILED" severity failure;
    end if;
    sim_done <= true;
    wait;
  end process;

end architecture sim;
