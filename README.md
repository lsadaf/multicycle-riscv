# Micro-Programmed RISC-V CPU

This repository contains the design and implementation of a **micro-programmed, multi-cycle RISC-V CPU (RV32I subset)** written in **SystemVerilog**.  
The project demonstrates the principles of **microprogrammed control**, where control signals are generated from a microcode ROM instead of hardwired logic.

---

## Features

- **RISC-V Subset Implemented**
  - Arithmetic & logic: `ADD`, `SUB`, `SLT`, `AND`, `OR`
  - Immediate operations: `ADDI`, `ANDI`, `ORI`, `SLTI`
  - Memory operations: `LW`, `SW`
  - Control flow: `BEQ`, `JAL`

- **Microprogrammed Control Unit**
  - **Control Address Register (CAR)** holds the current microinstruction address
  - **Control Buffer Register (CBR)** stores the current microinstruction
  - **Branching logic** selects the next microinstruction based on `opcode`, `funct3`, and `funct7`
  - **Control ROM** initialized from `micro-instructions.txt` defines:
    - `PCWrite`, `RegWrite`, `MemWrite`, `IRWrite`
    - Multiplexer selects (`AdrSrc`, `ResultSrc`, `ALUSrcA`, `ALUSrcB`)
    - `ImmSrc` (immediate generation type)
    - `ALUControl` (arithmetic/logic operation)

- **Multi-Cycle Datapath**
  - Reuses hardware across multiple cycles to save area
  - Components: PC, OldPC, IR, register file, ALU, adders, multiplexers
  - Supports I-type, R-type, S-type, B-type, and J-type immediate encodings
  - ALU and PC updates sequenced by microinstructions

- **Memory**
  - Single-ported RAM initialized from `riscvtest.txt` via `$readmemh`
  - Word-aligned, 32-bit words

---

## Repository Structure

- `top.sv` — top-level SystemVerilog module (CPU + memory)
- `micro-instructions.txt` — binary microinstructions loaded into control ROM (`$readmemb`)
- `riscvtest.txt` — machine program loaded into RAM for simulation (`$readmemh`)
- Supporting SystemVerilog modules are included within `top.sv`:
  - `controller.sv` — microprogrammed control unit
  - `datapath.sv` — multi-cycle datapath
  - `alu.sv`, `regfile.sv`, `extend.sv`, `mux2.sv`, `mux3.sv`, `flop.sv`, `flopr.sv`, `flopenr.sv`, `adder.sv`
  - `mem.sv` — single-ported RAM
  - `testbench.sv` — self-checking testbench

---

## Microinstruction Sequencing

- **Fetch** → **FetchCheck** → **Decode**
- Decode branches to:
  - **R-type** ALU ops (`ADD`, `SUB`, `SLT`, `AND`, `OR`)
  - **I-type** immediate ops (`ADDI`, `ANDI`, `ORI`, `SLTI`)
  - **Load/Store** routines (`LW`, `SW`)
  - **Branch/Jump** routines (`BEQ`, `JAL`)

Each state sets control signals to drive the datapath.  
For example:
- `Fetch` sets `IRWrite=1`, `PCWrite=1`, `AdrSrc=0`
- `Execute R-type` selects `SrcA=RegA`, `SrcB=RegB`, and `ALUControl` based on `funct3`/`funct7`
- `MemAdr` uses ALU to calculate addresses for `LW` and `SW`

---

## Simulation & Testing

The included testbench:
- Generates clock/reset
- Instantiates the top-level CPU + memory
- Monitors memory writes

**Expected behavior:**
- Simulation prints **“Simulation succeeded”** when the CPU writes the value `25` to memory address `100`.
- Any incorrect behavior triggers **“Simulation failed”**.

Additionally, debug `$display` calls in the datapath and controller trace:
- Current instruction & PC
- ALU inputs/outputs
- Register file updates

---

## Running the Project

### Icarus Verilog
```bash
# Compile
iverilog -g2012 -o sim top.sv

# Run
vvp sim
```
## Verilator
```
verilator -Wall --cc --exe --build -std=sv top.sv
./obj_dir/Vtop
```
