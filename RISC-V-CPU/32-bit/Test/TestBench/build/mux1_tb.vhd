library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.MATH_REAL.all;
use ieee.std_logic_textio.all;

library std;
use std.textio.all;

entity mux1_tb is 
end entity mux1_tb;



architecture rtl of mux1_tb is

signal PCTarget,PCPlus4,PCNext      : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
signal PCSrc                        : STD_LOGIC := '0';

------------------------- TESTBENCH SETTINGS ---------------------------------------------
-- Value of PCSrc that should put PCTarget on PCNext (the other value selects PCPlus4).
-- '1' is the usual convention: PCSrc = 1 means "branch/jump taken".
constant SEL_TARGET  : STD_LOGIC := '1';

constant NUM_RANDOM  : natural   := 200;     -- number of random vectors after the directed ones
constant T_SETTLE    : time      := 10 ns;   -- time between applying inputs and checking PCNext

------------------------- STIMULUS GENERATOR ------------------------------------------
type stim_gen is array (natural range <>) of STD_LOGIC_VECTOR(31 downto 0);
constant STIMULUS1   : stim_gen(0 to 3) :=
(
    X"1B98CA53",
    X"DEADBEEF",
    X"DEAD468D",
    X"BEEFA873"
);

constant STIMULUS2   : stim_gen(0 to 3) :=
(
    X"1B98CA53",
    X"4867850A",
    X"6078460F",
    X"BEEFDEAD"
);

-- 32 bit random vector, built from two 16 bit halves because integer is only 32 bit signed
procedure rand_slv
(
    variable seed1, seed2   : inout positive;
    variable result         : out   STD_LOGIC_VECTOR(31 downto 0)
) is
    variable r : real;
begin
    uniform(seed1, seed2, r);
    result(31 downto 16) := std_logic_vector(to_unsigned(integer(floor(r * 65536.0)), 16));
    uniform(seed1, seed2, r);
    result(15 downto 0)  := std_logic_vector(to_unsigned(integer(floor(r * 65536.0)), 16));
end procedure rand_slv;
------------------------------------------------------------------------------------------
-------------------------------- RESPONSE CHECKER ----------------------------------------
function to_hex (v : STD_LOGIC_VECTOR(31 downto 0)) return string is
    variable l : line;
    variable s : string(1 to 8);
begin
    hwrite(l, v);
    s := l.all;
    deallocate(l);
    return s;
end function to_hex;

-- reference model of the mux
function expected_PCNext
(
    sel     : STD_LOGIC;
    target  : STD_LOGIC_VECTOR(31 downto 0);
    plus4   : STD_LOGIC_VECTOR(31 downto 0)
) return STD_LOGIC_VECTOR is
begin
    if sel = SEL_TARGET then
        return target;
    else
        return plus4;
    end if;
end function expected_PCNext;

procedure check
(
    constant sel        : in    STD_LOGIC;
    constant target     : in    STD_LOGIC_VECTOR(31 downto 0);
    constant plus4      : in    STD_LOGIC_VECTOR(31 downto 0);
    constant actual     : in    STD_LOGIC_VECTOR(31 downto 0);
    variable checks     : inout natural;
    variable errors     : inout natural
) is
    variable expected : STD_LOGIC_VECTOR(31 downto 0);
begin
    expected := expected_PCNext(sel, target, plus4);
    checks   := checks + 1;

    if actual /= expected then
        errors := errors + 1;
        report "MISMATCH: PCSrc=" & STD_LOGIC'image(sel) &
               " PCTarget=0x" & to_hex(target) &
               " PCPlus4=0x"  & to_hex(plus4) &
               " | expected PCNext=0x" & to_hex(expected) &
               " got 0x" & to_hex(actual)
            severity error;
    end if;
end procedure check;
------------------------------------------------------------------------------------------
begin 
-----------------------------------------------------------------------------------------
    dut: entity work.mux1(RTL)
        port map
        (
            PCSrc => PCSrc,
            PCTarget => PCTarget,
            PCPlus4 => PCPlus4,
            PCNext => PCNext
        );
------------------------------------------------------------------------------------------

    stim_proc: process

        variable seed1      : positive := 2026;
        variable seed2      : positive := 1113;
        variable rnd        : real;
        variable v_target   : STD_LOGIC_VECTOR(31 downto 0);
        variable v_plus4    : STD_LOGIC_VECTOR(31 downto 0);
        variable v_sel      : STD_LOGIC;
        variable checks     : natural := 0;
        variable errors     : natural := 0;

        -- drive one vector into the DUT, let it settle, check the output
        procedure apply
        (
            constant sel    : in STD_LOGIC;
            constant target : in STD_LOGIC_VECTOR(31 downto 0);
            constant plus4  : in STD_LOGIC_VECTOR(31 downto 0)
        ) is
        begin
            PCSrc    <= sel;
            PCTarget <= target;
            PCPlus4  <= plus4;
            wait for T_SETTLE;
            check(sel, target, plus4, PCNext, checks, errors);
        end procedure apply;

    begin

        ---------------- DIRECTED: every STIMULUS1 x STIMULUS2 pair, both selects ----------
        -- STIMULUS1 drives PCTarget, STIMULUS2 drives PCPlus4
        for i in STIMULUS1'range loop
            for j in STIMULUS2'range loop
                apply('0', STIMULUS1(i), STIMULUS2(j));
                apply('1', STIMULUS1(i), STIMULUS2(j));
            end loop;
        end loop;

        ---------------- RANDOM ------------------------------------------------------------
        for n in 1 to NUM_RANDOM loop
            rand_slv(seed1, seed2, v_target);
            rand_slv(seed1, seed2, v_plus4);
            uniform(seed1, seed2, rnd);
            if rnd < 0.5 then
                v_sel := '0';
            else
                v_sel := '1';
            end if;
            apply(v_sel, v_target, v_plus4);
        end loop;

        ---------------- SUMMARY -----------------------------------------------------------
        report "mux1_tb: " & integer'image(checks) & " checks, " &
               integer'image(errors) & " errors";

        assert errors = 0
            report "mux1_tb FAILED"
            severity failure;

        report "mux1_tb PASSED";
        wait;   -- no clock in this bench, so the simulation ends here

    end process stim_proc;

end architecture;
