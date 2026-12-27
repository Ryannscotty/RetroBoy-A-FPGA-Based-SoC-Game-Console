library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;




entity DataPath_Top is 
port
(
----------------- INPUT ---------------------------------
    INSTRUC_MEM_IN          : IN STD_LOGIC_VECTOR(31 downto 0);
----------------- INPUT; FOM CONTROL UNIT: POST DECODE STAGE PIPELINE --------------------------------
    CLK                     : IN STD_LOGIC;
    RESET                   : IN STD_LOGIC;
    ResultSrc               : IN STD_LOGIC_VECTOR(1 downto 0);
    Memory_Write_Enable     : IN STD_LOGIC;
    JUMP                    : IN STD_LOGIC;
    BRANCH                  : IN STD_LOGIC;
    ALUSrc                  : IN STD_LOGIC;
    ImmSrc_CONTROL          : IN STD_LOGIC_VECTOR(2 downto 0);
    Register_Write_Enable   : IN STD_LOGIC;
    JALR_SEL                : IN STD_LOGIC;
    Funct7_out              : IN STD_LOGIC;
    ALUControl              : IN STD_LOGIC_VECTOR(4 downto 0);
--------------- INPUTS FROM MMIO BRIDGE TO MMIO CONTROLLER -------------------------------------
    MMIO_CS                 : IN STD_LOGIC;
    MMIO_Addr_IN            : IN STD_LOGIC_VECTOR(10 downto 0);
--------------- INPUT TO WRITEBACK STAGE PIPELINE ---------------------------------------
    IsIOFlag                : IN STD_LOGIC;
----------------- OUTPUTS  ----------------------------------
    INSTRUC_MEM_DECODE      : OUT STD_LOGIC_VECTOR(31 downto 0);
-------------------- OUTPUT/INPUT to/from DATA MEM Block ---------------
    DataMem_RD_IN           : IN STD_LOGIC_VECTOR(31 downto 0);
---------------- OUTPUTS/INPUTS TO INSTRUCTION MEMORY  ---------------------------------
    Fetchaddress_OUT        : OUT STD_LOGIC_VECTOR(31 downto 0);
    FetchEnable_OUT         : OUT STD_LOGIC;
----------------- OUTPUT TO MMIO BRIDGE ----------------------------------------------
    MMIO_Funct3             : OUT STD_LOGIC_VECTOR(2 downto 0);
    MMIO_ReadFlag           : OUT STD_LOGIC;
    MMIO_WRFlag             : OUT STD_LOGIC;
    MMIO_WriteData          : OUT STD_LOGIC_VECTOR(31 downto 0);
    MMIO_Addr               : OUT STD_LOGIC_VECTOR(31 downto 0);
----------------- INPUTS FROM IO CORE ---------------------------------------------
    TESTLED_CORE_RD         : IN STD_LOGIC_VECTOR(31 downto 0);
----------------- OUTPUT TO IO CORES ----------------------------------------------
    TestLedCore_CS          : OUT STD_LOGIC;
    IO_CORE_REG_ADDR        : OUT STD_LOGIC_VECTOR(4 downto 0);
---------------- INPUTS/OUTPUTS FROM HAZARD UNIT TOP LEVEL -------------------------
    STALLF                  : IN STD_LOGIC;
    STALLD                  : IN STD_LOGIC;
    FLUSHE                  : IN STD_LOGIC;
    FLUSHD                  : IN STD_LOGIC;
    ForwardA_E_IN           : IN STD_LOGIC_VECTOR(1 downto 0);
    ForwardB_E_IN           : IN STD_LOGIC_VECTOR(1 downto 0);
    ResultSrc_E             : OUT STD_LOGIC_VECTOR(1 downto 0);
    RS1_EXE                 : OUT STD_LOGIC_VECTOR(4 downto 0);
    RS2_EXE                 : OUT STD_LOGIC_VECTOR(4 downto 0);
    RD_MEM                  : OUT STD_LOGIC_VECTOR(4 downto 0);
    RD_WB                   : OUT STD_LOGIC_VECTOR(4 downto 0);
    RS1_D_OUT               : OUT STD_LOGIC_VECTOR(4 downto 0);
    RS2_D_OUT               : OUT STD_LOGIC_VECTOR(4 downto 0);
    RD_E_OUT                : OUT STD_LOGIC_VECTOR(4 downto 0);
    PCSRC                   : OUT STD_LOGIC;
    RegWrite_MEM            : OUT STD_LOGIC;
    RegWrite_WB             : OUT STD_LOGIC
);
end entity DataPath_Top;


