-- Testbench for TOP_LEVEL: runs whole frames and writes what a monitor
-- would see (HSYNC, VSYNC, BGR) to Car-Sprite-Renderer.txt, one line per pixel.
--
-- It only uses TOP_LEVEL's own ports, so it doesn't need VHDL-2008 external
-- names (which older GHDL versions don't fully support).
library ieee; use ieee.std_logic_1164.all;
use std.textio.all;

entity RenderFrame_tb is
  generic (FRAMES : integer := 2);
end entity;

architecture sim of RenderFrame_tb is
  constant H_TOTAL : integer := 1024 + 40 + 88 + 104;   -- 1256
  constant V_TOTAL : integer := 600 + 1 + 69 + 10;      -- 680
  constant CLK_DIV : integer := 2;                      -- CLKIN clocks per pixel (100 MHz -> 50 MHz)

  signal clk  : std_logic := '0';
  signal hs, vs : std_logic;
  signal bgr  : std_logic_vector(2 downto 0);
  signal btn  : std_logic_vector(1 downto 0) := "00";   -- buttons: "00" none, "01" left, "10" right
  signal done : boolean := false;
begin
  clk <= not clk after 5 ns when not done;              -- 100 MHz CLKIN

  sprite: entity work.TOP_LEVEL(RTL)
    port map
    (
       CLKIN => clk,
       BTN => btn,
       HSYNC => hs,
       VSYNC => vs,
       BGR => bgr
    );

  recorder: process
    file f      : text open write_mode is "Car-Sprite-Renderer.txt";
    variable l  : line;
  begin
    for n in 1 to FRAMES * H_TOTAL * V_TOTAL + 10 loop
      -- The outputs change once per pixel clock, which is every CLK_DIV
      -- CLKIN clocks. Waiting CLK_DIV falling edges takes one sample per
      -- pixel, at a moment when the outputs have settled.
      for k in 1 to CLK_DIV loop
        wait until falling_edge(clk);
      end loop;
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
