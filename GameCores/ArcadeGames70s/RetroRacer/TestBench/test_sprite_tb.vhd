-- Testbench for test_sprite: runs whole frames and writes what a monitor
-- would see (HSYNC, VSYNC, BGR) to trace.txt, one line per pixel clock.
-- Needs VHDL-2008 for the external name used to reach the internal pixel clock.
library ieee; use ieee.std_logic_1164.all;
use std.textio.all;

entity tb_test_sprite is
  generic (FRAMES : integer := 2);
end entity;

architecture sim of tb_test_sprite is
  constant H_TOTAL : integer := 1024 + 40 + 88 + 104;   -- 1256
  constant V_TOTAL : integer := 600 + 1 + 69 + 10;      -- 680

  signal clk  : std_logic := '0';
  signal hs, vs : std_logic;
  signal bgr  : std_logic_vector(2 downto 0);
  signal done : boolean := false;
begin
  clk <= not clk after 5 ns when not done;              -- 100 MHz CLKIN

  dut: entity work.test_sprite
    port map (CLKIN => clk, HSYNC => hs, VSYNC => vs, BGR => bgr);

  recorder: process
    -- reach inside the design for the 50 MHz pixel clock
    alias pclk is << signal .tb_test_sprite.dut.CLKOUT : std_logic >>;
    file f      : text open write_mode is "trace.txt";
    variable l  : line;
  begin
    for n in 1 to FRAMES * H_TOTAL * V_TOTAL + 10 loop
      wait until rising_edge(pclk);
      write(l, std_logic'image(hs)(2));
      write(l, std_logic'image(vs)(2));
      for i in 2 downto 0 loop
        write(l, std_logic'image(bgr(i))(2));
      end loop;
      writeline(f, l);
    end loop;
    done <= true;                                        -- stops the clock, sim ends
    wait;
  end process;
end architecture;