architecture rtl of DataPath_Top is

signal nRST     : STD_LOGIC;
signal ADDR_WB  : STD_LOGIC_VECTOR(1 downto 0);
signal FUNCT3   : STD_LOGIC_VECTOR(2 downto 0);
signal ReadData : STD_LOGIC_VECTOR(31 downto 0);
signal load     : STD_LOGIC;
------------------ Register file Params -----------------------
signal RD1_INT,RD2_INT                                   : STD_LOGIC_VECTOR(31 downto 0);
------------------ sign extender Params -----------------------
signal ImmExt_D                                          : STD_LOGIC_VECTOR(31 downto 0);
--------------------- FETCH PIPEPINE PARAMS -----------------------------
signal PC_NEXT_FETCH,PC_OUT_FETCH_i,PC_PLUS_4_OUT        : STD_LOGIC_VECTOR(31 downto 0);
signal INSTR_MEM_OUT_D_INTERNAL                          : STD_LOGIC_VECTOR(31 downto 0);
-------------------- DECODE PIPELINE PARAMS -----------------------------
signal PC_OUT_D_INT,PCPLUS4_OUT_D_INT                    : STD_LOGIC_VECTOR(31 downto 0);
-------------------- EXECUTE PIPELINE PARAMS --------------------------------------------
signal RD1_EXE_OUT_INT      : STD_LOGIC_VECTOR(31 downto 0);
signal RD2_EXE_OUT_INT      : STD_LOGIC_VECTOR(31 downto 0);
signal PC_EXE_OUT_INT       : STD_LOGIC_VECTOR(31 downto 0);
signal RD_EXE_OUT_INT       : STD_LOGIC_VECTOR(4 downto 0);
signal ImmExt_EXE_OUT_INT   : STD_LOGIC_VECTOR(31 downto 0);
signal PCPlus4_OUT_EXE_INT  : STD_LOGIC_VECTOR(31 downto 0);
signal ResultSrc_EXE_OUT_INT    : STD_LOGIC_VECTOR(1 downto 0);               
signal Memory_Write_Enable_EXE_OUT_INT  : STD_LOGIC := '0';       
signal JUMP_EXE_OUT_INT     : STD_LOGIC := '0';                      
signal BRANCH_EXE_OUT_INT   : STD_LOGIC := '0';                    
signal ALUSrc_EXE_OUT_INT   : STD_LOGIC := '0';                    
signal Register_Write_Enable_EXE_OUT_INT    : STD_LOGIC := '0';   
signal JALR_SEL_EXE_OUT_INT : STD_LOGIC := '0';                  
signal Funct7_out_EXE_OUT_INT   : STD_LOGIC := '0';              
signal ALUControl_EXE_OUT_INT   : STD_LOGIC_VECTOR(4 downto 0);
signal PCSrc_EXE_OUT            : STD_LOGIC := '0';
signal ZERO                     : STD_LOGIC := '0';
signal PCTarget_EXE_OUT         : STD_LOGIC_VECTOR(31 downto 0);
signal PCTarget_ADDER_OUT       : STD_LOGIC_VECTOR(31 downto 0);
signal SRCA_EXE_OUT             : STD_LOGIC_VECTOR(31 downto 0);
signal SRCB_EXE_OUT             : STD_LOGIC_VECTOR(31 downto 0);
signal Funct3_EXE_OUT_INT       : STD_LOGIC_VECTOR(2 downto 0);
signal Funct3_MEM_OUT_INT       : STD_LOGIC_VECTOR(2 downto 0);
signal ALUResult_EXE_OUT        : STD_LOGIC_VECTOR(31 downto 0);
-------------------- MEMORY PIPEPINE PARAMS -------------------------------------------------
signal Register_Write_Enable_MEM_OUT_INT : STD_LOGIC := '0';
signal ResultSrc_MEM_OUT_INT :  STD_LOGIC_VECTOR(1 downto 0);
signal Memory_Write_Enable_MEM_OUT_INT : STD_LOGIC := '0';
signal ALUResult_MEM_OUT_INT   : STD_LOGIC_VECTOR(31 downto 0);
signal WriteData_MEM_OUT_INT  : STD_LOGIC_VECTOR(31 downto 0);
signal RD_MEM_OUT_INT   : STD_LOGIC_VECTOR(4 downto 0);
signal PCPLUS4_MEM_OUT_INT  : STD_LOGIC_VECTOR(31 downto 0);
------------------- WRITEBACK PIPEPINE PARAMS -------------------------------------------------
signal RegWrite_WB_OUT_INT      :   STD_LOGIC; 
signal ResultSRC_WB_OUT_INT     :   STD_LOGIC_VECTOR(1 downto 0);
signal ALUResult_WB_OUT_INT     :   STD_LOGIC_VECTOR(31 downto 0);    
signal DataMem_RD_WB_OUT_INT    :   STD_LOGIC_VECTOR(31 downto 0); 
signal RD_WB_OUT_INT            :   STD_LOGIC_VECTOR(4 downto 0); 
signal PCPLUS4_WB_OUT_INT       :   STD_LOGIC_VECTOR(31 downto 0);
signal RESULT                   :   STD_LOGIC_VECTOR(31 downto 0);
------------------- HAZARD UNIT PARAMS ----------------------------------------------------------
signal SrcA_E_Hazard_OUT        :   STD_LOGIC_VECTOR(31 downto 0);
signal SrcB_E_Hazard_OUT        :   STD_LOGIC_VECTOR(31 downto 0);
signal RS1_E_Hazard_in          :   STD_LOGIC_VECTOR(4 downto 0);
signal RS2_E_Hazard_in          :   STD_LOGIC_VECTOR(4 downto 0);
-------------------- INSTRUCTION MEMORY ----------------------------------------------------------
signal Fetchaddress             : STD_LOGIC_VECTOR(31 downto 0);
signal FetchEnable              : STD_LOGIC;
---------------------- MMIO CONTROLLER ------------------------------------------------------------
signal LE_ReadData              : STD_LOGIC_VECTOR(31 downto 0);
signal MMIO_RD_WB_OUT_INT       : STD_LOGIC_VECTOR(31 downto 0);
signal IsIOFlag_OUT_INT         : STD_LOGIC;
signal MMIO_RD_IN_INT           : STD_LOGIC_VECTOR(31 downto 0);

