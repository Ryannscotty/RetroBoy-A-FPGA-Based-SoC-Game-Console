--------------------------------------------------------------------------------
-- alu_tb.vhd
-- Self-checking testbench for alu.vhd and aludec.vhd
--
--   1. Hand-picked corner cases: overflow, borrow, SLT where the subtraction
--      overflows, shift amounts above 31, sign fill on SRA
--   2. Random vectors compared against a reference model. The model is built
--      differently from the ALU (ripple-carry adder, bit-by-bit shifts, a
--      compare that scans from the top bit), so one mistake can't hide in both.
--   3. The ALU decoder for every instruction class, including addi with a
--      negative immediate
--
-- Both ALUResult and Zero are checked on every vector.
-- VHDL-93 compatible. Compile alu.vhd and aludec.vhd first, then run until
-- it finishes ("run all").
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity alu_tb is
  generic (
    RANDOM_VECTORS : natural := 10000;
    MAX_MESSAGES   : natural := 20        -- mismatches printed in full
  );
end entity alu_tb;

architecture sim of alu_tb is

  subtype word is std_logic_vector(31 downto 0);
  subtype ctl  is std_logic_vector(3 downto 0);

  constant C_ADD  : ctl := "0000";
  constant C_SUB  : ctl := "1000";
  constant C_SLL  : ctl := "0001";
  constant C_SLT  : ctl := "0010";
  constant C_SLTU : ctl := "0011";
  constant C_XOR  : ctl := "0100";
  constant C_SRL  : ctl := "0101";
  constant C_SRA  : ctl := "1101";
  constant C_OR   : ctl := "0110";
  constant C_AND  : ctl := "0111";

  type ctl_array is array (natural range <>) of ctl;
  constant ALL_OPS : ctl_array(0 to 9) :=
    (C_ADD, C_SUB, C_SLL, C_SLT, C_SLTU, C_XOR, C_SRL, C_SRA, C_OR, C_AND);

  -- 1. Corner cases: operation, SrcA, SrcB, expected result -----------------
  type corner_vec is record
    c        : ctl;
    a, b     : word;
    expected : word;
  end record;
  type corner_array is array (natural range <>) of corner_vec;
  constant CORNERS : corner_array := (
    (C_ADD,  x"7FFFFFFF", x"00000001", x"80000000"),   -- signed overflow wraps
    (C_ADD,  x"FFFFFFFF", x"00000001", x"00000000"),   -- carry out is dropped, Zero = 1
    (C_SUB,  x"00000005", x"00000005", x"00000000"),   -- equal operands, Zero = 1 (beq)
    (C_SUB,  x"00000000", x"00000001", x"FFFFFFFF"),   -- borrow
    (C_SUB,  x"80000000", x"00000001", x"7FFFFFFF"),   -- signed overflow wraps
    (C_SLT,  x"FFFFFFFF", x"00000001", x"00000001"),   -- -1 < 1
    (C_SLT,  x"00000001", x"FFFFFFFF", x"00000000"),   -- 1 < -1 is false
    (C_SLT,  x"80000000", x"7FFFFFFF", x"00000001"),   -- SrcA - SrcB overflows
    (C_SLT,  x"7FFFFFFF", x"80000000", x"00000000"),   -- SrcA - SrcB overflows
    (C_SLT,  x"00000005", x"00000005", x"00000000"),   -- equal is not less
    (C_SLTU, x"FFFFFFFF", x"00000001", x"00000000"),   -- large unsigned
    (C_SLTU, x"00000001", x"FFFFFFFF", x"00000001"),
    (C_SLL,  x"00000001", x"0000001F", x"80000000"),   -- shift by 31
    (C_SLL,  x"00000003", x"00000021", x"00000006"),   -- 33: only SrcB(4:0) = 1 counts
    (C_SRL,  x"80000000", x"0000001F", x"00000001"),   -- zero fill
    (C_SRL,  x"F0000000", x"FFFFFFE4", x"0F000000"),   -- only SrcB(4:0) = 4 counts
    (C_SRA,  x"80000000", x"0000001F", x"FFFFFFFF"),   -- sign fill
    (C_SRA,  x"7FFFFFF0", x"00000004", x"07FFFFFF"),   -- positive: zero fill
    (C_SRA,  x"80000001", x"00000000", x"80000001"),   -- shift by 0
    (C_XOR,  x"12345678", x"12345678", x"00000000"),
    (C_OR,   x"F0F0F0F0", x"0F0F0F0F", x"FFFFFFFF"),
    (C_AND,  x"F0F0F0F0", x"0F0F0F0F", x"00000000"),
    (C_AND,  x"FFFF0000", x"12345678", x"12340000")
  );

  -- 3. Decoder cases: instruction, opb5, funct7b5, funct3, ALUOp, expected ----
  type dec_vec is record
    name     : string(1 to 7);
    opb5     : std_logic;
    funct7b5 : std_logic;
    funct3   : std_logic_vector(2 downto 0);
    ALUOp    : std_logic_vector(1 downto 0);
    expected : ctl;
  end record;
  type dec_array is array (natural range <>) of dec_vec;
  constant DECODER : dec_array := (
    ("add    ", '1', '0', "000", "10", C_ADD),
    ("sub    ", '1', '1', "000", "10", C_SUB),
    ("sll    ", '1', '0', "001", "10", C_SLL),
    ("slt    ", '1', '0', "010", "10", C_SLT),
    ("sltu   ", '1', '0', "011", "10", C_SLTU),
    ("xor    ", '1', '0', "100", "10", C_XOR),
    ("srl    ", '1', '0', "101", "10", C_SRL),
    ("sra    ", '1', '1', "101", "10", C_SRA),
    ("or     ", '1', '0', "110", "10", C_OR),
    ("and    ", '1', '0', "111", "10", C_AND),
    ("addi   ", '0', '0', "000", "10", C_ADD),
    ("addi -1", '0', '1', "000", "10", C_ADD),       -- bit 30 set by the immediate
    ("slti   ", '0', '1', "010", "10", C_SLT),
    ("sltiu  ", '0', '1', "011", "10", C_SLTU),
    ("xori   ", '0', '1', "100", "10", C_XOR),
    ("ori    ", '0', '1', "110", "10", C_OR),
    ("andi   ", '0', '1', "111", "10", C_AND),
    ("slli   ", '0', '0', "001", "10", C_SLL),
    ("srli   ", '0', '0', "101", "10", C_SRL),
    ("srai   ", '0', '1', "101", "10", C_SRA),
    ("lw     ", '0', '1', "010", "00", C_ADD),
    ("sb     ", '1', '1', "000", "00", C_ADD),
    ("jalr   ", '1', '1', "000", "00", C_ADD),
    ("lui    ", '1', '1', "111", "00", C_ADD),
    ("auipc  ", '0', '1', "101", "00", C_ADD),
    ("beq    ", '1', '0', "000", "01", C_SUB),
    ("bne    ", '1', '1', "001", "01", C_SUB),
    ("blt    ", '1', '0', "100", "01", C_SLT),
    ("bge    ", '1', '1', "101", "01", C_SLT),
    ("bltu   ", '1', '0', "110", "01", C_SLTU),
    ("bgeu   ", '1', '1', "111", "01", C_SLTU)
  );

  signal SrcA       : word := (others => '0');
  signal SrcB       : word := (others => '0');
  signal ALUControl : ctl  := C_ADD;
  signal ALUResult  : word;
  signal Zero       : std_logic;

  signal opb5       : std_logic := '0';
  signal funct7b5   : std_logic := '0';
  signal funct3     : std_logic_vector(2 downto 0) := "000";
  signal ALUOp      : std_logic_vector(2 downto 0) := "000";
  signal DecControl : ctl;
  signal FUNCT7_IN  : std_logic_vector(6 downto 0) := (others => '0');
  -- Value as hex digits ('X' for undefined nibbles)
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
      else
        s(i) := DIGITS(to_integer(unsigned(nib)) + 1);
      end if;
    end loop;
    return s;
  end function;

  -- Value as binary digits
  function bits(v : std_logic_vector) return string is
    variable w : std_logic_vector(1 to v'length) := v;
    variable s : string(1 to v'length);
  begin
    for i in s'range loop
      case w(i) is
        when '0'    => s(i) := '0';
        when '1'    => s(i) := '1';
        when others => s(i) := 'X';
      end case;
    end loop;
    return s;
  end function;

  function op_name(c : ctl) return string is
  begin
    if    c = C_ADD  then return "ADD";
    elsif c = C_SUB  then return "SUB";
    elsif c = C_SLL  then return "SLL";
    elsif c = C_SLT  then return "SLT";
    elsif c = C_SLTU then return "SLTU";
    elsif c = C_XOR  then return "XOR";
    elsif c = C_SRL  then return "SRL";
    elsif c = C_SRA  then return "SRA";
    elsif c = C_OR   then return "OR";
    elsif c = C_AND  then return "AND";
    else                  return "???";
    end if;
  end function;

  -- Reference model ------------------------------------------------------------
  function ripple_add(a, b : word; cin : std_logic) return word is
    variable r : word;
    variable c : std_logic := cin;
  begin
    for i in 0 to 31 loop
      r(i) := a(i) xor b(i) xor c;
      c    := (a(i) and b(i)) or (a(i) and c) or (b(i) and c);
    end loop;
    return r;
  end function;

  -- unsigned a < b: the first differing bit from the top decides
  function ult(a, b : word) return boolean is
  begin
    for i in 31 downto 0 loop
      if a(i) /= b(i) then
        return b(i) = '1';
      end if;
    end loop;
    return false;
  end function;

  -- signed a < b: different signs, the negative one is smaller;
  -- same sign, the unsigned order is the same as the signed order
  function slt(a, b : word) return boolean is
  begin
    if a(31) /= b(31) then
      return a(31) = '1';
    end if;
    return ult(a, b);
  end function;

  function model(a, b : word; c : ctl) return word is
    variable r : word := (others => '0');
    variable n : natural range 0 to 31;
  begin
    n := to_integer(unsigned(b(4 downto 0)));
    if c = C_ADD then
      r := ripple_add(a, b, '0');
    elsif c = C_SUB then
      r := ripple_add(a, not b, '1');                -- a + (not b) + 1
    elsif c = C_SLL then
      for i in 0 to 31 loop
        if i >= n then
          r(i) := a(i - n);
        end if;
      end loop;
    elsif c = C_SRL or c = C_SRA then
      for i in 0 to 31 loop
        if i + n <= 31 then
          r(i) := a(i + n);
        elsif c = C_SRA then
          r(i) := a(31);
        end if;
      end loop;
    elsif c = C_SLT then
      if slt(a, b) then
        r(0) := '1';
      end if;
    elsif c = C_SLTU then
      if ult(a, b) then
        r(0) := '1';
      end if;
    elsif c = C_XOR then
      r := a xor b;
    elsif c = C_OR then
      r := a or b;
    elsif c = C_AND then
      r := a and b;
    end if;
    return r;
  end function;

begin

  dut_alu : entity work.alu
    port map (
      SrcA       => SrcA,
      SrcB       => SrcB,
      FUNCT7_IN => FUNCT7_IN,
      ALUControl => ALUControl,
      ALUResult  => ALUResult,
      Zero       => Zero
    );

  dut_dec : entity work.alu_dec
    port map (
      opb5       => opb5,
      funct3     => funct3,
      funct7b5   => funct7b5,
      ALUOp      => ALUOp,
      ALUControl => DecControl
    );

  stimulus : process
    variable checks     : natural := 0;
    variable errors     : natural := 0;
    variable test_start : natural := 0;
    variable seed1      : positive := 11;
    variable seed2      : positive := 23;
    variable ra, rb     : word;
    variable rc         : ctl;

    procedure check_alu(a, b : word; c : ctl; expected : word; what : string) is
      variable expected_zero : std_logic;
    begin
      SrcA       <= a;
      SrcB       <= b;
      ALUControl <= c;
      wait for 1 ns;
      if expected = x"00000000" then
        expected_zero := '1';
      else
        expected_zero := '0';
      end if;
      checks := checks + 1;
      if ALUResult /= expected or Zero /= expected_zero then
        errors := errors + 1;
        if errors <= MAX_MESSAGES then
          report what & ": " & op_name(c) & " 0x" & hex(a) & ", 0x" & hex(b) &
                 ": expected 0x" & hex(expected) & " Zero=" & std_logic'image(expected_zero) &
                 ", got 0x" & hex(ALUResult) & " Zero=" & std_logic'image(Zero)
            severity error;
        end if;
      end if;
    end procedure;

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

    impure function rand_int(lo, hi : integer) return integer is
      variable r : real;
    begin
      uniform(seed1, seed2, r);
      return lo + integer(trunc(r * real(hi - lo + 1)));
    end function;

    -- Mostly random words, with the values that break ALUs mixed in often
    impure function rand_word return word is
    begin
      case rand_int(0, 7) is
        when 0      => return x"00000000";
        when 1      => return x"FFFFFFFF";
        when 2      => return x"80000000";
        when 3      => return x"7FFFFFFF";
        when others => return std_logic_vector(to_unsigned(rand_int(0, 65535), 16)) &
                              std_logic_vector(to_unsigned(rand_int(0, 65535), 16));
      end case;
    end function;

  begin
    report "alu_tb started";

    -- 1. Corner cases ----------------------------------------------------------
    for i in CORNERS'range loop
      assert model(CORNERS(i).a, CORNERS(i).b, CORNERS(i).c) = CORNERS(i).expected
        report "testbench bug: reference model disagrees with corner case " & integer'image(i)
        severity failure;
      check_alu(CORNERS(i).a, CORNERS(i).b, CORNERS(i).c, CORNERS(i).expected,
                "corner case " & integer'image(i));
    end loop;
    test_done("1. " & integer'image(CORNERS'length) & " corner cases");

    -- 2. Random vectors against the reference model ----------------------------
    for n in 1 to RANDOM_VECTORS loop
      rc := ALL_OPS(rand_int(0, 9));
      ra := rand_word;
      rb := rand_word;
      check_alu(ra, rb, rc, model(ra, rb, rc), "random vector " & integer'image(n));
    end loop;
    test_done("2. " & integer'image(RANDOM_VECTORS) & " random vectors match the model");

    -- 3. ALU decoder -------------------------------------------------------------
    for i in DECODER'range loop
      opb5     <= DECODER(i).opb5;
      funct7b5 <= DECODER(i).funct7b5;
      funct3   <= DECODER(i).funct3;
      ALUOp    <= DECODER(i).ALUOp;
      wait for 1 ns;
      checks := checks + 1;
      if DecControl /= DECODER(i).expected then
        errors := errors + 1;
        if errors <= MAX_MESSAGES then
          report "aludec, " & DECODER(i).name & ": expected " & bits(DECODER(i).expected) &
                 " (" & op_name(DECODER(i).expected) & "), got " & bits(DecControl) &
                 " (" & op_name(DecControl) & ")"
            severity error;
        end if;
      end if;
    end loop;
    test_done("3. ALU decoder, " & integer'image(DECODER'length) & " instruction cases");

    -- Summary --------------------------------------------------------------------
    report "Checks: " & integer'image(checks) & ", errors: " & integer'image(errors);
    if errors = 0 then
      report "TEST PASSED";
    else
      report "TEST FAILED" severity failure;
    end if;
    wait;
  end process;

end architecture sim;
