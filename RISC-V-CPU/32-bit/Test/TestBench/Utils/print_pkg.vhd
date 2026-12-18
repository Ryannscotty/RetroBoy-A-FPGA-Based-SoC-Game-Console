-- print_pkg.vhd
-- Simple print procedure for clean terminal output (VHDL-2008)
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

package print_pkg is
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
  procedure print(msg : string);
  procedure assert_eq(message  : string;
                    predict  : std_logic_vector;
                    expected : std_logic_vector);
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
end package;

package body print_pkg is
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
  procedure print(msg : string) is
    variable l : line;
  begin
    swrite(l, msg);
    writeline(output, l);
  end procedure;
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
procedure assert_eq(message  : string;
                    predict  : std_logic_vector;
                    expected : std_logic_vector) is
begin
if (predict = expected )  then
print("- " & message);
else
report "Error in test '" & message
severity failure;
end if;
end procedure;
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
end package body;

 