begin



nRST <= NOT RESET;


---------------------- FETCH/DECODE STAGE PIPEPINE -------------------------------------------------

Fetchaddress <= (others => '0') when RESET = '1' else PC_NEXT_FETCH;
FetchEnable <= '1' when STALLF = '0' else '0';

Fetchaddress_OUT <= Fetchaddress;
FetchEnable_OUT <= FetchEnable;

PROG_COUNTER: entity work.program_counter
                port map
                (
                    CLKIN => CLK,
                    STALLF => STALLF,
                    RST => RESET,
                    PC_NEXT => PC_NEXT_FETCH, -- input from mux1 
                    PC => PC_OUT_FETCH_i  
                );


MULTIPLEXER_1: entity work.mux1
                port map
                (
                    PCSrc => PCSrc_EXE_OUT, -- incoming from execute pipeline stage 
                    PCTarget => PCTarget_EXE_OUT, -- incoming from execute pipeline stage 
                    PCPlus4 => PC_PLUS_4_OUT, -- incoming from fetch pipeline stage 
                    PCNext => PC_NEXT_FETCH -- output to program counter block 
                );

PCSRC <= PCSrc_EXE_OUT;

PROG_COUNTER_PLUS_4: entity work.adder1
                    port map 
                    (
                        PC => PC_OUT_FETCH_i,
                        PC_NEXT => PC_PLUS_4_OUT    
                    );


FETCH_PIPELINE: entity work.dec_pipeline
                    port map 
                    (
                        CLKIN => CLK,
                        STALLD  => STALLD,
                        RESET => RESET,
                        CLR => FLUSHD,
                        INSTRUCTION_MEM_IN => INSTRUC_MEM_IN,
                        PC_IN => PC_OUT_FETCH_i,
                        PCPLUS4_IN => PC_PLUS_4_OUT, 
                        INSTRUCTION_MEM_OUT_D => INSTR_MEM_OUT_D_INTERNAL,
                        PC_OUT_D => PC_OUT_D_INT,
                        PCPLUS4_OUT_D => PCPLUS4_OUT_D_INT  
                    );

INSTRUC_MEM_DECODE <= INSTR_MEM_OUT_D_INTERNAL;  -- output to control unit AND REQUIRED PIPELINES -----

---------------------- DECODE/EXECUTE STAGE PIPELINE -------------------------------------------------

