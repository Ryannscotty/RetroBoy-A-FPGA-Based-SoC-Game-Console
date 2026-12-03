library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library std;
use std.textio.all;

-- Shared by instr_mem and data_mem: the memory array type and the loader that
-- fills a memory from the program hex file.
--
-- File format: byte-wide Verilog hex, as written by
--     riscv64-unknown-elf-objcopy -O VHDL prog.elf prog.hex
-- "@xxxxxxxx" sets the byte address, every following two-digit value is one byte.
-- Each memory keeps only the bytes that fall inside its own address range, so
-- both memories can be pointed at the same file.

package mem_pkg is

    type mem_t is array (natural range <>) of STD_LOGIC_VECTOR(31 downto 0);

    impure function load_hex
    (
        file_name   : string;                           -- "" = no file, memory starts at zero
        base_addr   : STD_LOGIC_VECTOR(31 downto 0);    -- byte address of word 0
        addr_width  : natural                           -- memory holds 2**addr_width words
    ) return mem_t;

end package mem_pkg;



package body mem_pkg is

    -- value of one hex digit, -1 if the character is not a hex digit
    function hex_value (c : character) return integer is
    begin
        case c is
            when '0' to '9' => return character'pos(c) - character'pos('0');
            when 'a' to 'f' => return character'pos(c) - character'pos('a') + 10;
            when 'A' to 'F' => return character'pos(c) - character'pos('A') + 10;
            when others     => return -1;
        end case;
    end function hex_value;

    function to_hex (v : unsigned(31 downto 0)) return string is
        constant DIGITS : string(1 to 16) := "0123456789ABCDEF";
        variable s      : string(1 to 8);
    begin
        for i in 0 to 7 loop
            s(8 - i) := DIGITS(to_integer(v(4*i + 3 downto 4*i)) + 1);
        end loop;
        return s;
    end function to_hex;

    impure function load_hex
    (
        file_name   : string;
        base_addr   : STD_LOGIC_VECTOR(31 downto 0);
        addr_width  : natural
    ) return mem_t is
        constant DEPTH      : natural := 2**addr_width;
        constant BASE       : unsigned(31 downto 0) := unsigned(base_addr);

        file     f          : text;
        variable status     : file_open_status;
        variable l          : line;
        variable len        : natural;
        variable c          : character;

        variable mem        : mem_t(0 to DEPTH - 1) := (others => (others => '0'));
        variable addr       : unsigned(31 downto 0) := (others => '0');  -- byte address of the next byte
        variable offset     : unsigned(31 downto 0);
        variable value      : unsigned(31 downto 0);
        variable digits     : natural;
        variable is_addr    : boolean;
        variable index      : natural;
        variable lane       : natural;
        variable total      : natural := 0;
        variable loaded     : natural := 0;
    begin
        if file_name = "" then
            return mem;
        end if;

        file_open(status, f, file_name, read_mode);
        if status /= open_ok then
            report "load_hex: cannot open " & file_name
                severity failure;
            return mem;
        end if;

        while not endfile(f) loop
            readline(f, l);
            len     := l'length;
            value   := (others => '0');
            digits  := 0;
            is_addr := false;

            -- one extra pass with a space, so the last token on the line is finished too
            for i in 1 to len + 1 loop
                if i <= len then
                    read(l, c);
                else
                    c := ' ';
                end if;

                if c = '@' then
                    is_addr := true;
                    value   := (others => '0');
                    digits  := 0;

                elsif hex_value(c) >= 0 then
                    value   := value(27 downto 0) & to_unsigned(hex_value(c), 4);
                    digits  := digits + 1;

                else
                    -- space, tab, CR or end of line: the token is complete
                    if digits > 0 then
                        if is_addr then
                            addr := value;
                        else
                            assert digits = 2
                                report "load_hex: " & file_name & " is not a byte-wide hex file" &
                                       " (generate it with objcopy -O verilog)"
                                severity failure;

                            total  := total + 1;
                            offset := addr - BASE;
                            if addr >= BASE and offset < 4 * DEPTH then
                                -- little endian: byte 0 of a word is bits 7..0
                                index := to_integer(offset(addr_width + 1 downto 2));
                                lane  := to_integer(offset(1 downto 0));
                                mem(index)(8*lane + 7 downto 8*lane) := std_logic_vector(value(7 downto 0));
                                loaded := loaded + 1;
                            end if;
                            addr := addr + 1;
                        end if;
                    end if;
                    value   := (others => '0');
                    digits  := 0;
                    is_addr := false;
                    exit when c = '/';      -- "//" comment: ignore the rest of the line
                end if;
            end loop;
        end loop;

        file_close(f);

        report "load_hex: " & file_name & ": " & integer'image(loaded) & " of " &
               integer'image(total) & " bytes belong to the memory at 0x" & to_hex(BASE)
            severity note;

        return mem;
    end function load_hex;

end package body mem_pkg;
