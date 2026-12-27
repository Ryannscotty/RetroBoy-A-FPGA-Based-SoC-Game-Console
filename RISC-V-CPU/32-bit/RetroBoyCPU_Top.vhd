library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity retroboycpu is 
generic 
(
    INSTRUC_MEM_HEXFILE : STRING := "";
    DATA_MEM_HEXFILE    : STRING := "";
    BITS        : INTEGER := 6
);
port
(
    CLK         : IN STD_LOGIC;
    RESET       : IN STD_LOGIC;
    TestLedS    : OUT STD_LOGIC_VECTOR(2 downto 0)
);
end entity retroboycpu;



architecture rtl of retroboycpu is

--********************************************************************************************************--
--********************************************************************************************************--
--**********************************  DATAPATH CONTROLLER UNITS ******************************************--
--********************************************************************************************************--
--********************************************************************************************************--
signal PC_FETCH     : STD_LOGIC_VECTOR(31 downto 0);
--********************************************************************************************************--
--********************************************************************************************************--
--**********************************  CONTROL UNITS             ******************************************--
--********************************************************************************************************--
--********************************************************************************************************--
signal Register_Write_Enable_D      : STD_LOGIC := '0';
signal ResultSrc_D                  : STD_LOGIC_VECTOR(1 downto 0) := "00";
signal Memory_Write_Enable_D        : STD_LOGIC := '0';
signal ALUControl_D                 : STD_LOGIC_VECTOR(4 downto 0) := "00000";
signal ALUSrc_D                     : STD_LOGIC := '0';
signal ImmSrc_D                     : STD_LOGIC_VECTOR(2 downto 0) := "000";
signal Funct7_out_D                 : STD_LOGIC := '0';
signal JALR_SEL_D                   : STD_LOGIC := '0';
signal JUMP_D,BRANCH_D              : STD_LOGIC := '0';
--********************************************************************************************************--
--********************************************************************************************************--
--**********************************  INSTRUCTION MEMORY UNIT   ******************************************--
--********************************************************************************************************--
--********************************************************************************************************--
signal INSTRUC_MEM_RD   : STD_LOGIC_VECTOR(31 downto 0);
signal INSTRUC_MEM_DECODE_OUT : STD_LOGIC_VECTOR(31 downto 0);
--********************************************************************************************************--
--********************************************************************************************************--
--**********************************  DATA MEMORY UNIT          ******************************************--
--********************************************************************************************************--
--********************************************************************************************************--
signal DM_WR_EN_INT         : STD_LOGIC;
signal DM_Addr_INT          : STD_LOGIC_VECTOR(31 downto 0);
signal DM_WriteData_INT     : STD_LOGIC_VECTOR(31 downto 0);
signal DataMem_RD_IN_INT    : STD_LOGIC_VECTOR(31 downto 0);
signal DM_Funct3_INT        : STD_LOGIC_VECTOR(2 downto 0);
signal IsIOFlag_INT         : STD_LOGIC;
--********************************************************************************************************--
--********************************************************************************************************--
--**********************************  HAZARD UNIT               ******************************************--
--********************************************************************************************************--
--********************************************************************************************************--

signal  ForwardA_E_IN_INT       : STD_LOGIC_VECTOR(1 downto 0);
signal  ForwardB_E_IN_INT       : STD_LOGIC_VECTOR(1 downto 0);
signal  ResultSrc_E_OUT         : STD_LOGIC_VECTOR(1 downto 0);
signal  RS1_EXE_INT             : STD_LOGIC_VECTOR(4 downto 0);
signal  RS2_EXE_INT             : STD_LOGIC_VECTOR(4 downto 0);
signal  RD_MEM_INT              : STD_LOGIC_VECTOR(4 downto 0);
signal  RD_WB_INT               : STD_LOGIC_VECTOR(4 downto 0);
signal  RS1_D_OUT_INT           : STD_LOGIC_VECTOR(4 downto 0);
signal  RS2_D_OUT_INT           : STD_LOGIC_VECTOR(4 downto 0);
signal  RD_E_OUT_INT            : STD_LOGIC_VECTOR(4 downto 0);
signal  PCSRC_INT               : STD_LOGIC;
signal  RegWrite_MEM_INT        : STD_LOGIC;
signal  RegWrite_WB_INT         : STD_LOGIC;
signal  STALL_F_OUT_INT         : STD_LOGIC;
signal  STALL_D_OUT_INT         : STD_LOGIC;
signal  FLUSH_E_OUT_INT         : STD_LOGIC;
signal  FLUSH_D_OUT_INT         : STD_LOGIC;
signal  Fetchaddress_INT        : STD_LOGIC_VECTOR(31 downto 0);
signal  FetchEnable_INT         : STD_LOGIC;
--********************************************************************************************************--
--********************************************************************************************************--
--**********************************  MMIO BRIDGE UNIT          ******************************************--
--********************************************************************************************************--
--********************************************************************************************************--
signal MMIO_Funct3_INT          : STD_LOGIC_VECTOR(2 downto 0);
signal MMIO_ReadFlag_INT        : STD_LOGIC;
signal MMIO_WRFlag_INT          : STD_LOGIC;
signal MMIO_WriteData_INT       : STD_LOGIC_VECTOR(31 downto 0);
signal MMIO_Addr_INT            : STD_LOGIC_VECTOR(31 downto 0);
signal MMIO_CS_INT                  : STD_LOGIC;
signal MMIO_WR_EN_INT               : STD_LOGIC;
signal MMIO_RD_EN_INT               : STD_LOGIC;
signal MMIO_Addr_OUT_INT            : STD_LOGIC_VECTOR(10 downto 0);
signal MMIO_WriteData_OUT_INT       : STD_LOGIC_VECTOR(31 downto 0);
signal IO_CORE_ADDR                 : STD_LOGIC_VECTOR(4 downto 0);
signal TestLed_cs                   : STD_LOGIC;
signal TESTLED_RD_INT               : STD_LOGIC_VECTOR(31 downto 0);