reg_file_inst: entity work.reg_file
 port map(
    CLKIN => CLK,
    nRST => nRST,
    rs1 => INSTR_MEM_OUT_D_INTERNAL(19 downto 15),
    rs2 => INSTR_MEM_OUT_D_INTERNAL(24 downto 20),
    ------ input from WRITEBACK STAGE PIPELINE ------
    rd => RD_WB_OUT_INT,
    WD3 => RESULT,
    WE3 => RegWrite_WB_OUT_INT,
    ------ outputs to execute pipeline --------
    RD1 => RD1_INT,
    RD2 => RD2_INT
);                      

signextender_inst: entity work.signextender
 port map(
    INSTR_SRC => INSTR_MEM_OUT_D_INTERNAL(31 downto 7),
    ImmSrc => ImmSrc_CONTROL,
    ImmExt => ImmExt_D
);                              

DECODE_PIPELINE: entity work.exe_pipeline
                    port map
                    (
                        CLK => CLK,
                        CLR => FLUSHE,
                        RESET => RESET,
----------- INPUTS FROM CONTROL UNIT DECODE STAGE PIPELINE ----------
                        ResultSrc_DEC_IN => ResultSrc,                 
                        Memory_Write_Enable_DEC_IN => Memory_Write_Enable,       
                        JUMP_DEC_IN => JUMP,                    
                        BRANCH_DEC_IN  => BRANCH,                  
                        ALUSrc_DEC_IN  => ALUSrc,                 
                        Register_Write_Enable_DEC_IN => Register_Write_Enable,    
                        JALR_SEL_DEC_IN => JALR_SEL,                 
                        Funct7_out_DEC_IN  => Funct7_out,              
                        ALUControl_DEC_IN  => ALUControl,              
                        Funct3_DEC_IN  => INSTR_MEM_OUT_D_INTERNAL(14 downto 12),
----------- INPUTS FROM REGISTER FILE -------------------------------
                        RD1_IN  => RD1_INT,        
                        RD2_IN  => RD2_INT,        
----------- INPUTS FROM FETCH PIPELINE -------------------------------
                        PC_DEC_IN  => PC_OUT_D_INT,     
                        RD_DEC_IN  => INSTR_MEM_OUT_D_INTERNAL(11 downto 7),     
                        PCPlus4_DEC_IN => PCPLUS4_OUT_D_INT, 
----------- INPUTS FROM FETCH PIPELINE -------------------------------
                        ImmExt_IN  => ImmExt_D,     
--------------------- OUTPUTS TO EXECUTE PIPELINE --------------------
                        RD1_EXE_OUT => RD1_EXE_OUT_INT,
                        RD2_EXE_OUT => RD2_EXE_OUT_INT,
                        PC_EXE_OUT  => PC_EXE_OUT_INT,    
                        RD_EXE_OUT  => RD_EXE_OUT_INT,    
                        ImmExt_EXE_OUT => ImmExt_EXE_OUT_INT, 
                        PCPlus4_EXE_OUT => PCPLUS4_OUT_EXE_INT,
                        ResultSrc_EXE_OUT => ResultSrc_EXE_OUT_INT,              
                        Memory_Write_Enable_EXE_OUT => Memory_Write_Enable_EXE_OUT_INT,       
                        JUMP_EXE_OUT  => JUMP_EXE_OUT_INT,                    
                        BRANCH_EXE_OUT => BRANCH_EXE_OUT_INT,                   
                        ALUSrc_EXE_OUT => ALUSrc_EXE_OUT_INT,                   
                        Register_Write_Enable_EXE_OUT => Register_Write_Enable_EXE_OUT_INT,    
                        JALR_SEL_EXE_OUT  => JALR_SEL_EXE_OUT_INT,                
                        Funct7_out_EXE_OUT  => Funct7_out_EXE_OUT_INT,              
                        ALUControl_EXE_OUT  => ALUControl_EXE_OUT_INT,
                        Funct3_EXE_OUT  => Funct3_EXE_OUT_INT,
------------------------- INPUTS FROM INSTRUCTION MEMORY FOR HAZARD UNIT ----------------------------
                        RS1_D => INSTR_MEM_OUT_D_INTERNAL(19 downto 15),
                        RS2_D => INSTR_MEM_OUT_D_INTERNAL(24 downto 20),
------------------------ OUTPUTS TO HAZARD UNIT BLOCK -----------------------------------------------
                        RS1_E => RS1_E_Hazard_in,
                        RS2_E => RS2_E_Hazard_in   
                    );
