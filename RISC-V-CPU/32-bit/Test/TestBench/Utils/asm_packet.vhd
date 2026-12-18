library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;


package asm_packet is

    -- Any number of 32-bit instruction words. Declared here in the package (not in the
    -- body) so that files using the package can see it.
    type PROGRAM_TYPE is array (natural range <>) of STD_LOGIC_VECTOR(31 downto 0);

    -- Writes the program to a text file, one instruction per line as 8 hex digits.
    -- The file goes in the simulator's working folder and is overwritten on each call.
    procedure asmpacket(program   : PROGRAM_TYPE;
                        file_name : STRING := "../asmpacket.txt"
                        );
end package;



package body asm_packet is

    procedure asmpacket(program   : PROGRAM_TYPE;
                        file_name : STRING := "../asmpacket.txt"
                        ) is
        file txt_file           : TEXT open WRITE_MODE is file_name;
        variable currentline    : LINE;
    begin

        for i in program'range loop
            WRITE(currentline, TO_HEX_STRING(program(i)));
            WRITELINE(txt_file, currentline);
        end loop;

        FILE_CLOSE(txt_file);

    end procedure;

end package body;