begin



Control_Unit: entity work.control_unit_top
                port map
                (
                --------------- INPUT From FETCH PIPELINE ----------------------------
                    INSTRUCTION_MEMORY_DEC_IN => INSTRUC_MEM_DECODE_OUT,
                -------------- OUTPUT From DECODE STAGE PIPELINE TO DATAPATH_UNIT ---------------------
                    ResultSrc => ResultSrc_D,
                    Memory_Write_Enable => Memory_Write_Enable_D,
                    ALUControl => ALUControl_D,
                    ALUSrc => ALUSrc_D,
                    JUMP => JUMP_D,
                    BRANCH => BRANCH_D,
                --*********** OUTPUT From DECODE PIPELINE To Sign Extender ********--
                    ImmSrc => ImmSrc_D, 
                -------------- OUTPUT From DECODE STAGE PIPELINE TO DATAPATH_UNIT ---------------------
                    Register_Write_Enable => Register_Write_Enable_D,
                    JALR_SEL => JALR_SEL_D,
                    Funct7_out => Funct7_out_D

                );

INSTR_MEM: entity work.instr_mem
            generic map 
            (
                INSTRUC_MEM_HEXFILE  => INSTRUC_MEM_HEXFILE,
                BITS => BITS
            )
            port map
            (
            ---------------- INPUT --------------------------
                CLK => CLK,
                FETCHADDR_IN => Fetchaddress_INT,
                FETCH_EN => FetchEnable_INT,
            ---------------- OUTPUT -------------------------
                INSTRUCTIONS => INSTRUC_MEM_RD
            );

DATA_MEM: entity work.data_mem
            generic map 
            (
                DATA_MEM_HEXFILE => DATA_MEM_HEXFILE,
                BITS => BITS
            )
            port map
            (
                CLKIN => CLK,
                -------- INPUTS From MMIO BRIDGE -----------------
                MEM_WR_EN => DM_WR_EN_INT,
                FUNCT3 => DM_Funct3_INT,
                ALU_RESULT_ADDR => DM_Addr_INT,
                WR_DATA => DM_WriteData_INT,
                --------- OUTPUT To WRITEBACK STAGE PIPELINE --------------------
                RD => DataMem_RD_IN_INT
            );

DATAPATH: entity work.DataPath_Top
                port map
                (
                    ---------------- INPUT From INSTRUCT MEM BLOCK ---------
                    INSTRUC_MEM_IN => INSTRUC_MEM_RD,
                --------------- INPUT From Control Unit To EXECUTE STAGE PIPEPLINE ----------
                    CLK => CLK,
                    RESET => RESET,
                    ResultSrc => ResultSrc_D,
                    Memory_Write_Enable => Memory_Write_Enable_D,
                    JUMP => JUMP_D,
                    BRANCH => BRANCH_D,
                    ALUSrc => ALUSrc_D,
                    ImmSrc_CONTROL => ImmSrc_D,
                    Register_Write_Enable => Register_Write_Enable_D,
                    ---------------- JALR_SEL  Operations -----------------------
                    JALR_SEL => JALR_SEL_D,
                --------------- INPUT From Control Unit To EXECUTE STAGE PIPEPLINE ----------
                    Funct7_out => Funct7_out_D,
                    ALUControl => ALUControl_D,
                ------------ OUTPUTS To Control Unit -------------------------
                    INSTRUC_MEM_DECODE => INSTRUC_MEM_DECODE_OUT,
                ------------ OUTPUTS/INPUTS To Instruction memory BLOCK -------------------
                    Fetchaddress_OUT => Fetchaddress_INT,
                    FetchEnable_OUT  => FetchEnable_INT,
                ------------ INPUT To The WriteBack Stage Pipeline -----------
                   DataMem_RD_IN => DataMem_RD_IN_INT,
                   IsIOFlag => IsIOFlag_INT,
                ------------- OUTPUT TO MMIO BRIDGE's INPUT STAGE ---------------------------
                    MMIO_Funct3 => MMIO_Funct3_INT,
                    MMIO_ReadFlag => MMIO_ReadFlag_INT,
                    MMIO_WRFlag => MMIO_WRFlag_INT,
                    MMIO_WriteData => MMIO_WriteData_INT,
                    MMIO_Addr => MMIO_Addr_INT, 
                ------------ OUTPUTS/INPUT FOR HAZARD_UNIT ---------------------------------
                    ForwardA_E_IN => ForwardA_E_IN_INT,
                    ForwardB_E_IN => ForwardB_E_IN_INT,
                    ResultSrc_E => ResultSrc_E_OUT,
                    RS1_EXE => RS1_EXE_INT,
                    RS2_EXE => RS2_EXE_INT,
                    RD_MEM => RD_MEM_INT,
                    RD_WB => RD_WB_INT,
                    PCSRC => PCSRC_INT,
                    RS1_D_OUT => RS1_D_OUT_INT,
                    RS2_D_OUT => RS2_D_OUT_INT,
                    RegWrite_MEM => RegWrite_MEM_INT,
                    RegWrite_WB  => RegWrite_WB_INT,
                    RD_E_OUT => RD_E_OUT_INT,   
                    STALLF => STALL_F_OUT_INT,
                    STALLD => STALL_D_OUT_INT,
                    FLUSHD => FLUSH_D_OUT_INT,
                    FLUSHE => FLUSH_E_OUT_INT,
                -------------- INPUT FROM IO CORES --------------------------------------------
                    TESTLED_CORE_RD => TESTLED_RD_INT,
                -------------- OUTPUT TO IO CORES ---------------------------------------------
                    TestLedCore_CS => TestLed_cs,
                    IO_CORE_REG_ADDR => IO_CORE_ADDR,
                -------------------------- INPUT TO MMIO CONTROLLER ---------------------------
                    MMIO_CS => MMIO_CS_INT,
                    MMIO_Addr_IN => MMIO_Addr_OUT_INT
                    
                );

