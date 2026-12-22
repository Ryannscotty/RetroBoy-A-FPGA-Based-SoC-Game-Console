# **RETRO BOY CPU**
<p align="center">
  <img src="../../Docs/RetroBoy-RISC-V-CPU-logo.png" width="800" alt="RetroBoyCPU">
</p>

**A 5-stage pipelined RV32I processor in VHDL.**
<p align="center">
  <img src="../../Docs/RISCV_CPU.png" width="800" alt="RISCVCPU">
</p>

**The Memory Mapped IO Unit**
<p align="center">
  <img src="../../Docs/MMIO_Interface.png" width="1000" alt="MMIO">
</p>

## Features
- RV32I base instructions, byte/half loads
- Target: Artix-7 FPGA
## CheckList
- ✅ Implement Single-Cycle Processor
- ✅ Implement 5-stage Pipeline
- ✅ Hazard unit (Data hazards support-->forwarding,stalls)
- ✅ Hazard unit (Control hazards support-->flush,bubbles)
- [ ] Memory-mapped I/O Unit
- [ ] GPIO MMIO Peripheral
- [ ] Test Blinky Led
- [ ] SPI MMIO Peripheral

# **RV32I**

<p align="center">
<img src="../../Docs/RV32I.png" width="800" alt="RV32I">
<p>
  
# **References**
This Processor design is based of the textbook " Digital Design & Computer Architecture RISC-V Edition" By Harris & Harris
<p align="left">
<img src="../../Docs/DD&CA_Harris.png" width="200" alt="RV32I">
<p>