RS1_D_OUT   <= INSTR_MEM_OUT_D_INTERNAL(19 downto 15);
ResultSrc_E <= ResultSrc_EXE_OUT_INT;
RS2_D_OUT   <= INSTR_MEM_OUT_D_INTERNAL(24 downto 20);
RS1_EXE <= RS1_E_Hazard_in;
RS2_EXE <= RS2_E_Hazard_in;
RD_E_OUT <= RD_EXE_OUT_INT;
---------------------- EXECUTE/MEMORY STAGE PIPELINE ------------------------------------

alu_inst: entity work.alu
 port map(
    SrcA => SRCA_EXE_OUT,
    SrcB => SRCB_EXE_OUT,
    ALUControl => ALUControl_EXE_OUT_INT,
    Funct7_IN => Funct7_out_EXE_OUT_INT,
    ALUResult => ALUResult_EXE_OUT,
    Zero => Zero
);      

mux2_inst: entity work.mux2
 port map(
    ALUSrc => ALUSrc_EXE_OUT_INT,
    RD2 => SrcB_E_Hazard_OUT,
    ImmExt => ImmExt_EXE_OUT_INT,
    SrcB => SRCB_EXE_OUT
);

adder2_inst: entity work.adder2
 port map(
    ImmExt => ImmExt_EXE_OUT_INT,
    PC => PC_EXE_OUT_INT,
    PCTarget => PCTarget_ADDER_OUT
);

-- jalr jumps to (rs1 + imm) with bit 0 cleared; the ALU already computes rs1 + imm for jalr
PCTarget_EXE_OUT <= ALUResult_EXE_OUT(31 downto 1) & '0' when JALR_SEL_EXE_OUT_INT = '1'
                    else PCTarget_ADDER_OUT;
PCSrc_EXE_OUT <= (JUMP_EXE_OUT_INT OR (ZERO AND BRANCH_EXE_OUT_INT));
 -- auipc: the ALU adds PC + imm, so ALU input A is the PC instead of rs1
SRCA_EXE_OUT <= PC_EXE_OUT_INT when ALUControl_EXE_OUT_INT = "10011" else SrcA_E_Hazard_OUT;                   

MEM_PIPELINE: entity work.mem_pipeline 
                port map
                (
                    CLK => CLK,
                    CLR => RESET,
                ------------------ INPUT ------------------------------------------------------
                    Register_Write_Enable_EXE_IN => Register_Write_Enable_EXE_OUT_INT,
                    ResultSrc_EXE_IN => ResultSrc_EXE_OUT_INT,
                    Memory_Write_Enable_EXE_IN => Memory_Write_Enable_EXE_OUT_INT,
                    ALUResult_EXE_IN => ALUResult_EXE_OUT,
                    WriteData_MEM_IN => SrcB_E_Hazard_OUT,
                    RD_EXE_OUT_IN   => RD_EXE_OUT_INT,
                    PCPLUS4_OUT_D_IN => PCPlus4_OUT_EXE_INT,
                    Funct3_EXE_IN => Funct3_EXE_OUT_INT,
                ------------------ OUTPUTS -------------------------------------------------------
                    Register_Write_Enable_MEM_OUT => Register_Write_Enable_MEM_OUT_INT,
                    ResultSrc_MEM_OUT   => ResultSrc_MEM_OUT_INT,
                    Memory_Write_Enable_MEM_OUT => Memory_Write_Enable_MEM_OUT_INT,
                    ALUResult_MEM_OUT   => ALUResult_MEM_OUT_INT,
                    WriteData_MEM_OUT => WriteData_MEM_OUT_INT,
                    RD_MEM_OUT  => RD_MEM_OUT_INT,
                    PCPLUS4_MEM_OUT => PCPLUS4_MEM_OUT_INT,
                    Funct3_MEM_OUT => Funct3_MEM_OUT_INT
                    
                );


