library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;
use std.textio.all;

-- Self-checking test for the synchronous instruction memory (instr_mem) and
-- the fetch arrangement DataPath_Top uses with it (C2, option 1):
--   * the PC register loads PC_NEXT = PC + 4
--   * the memory reads the same PC_NEXT on the same clock edge, so it always
--     holds the instruction at the current PC
--   * while reset is high the memory reads the reset address (0) instead,
--     because the memory output has no reset of its own
--   * while Fetch is stalled the PC holds and the memory is not enabled, so
--     both keep their values
--
-- The memory is loaded with branchpacket.txt so every address holds a
-- different word; the testbench reads the same file to know what to expect.
-- Checked at every falling edge:
--   1. INSTR is the word at the current PC (including right after reset)
--   2. the PC went up by 4 on the last rising edge, or held if Fetch was stalled
-- A mismatch is reported with severity error, which RunSimulationSuite.py
-- counts as a failed test.

entity instruction_mem is
    generic
    (
        Program     : STRING := "branchpacket.txt"
    );
end entity instruction_mem;

architecture sim of instruction_mem is

    constant ADDR_BITS  : integer := 6;                 -- the memory's default size, 64 words
    type WORDS is array (0 to 2**ADDR_BITS - 1) of STD_LOGIC_VECTOR(31 downto 0);

    -- the same file the memory loads: one 8-digit hex word per line, missing words are 0
    impure function load(file_name : string) return WORDS is
        file f       : text open read_mode is file_name;
        variable l   : line;
        variable w   : WORDS := (others => (others => '0'));
        variable i   : integer := 0;
    begin
        while not endfile(f) and i <= WORDS'high loop
            readline(f, l);
            if l'length > 0 then
                hread(l, w(i));
                i := i + 1;
            end if;
        end loop;
        return w;
    end function;

    constant EXPECTED   : WORDS := load(Program);

    signal CLK          : STD_LOGIC := '0';
    signal RST          : STD_LOGIC := '1';
    signal RUNNING      : BOOLEAN   := TRUE;
    signal STALLF       : STD_LOGIC := '0';
    signal PC           : STD_LOGIC_VECTOR(31 downto 0);
    signal PC_NEXT      : STD_LOGIC_VECTOR(31 downto 0);
    signal FETCH_ADDR   : STD_LOGIC_VECTOR(31 downto 0);
    signal FETCH_EN     : STD_LOGIC;
    signal INSTR        : STD_LOGIC_VECTOR(31 downto 0);

begin

    CLK     <= not CLK after 5 ns when RUNNING else '0';     -- rising edges at 5, 15, 25 ... ns
    RST     <= '1', '0' after 12 ns;
    STALLF  <= '0', '1' after 100 ns, '0' after 120 ns;     -- Fetch stalled for the edges at 105 and 115 ns
    RUNNING <= FALSE after 300 ns;                          -- stops the clock, ending the simulation

    ----------------------- the fetch stage, as in DataPath_Top ----------------------
    U_ADDER : entity work.adder1
        port map (PC => PC, PC_NEXT => PC_NEXT);

    U_PC : entity work.program_counter
        port map (CLKIN => CLK, STALLF => STALLF, RST => RST, PC_NEXT => PC_NEXT, PC => PC);

    FETCH_ADDR <= (others => '0') when RST = '1' else PC_NEXT;      -- reset address while in reset
    FETCH_EN   <= '1' when STALLF = '0' else '0';                   -- read only when Fetch is not stalled

    U_IMEM : entity work.instr_mem
        generic map (INSTRUC_MEM_HEXFILE => Program)
        port map (CLK => CLK, FETCH_EN => FETCH_EN, FETCHADDR_IN => FETCH_ADDR, INSTRUCTIONS => INSTR);

    ----------------------- checks, at every falling edge ----------------------------
    check: process
        variable prev_pc     : STD_LOGIC_VECTOR(31 downto 0);
        variable prev_valid  : BOOLEAN := FALSE;    -- prev_pc was taken out of reset
        variable was_stalled : STD_LOGIC := '0';    -- STALLF at the last rising edge
        variable word        : integer;
        variable errors      : natural := 0;
        variable checks      : natural := 0;
        variable stalls_seen : natural := 0;
        variable L           : line;
    begin
        wait until falling_edge(CLK);               -- first falling edge, after one rising edge in reset
        while RUNNING loop
            word := to_integer(unsigned(PC(ADDR_BITS + 1 downto 2)));

            write(L, string'("PC = ")); hwrite(L, PC);
            write(L, string'("   INSTRUCTION = ")); hwrite(L, INSTR);
            if RST = '1' then write(L, string'("   (reset)")); end if;
            if was_stalled = '1' then write(L, string'("   (held by stall)")); end if;
            writeline(output, L);

            -- 1. the memory output belongs to the current PC
            checks := checks + 1;
            if INSTR /= EXPECTED(word) then
                report "at PC " & to_hstring(PC) & " the memory gives " & to_hstring(INSTR)
                     & ", expected " & to_hstring(EXPECTED(word)) severity error;
                errors := errors + 1;
            end if;

            -- 2. the PC stepped by 4, or held during a stall
            if prev_valid and RST = '0' then
                checks := checks + 1;
                if was_stalled = '1' then
                    stalls_seen := stalls_seen + 1;
                    if PC /= prev_pc then
                        report "PC moved from " & to_hstring(prev_pc) & " to " & to_hstring(PC)
                             & " while Fetch was stalled" severity error;
                        errors := errors + 1;
                    end if;
                elsif unsigned(PC) /= unsigned(prev_pc) + 4 then
                    report "PC went from " & to_hstring(prev_pc) & " to " & to_hstring(PC)
                         & ", expected +4" severity error;
                    errors := errors + 1;
                end if;
            end if;

            prev_pc     := PC;
            prev_valid  := RST = '0';
            was_stalled := STALLF;                  -- STALLF is steady until the next rising edge
            wait until falling_edge(CLK) or not RUNNING;
        end loop;

        if stalls_seen /= 2 then
            report "expected 2 stalled clock edges, saw " & integer'image(stalls_seen) severity error;
            errors := errors + 1;
        end if;

        if errors = 0 then
            write(L, "PASS: " & integer'image(checks) & " checks, the memory always held the instruction at the current PC");
        else
            write(L, "FAIL: " & integer'image(errors) & " error(s) in " & integer'image(checks) & " checks");
        end if;
        writeline(output, L);
        wait;
    end process;

end architecture sim;
