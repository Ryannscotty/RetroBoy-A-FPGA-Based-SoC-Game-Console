library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;




entity mmio_controller is
port 
(
------------ INPUTS ------------------
    MMIO_CS         : IN STD_LOGIC;
    MMIO_WR_EN      : IN STD_LOGIC;
    MMIO_RD_EN      : IN STD_LOGIC;
    MMIO_Addr_IN    : IN STD_LOGIC_VECTOR(31 downto 0);
    MMIO_WR_Data    : IN STD_LOGIC_VECTOR(31 downto 0);
-------- OUTPUT -------------------
    MMIO_ReadData   : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity mmio_controller;




architecture rtl of mmio_controller is



begin















end architecture rtl;













