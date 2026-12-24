library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;



entity mmio_top is
port
(
    Funct3      : IN STD_LOGIC_VECTOR(2 downto 0);
    ADDR        : IN STD_LOGIC_VECTOR(31 downto 0);
    ReadFlag    : IN STD_LOGIC;
    WriteFlag   : IN STD_LOGIC;
    WriteData   : IN STD_LOGIC_VECTOR(31 downto 0);
------------ DATA MEMORY outputs -------------------------
    DM_WR_EN        : OUT STD_LOGIC;
    DM_Addr         : OUT STD_LOGIC_VECTOR(31 downto 0);
    DM_WriteData    : OUT STD_LOGIC_VECTOR(31 downto 0);
    DM_Funct3       : OUT STD_LOGIC_VECTOR(2 downto 0);
------------- OUTPUT TO WRITEBACK STAGE PIPELINE ---------
    IsIOFlag        : OUT STD_LOGIC;
------------ MMIO CONTROLLER outputs ---------------------
    MMIO_CS         : OUT STD_LOGIC;
    MMIO_WR_EN      : OUT STD_LOGIC;
    MMIO_RD_EN      : OUT STD_LOGIC;
    MMIO_Addr       : OUT STD_LOGIC_VECTOR(31 downto 0);
    MMIO_WR_Data    : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity mmio_top;



architecture rtl of mmio_top is




begin





end architecture rtl;    
