library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.addressmap.all;

-------- MEMORY MAPPED I/O BRIDGE: Address decoder for register map ----------------------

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
    MMIO_Addr       : OUT STD_LOGIC_VECTOR(10 downto 0);
    MMIO_WR_Data    : OUT STD_LOGIC_VECTOR(31 downto 0)
);
end entity mmio_top;



architecture rtl of mmio_top is


begin

process(Funct3,ADDR,ReadFlag,WriteFlag,WriteData)
begin
-------------- DEFAULT SIGNAL STATES ------------------------
    IsIOFlag <= '1';
    MMIO_CS <= '0';
    MMIO_WR_EN <= '0';
    MMIO_RD_EN <= '0';
    DM_WR_EN <= '0';
    case ADDR(31 downto 28) is
    ----------- TO DATA MEMORY --------------------
        when DataMem_BASE_ADDR(31 downto 28) =>
            IsIOFlag <= '0';
            MMIO_CS <= '0';
            DM_WR_EN <= WriteFlag;
    ---------- TO MMIO CONTROLLER -----------------
        when MMIO_BASE_ADDR(31 downto 28) => 
            IsIOFlag <= '1';
            MMIO_CS <= '1';
            MMIO_WR_EN <= WriteFlag;
            MMIO_RD_EN <= ReadFlag;
                --------- TO VIDEO CONTROLLER -----------------
        when Video_BASE_ADDR(31 downto 28) => 
            IsIOFlag <= '1';
            MMIO_CS <= '0';
        when others =>
            IsIOFlag <= '1';
            MMIO_CS <= '0';
    end case;
end process;

DM_Addr <= ADDR;
DM_WriteData <= WriteData;
DM_Funct3 <= Funct3;

MMIO_Addr <= ADDR(12 downto 2);
MMIO_WR_Data <= WriteData;

end architecture rtl;    
