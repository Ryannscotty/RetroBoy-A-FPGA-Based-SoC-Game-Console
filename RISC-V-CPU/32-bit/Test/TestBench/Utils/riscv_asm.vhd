library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;



package riscv_asm is 

constant x0  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(0,5));
constant x1  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(1,5));
constant x2  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(2,5));
constant x3  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(3,5));
constant x4  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(4,5));
constant x5  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(5,5));
constant x6  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(6,5));
constant x7  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(7,5));
constant x8  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(8,5));
constant x9  : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(9,5));
constant x10 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(10,5));
constant x11 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(11,5));
constant x12 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(12,5));
constant x13 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(13,5));
constant x14 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(14,5));
constant x15 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(15,5));
constant x16 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(16,5));
constant x17 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(17,5));
constant x18 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(18,5));
constant x19 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(19,5));
constant x20 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(20,5));
constant x21 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(21,5));
constant x22 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(22,5));
constant x23 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(23,5));
constant x24 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(24,5));
constant x25 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(25,5));
constant x26 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(26,5));
constant x27 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(27,5));
constant x28 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(28,5));
constant x29 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(29,5));
constant x30 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(30,5));
constant x31 : STD_LOGIC_VECTOR(4 downto 0) := STD_LOGIC_VECTOR(TO_UNSIGNED(31,5));
----------------------- ABI REGISTER NAMES --------------------------------------------
constant zero : STD_LOGIC_VECTOR(4 downto 0) := x0;
constant ra : STD_LOGIC_VECTOR(4 downto 0) := x1;
constant sp : STD_LOGIC_VECTOR(4 downto 0) := x2;
constant gp : STD_LOGIC_VECTOR(4 downto 0) := x3;
constant tp : STD_LOGIC_VECTOR(4 downto 0) := x4;
constant t0 : STD_LOGIC_VECTOR(4 downto 0) := x5;
constant t1 : STD_LOGIC_VECTOR(4 downto 0) := x6;
constant t2 : STD_LOGIC_VECTOR(4 downto 0) := x7;
constant fp : STD_LOGIC_VECTOR(4 downto 0) := x8;
constant s0 : STD_LOGIC_VECTOR(4 downto 0) := x8;
constant s1 : STD_LOGIC_VECTOR(4 downto 0) := x9;
constant a0 : STD_LOGIC_VECTOR(4 downto 0) := x10;
constant a1 : STD_LOGIC_VECTOR(4 downto 0) := x11;
constant a2 : STD_LOGIC_VECTOR(4 downto 0) := x12;
constant a3 : STD_LOGIC_VECTOR(4 downto 0) := x13;
constant a4 : STD_LOGIC_VECTOR(4 downto 0) := x14;
constant a5 : STD_LOGIC_VECTOR(4 downto 0) := x15;
constant a6 : STD_LOGIC_VECTOR(4 downto 0) := x16;
constant a7 : STD_LOGIC_VECTOR(4 downto 0) := x17;
constant s2 : STD_LOGIC_VECTOR(4 downto 0) := x18;
constant s3 : STD_LOGIC_VECTOR(4 downto 0) := x19;
constant s4 : STD_LOGIC_VECTOR(4 downto 0) := x20;
constant s5 : STD_LOGIC_VECTOR(4 downto 0) := x21;
constant s6 : STD_LOGIC_VECTOR(4 downto 0) := x22;
constant s7 : STD_LOGIC_VECTOR(4 downto 0) := x23;
constant s8 : STD_LOGIC_VECTOR(4 downto 0) := x24;
constant s9 : STD_LOGIC_VECTOR(4 downto 0) := x25;
constant s10 : STD_LOGIC_VECTOR(4 downto 0) := x26;
constant s11 : STD_LOGIC_VECTOR(4 downto 0) := x27;
constant t3 : STD_LOGIC_VECTOR(4 downto 0) := x28;
constant t4 : STD_LOGIC_VECTOR(4 downto 0) := x29;
constant t5 : STD_LOGIC_VECTOR(4 downto 0) := x30;
constant t6 : STD_LOGIC_VECTOR(4 downto 0) := x31;

------------------- PROCEDURES & FUNCTIONS --------------------------------
function RTYPE
(
    funct7  : STD_LOGIC_VECTOR(6 downto 0);
    rs2     : STD_LOGIC_VECTOR(4 downto 0);
    rs1     : STD_LOGIC_VECTOR(4 downto 0);
    funct3  : STD_LOGIC_VECTOR(2 downto 0);
    rd      : STD_LOGIC_VECTOR(4 downto 0);
    opcode  : STD_LOGIC_VECTOR(6 downto 0)
) return STD_LOGIC_VECTOR;


function ADD_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR;

function SUB_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR;

function OR_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR;

function AND_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR;

------------------------------ I-TYPE ISA -----------------------------------------------
function ITYPE
(
    Imm     : STD_LOGIC_VECTOR(31 downto 0);
    rs1     : STD_LOGIC_VECTOR(4 downto 0);
    funct3  : STD_LOGIC_VECTOR(2 downto 0);
    rd      : STD_LOGIC_VECTOR(4 downto 0);
    opcode  : STD_LOGIC_VECTOR(6 downto 0)
) return STD_LOGIC_VECTOR;

function lw(rd : STD_LOGIC_VECTOR(4 downto 0); imm : STD_LOGIC_VECTOR(31 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR;






end package;
package body riscv_asm is 

---------------------- RTYPE INSTRUCTIONS ---------------------------------------
    
function RTYPE(
                        funct7  : STD_LOGIC_VECTOR(6 downto 0);
                        rs2     : STD_LOGIC_VECTOR(4 downto 0);
                        rs1     : STD_LOGIC_VECTOR(4 downto 0);
                        funct3  : STD_LOGIC_VECTOR(2 downto 0);
                        rd      : STD_LOGIC_VECTOR(4 downto 0);
                        opcode  : STD_LOGIC_VECTOR(6 downto 0)
                    ) return STD_LOGIC_VECTOR is 
begin 
return funct7 & rs2 & rs1 & funct3 & rd & opcode;
end function;

function ADD_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR is 
begin 
    return RTYPE("0000000",rs2,rs1,"000",rd,"0110011");
end function;

function SUB_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR is 
begin
    return RTYPE("0100000",rs2,rs1,"000",rd,"0110011");
end function;

function OR_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR is
begin
    return RTYPE("0000000",rs2,rs1,"110",rd,"0110011");
end function;

function AND_i(rd  : STD_LOGIC_VECTOR(4 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0); rs2 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR is
begin
    return RTYPE("0000000",rs2,rs1,"111",rd,"0110011");
end function;

-------------------------------- ITYPE ----------------------------------------------------------------------------

function ITYPE
(
    Imm     : STD_LOGIC_VECTOR(31 downto 0);
    rs1     : STD_LOGIC_VECTOR(4 downto 0);
    funct3  : STD_LOGIC_VECTOR(2 downto 0);
    rd      : STD_LOGIC_VECTOR(4 downto 0);
    opcode  : STD_LOGIC_VECTOR(6 downto 0)
) return STD_LOGIC_VECTOR is 
begin 
    return Imm(11 downto 0) & rs1 & funct3 & rd & opcode;
end function;    


function lw(rd : STD_LOGIC_VECTOR(4 downto 0); imm : STD_LOGIC_VECTOR(31 downto 0); rs1 : STD_LOGIC_VECTOR(4 downto 0))
return STD_LOGIC_VECTOR is 
begin 
    return ITYPE(imm,rs1,"010",rd,"0000011");
end function;
















end package body;





