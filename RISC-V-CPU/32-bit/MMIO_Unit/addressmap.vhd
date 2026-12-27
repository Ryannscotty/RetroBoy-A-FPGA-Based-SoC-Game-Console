library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;





package addressmap is
                                                                                        
constant DataMem_BASE_ADDR     : STD_LOGIC_VECTOR(31 downto 0) := b"0000_0000_0000_0000_0000_0000_0000_0000"; 
constant Video_BASE_ADDR       : STD_LOGIC_VECTOR(31 downto 0) := b"1100_0000_0000_0000_0000_0000_0000_0000"; 
constant MMIO_BASE_ADDR        : STD_LOGIC_VECTOR(31 downto 0) := b"1111_0000_0000_0000_0000_0000_0000_0000"; 
constant SystemIO_BASE_ADDR    : STD_LOGIC_VECTOR(31 downto 0) := b"1111_0000_0000_0000_0000_0000_0000_0000";
constant Timer1_BASE_ADDR      : STD_LOGIC_VECTOR(31 downto 0) := b"1111_0000_0000_0000_0000_0000_1000_0000";
constant Timer2_BASE_ADDR      : STD_LOGIC_VECTOR(31 downto 0) := b"1111_0000_0000_0000_0000_0001_0000_0000";
constant Timer3_BASE_ADDR      : STD_LOGIC_VECTOR(31 downto 0) := b"1111_0000_0000_0000_0000_0001_1000_0000";
constant TestGPIO_BASE_ADDR    : STD_LOGIC_VECTOR(31 downto 0) := b"1111_0000_0000_0000_0000_0010_0000_0000";
constant UART0_BASE_ADDR       : STD_LOGIC_VECTOR(31 downto 0) := b"1111_0000_0000_0000_0000_0010_1000_0000";
---------------------------------------------------------------------------------------------------------------
constant SET_LED0   : STD_LOGIC_VECTOR(4 downto 0) := "00001";
constant CLEAR_LED0 : STD_LOGIC_VECTOR(4 downto 0) := "00010";
constant READ_LED0  : STD_LOGIC_VECTOR(4 downto 0) := "00111";

end package;