load <= '1' when ResultSrc_MEM_OUT_INT = "01" else '0';               
---------------------- OUTPUTS TO MMIO BRIDGE -------------------------
MMIO_Funct3 <= Funct3_MEM_OUT_INT;
MMIO_ReadFlag   <= load;
MMIO_WRFlag <= Memory_Write_Enable_MEM_OUT_INT;
MMIO_WriteData  <= WriteData_MEM_OUT_INT;
MMIO_Addr   <= ALUResult_MEM_OUT_INT;
--------------------- MEMORY/WRITEBACK STAGE PIPELINE -----------------------------------
WRITEBACK_PIEPLINE: entity work.wb_pipeline
                    port map
                    (
                    CLK => CLK,
                    CLR => RESET,
                    -------------- INPUTS ---------------------------------------
                    RegWrite_WB_IN => Register_Write_Enable_MEM_OUT_INT,
                    ResultSRC_WB_IN => ResultSrc_MEM_OUT_INT,
                    ALUResult_WB_IN => ALUResult_MEM_OUT_INT,
                    MMIO_RD_WB_IN => MMIO_RD_IN_INT, -- input from MMIO Controller read data module
                    IsIOFlag    => IsIOFlag,
                    RD_WB_IN => RD_MEM_OUT_INT,
                    PCPLUS4_WB_IN => PCPLUS4_MEM_OUT_INT,
                    ALUResult_WB_BITS => ALUResult_MEM_OUT_INT(1 downto 0),
                    FUNCT3_MEM_IN => Funct3_MEM_OUT_INT,
                    ------------- OUTPUTS ---------------------------------------
                    ALUResult_WB_BITS_OUT => ADDR_WB,
                    IsIOFlag_OUT    => IsIOFlag_OUT_INT,
                    FUNCT3_WB_OUT => FUNCT3,
                    RegWrite_WB_OUT => RegWrite_WB_OUT_INT,
                    ResultSRC_WB_OUT => ResultSRC_WB_OUT_INT,
                    ALUResult_WB_OUT => ALUResult_WB_OUT_INT,
                    MMIO_RD_WB_OUT => MMIO_RD_WB_OUT_INT,
                    RD_WB_OUT => RD_WB_OUT_INT,
                    PCPLUS4_WB_OUT => PCPLUS4_WB_OUT_INT
                    
                    );
------------------ MUX for Load Extenders INPUT ----------------

LE_ReadData <= MMIO_RD_WB_OUT_INT when IsIOFlag_OUT_INT = '1' else DataMem_RD_IN; 

-------- BLOCK FOR LOAD EXTENDER ---------------------
LoadExtender: entity work.loadextender 
                port map
                (
                    -- inputs ---
                    raw_word => LE_ReadData,  -- input from data memory block module or MMIO  
                    addr_WB => ADDR_WB,
                    funct3_WB => FUNCT3,
                    -- outputs --
                    ReadData => ReadData
                );

mux3_inst: entity work.mux3
 port map(
    RESULT_Src => ResultSRC_WB_OUT_INT,
    ALU_RESULT => ALUResult_WB_OUT_INT,
    READ_MEM_DATA =>  ReadData,
    PCPLus4 => PCPLUS4_WB_OUT_INT,
    RESULT_OUT => RESULT
);      
----------------- OUTPUTS TO HAZARD UNIT (MEM / WB stages) --------
RD_MEM       <= RD_MEM_OUT_INT;
RegWrite_MEM <= Register_Write_Enable_MEM_OUT_INT;
RD_WB        <= RD_WB_OUT_INT;
RegWrite_WB  <= RegWrite_WB_OUT_INT;
------------------------------------------------------
--------------------------- HAZARD UNIT PLUG-INs -----------------------------------------------
hazard_unit_mux1_inst: entity work.hazard_unit_mux1
 port map
 (
    ForwardA_E => ForwardA_E_IN,
    RD1 => RD1_EXE_OUT_INT,
    WB_Result => RESULT,
    ALUResult => ALUResult_MEM_OUT_INT,
    SRCA => SrcA_E_Hazard_OUT
);


hazard_unit_mux2_inst: entity work.hazard_unit_mux2
 port map
 (
    ForwardB_E => ForwardB_E_IN,
    RD2 => RD2_EXE_OUT_INT,
    WB_Result => RESULT,
    ALUResult => ALUResult_MEM_OUT_INT,
    RD2_MUX2_IN => SrcB_E_Hazard_OUT
);





----------------------------------------- MMIO CONTROLLER UNIT ------------------------------------------
MMIO_CONTROLLER: entity work.mmio_controller
                    port map
                    (
                    ------------- INPUT FROM MMIO BRIDGE --------------------
                        MMIO_CS => MMIO_CS,
                        MMIO_Addr_IN => MMIO_Addr_IN(10 downto 5),
                    ------------ INPUTS FROM IO CORE(Read Data) -----------
                        TESTLED_CORE_RD_Data => TESTLED_CORE_RD,    
                    
                    -------- OUTPUT TO WRITEBACK_PIEPLINE ------------------------
                        ReadData_OUT => MMIO_RD_IN_INT,   
                    -------- OUTPUTS TO IO CORES --------------------------
                        TestLedCore_CS => TestLedCore_CS
                    );

IO_CORE_REG_ADDR <= MMIO_Addr_IN(4 downto 0);











end architecture rtl;