HAZARD_UNIT: entity work.hazard_unit_top
                port map
                (
                -------------------- INPUTS -----------------------------------
                    ResultSrcE => ResultSrc_E_OUT(0),
                    RS1_D => RS1_D_OUT_INT,
                    RS2_D => RS2_D_OUT_INT,
                    RS1_E => RS1_EXE_INT,
                    RS2_E => RS2_EXE_INT,
                    RD_E => RD_E_OUT_INT,
                    RD_M => RD_MEM_INT,
                    RegWrite_M => RegWrite_MEM_INT,
                    RD_WB => RD_WB_INT,
                    RegWrite_WB => RegWrite_WB_INT,
                    PCSrc => PCSRC_INT,
                -------------------- OUTPUTS ----------------------------------
                    ForwardA_E => ForwardA_E_IN_INT,
                    ForwardB_E => ForwardB_E_IN_INT,
                    STALL_F_OUT => STALL_F_OUT_INT,
                    STALL_D_OUT => STALL_D_OUT_INT,
                    FLUSH_D_OUT => FLUSH_D_OUT_INT,
                    FLUSH_E_OUT => FLUSH_E_OUT_INT
                    
                );



MMIO_BRIDGE: entity work.mmio_top -- MMIO BRIDGE ----
                port map
                (
                --------------- INPUTS -------------
                    Funct3          => MMIO_Funct3_INT,
                    ADDR            => MMIO_Addr_INT,
                    WriteFlag       => MMIO_WRFlag_INT,
                    ReadFlag        => MMIO_ReadFlag_INT,
                    WriteData       => MMIO_WriteData_INT,
                ------------ OUTPUTS DATA MEMORY BLOCK  -------------------------
                    DM_WR_EN        => DM_WR_EN_INT,
                    DM_Addr         => DM_Addr_INT,
                    DM_WriteData    => DM_WriteData_INT,
                    DM_Funct3       => DM_Funct3_INT, 
                ------------- OUTPUT TO WRITEBACK STAGE PIPELINE INSIDE DATAPATH TOP ---------
                    IsIOFlag        => IsIOFlag_INT,
                ------------ OUTPUTS MMIO CONTROLLER BLOCK INSIDE DATAPATH TOP ---------------------
                     MMIO_CS        => MMIO_CS_INT,
                     MMIO_WR_EN     => MMIO_WR_EN_INT,
                     MMIO_RD_EN     => MMIO_RD_EN_INT, 
                     MMIO_Addr      => MMIO_Addr_OUT_INT,
                     MMIO_WR_Data   => MMIO_WriteData_OUT_INT
                );




TEST_LEDs_CORE: entity work.testled_gpio_core
                port map 
                (
                ----------- INPUT 
                    CLKIN => CLK,
                    RESET => RESET,
                ----------- INPUT 
                    ADDR => IO_CORE_ADDR,
                    WR_Data => MMIO_WriteData_OUT_INT,
                    WR_EN => MMIO_WR_EN_INT,
                    RD_EN => MMIO_RD_EN_INT,
                ----------- INPUT 
                    TestLeds_CS => TestLed_cs,
                ----------- OUTPUT 
                    ReadData => TESTLED_RD_INT,
                ----------- OUTPUT TO GPIO PIN 
                    TestLEDS => TestLedS
                );




end architecture rtl;
