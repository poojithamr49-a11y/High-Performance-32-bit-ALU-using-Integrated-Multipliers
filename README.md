# High-Performance-32-bit-ALU-using-Integrated-Multipliers
## Overview

This project presents the design and implementation of a high-performance 32-bit Arithmetic Logic Unit (ALU) using Verilog HDL. The proposed architecture integrates two different multiplication techniques: a sequential Booth multiplier and a parallel Vedic multiplier.

The hybrid multiplier architecture provides flexibility to select between speed-oriented and area-efficient multiplication based on the `mul_mode` control signal.

The design is implemented and verified using Verilog HDL and Xilinx Vivado.

## Project Objectives

- Design a 32-bit ALU supporting arithmetic and logical operations.
- Integrate Booth and Vedic multiplication architectures.
- Implement signed multiplication with a 64-bit product output.
- Optimize the trade-off between speed, area, and power consumption.
- Verify the functionality through simulation and FPGA synthesis.

## Key Features

- 32-bit Arithmetic Logic Unit
- Integrated Booth and Vedic multipliers
- Dynamic multiplier mode selection
- Signed multiplication with 64-bit product
- Arithmetic and logical operations
- Shift and rotate operations
- Set Less Than (SLT) and Absolute Value (ABS)
- Zero Flag and Carry Flag
- Second-order polynomial evaluation using Horner's Rule

## Supported Operations

| Operation | Description |
|---|---|
| ADD | Addition |
| SUB | Subtraction |
| MUL | Multiplication |
| AND | Bitwise AND |
| OR | Bitwise OR |
| XOR | Bitwise XOR |
| NOT | Bitwise NOT |
| NAND | Bitwise NAND |
| NOR | Bitwise NOR |
| XNOR | Bitwise XNOR |
| SLL | Shift Left Logical |
| SRL | Shift Right Logical |
| SRA | Shift Right Arithmetic |
| ROL | Rotate Left |
| ROR | Rotate Right |
| SLT | Set Less Than |
| ABS | Absolute Value |

## Multiplier Architecture

### Booth Multiplier

The Booth multiplier uses a sequential radix-2 Booth encoding technique to perform signed multiplication. It generates partial products iteratively and requires multiple clock cycles.

- Area-efficient architecture
- Supports signed multiplication
- Reduced hardware resource utilization
- Suitable for resource-constrained applications

### Vedic Multiplier

The Vedic multiplier is based on the Urdhva Tiryagbhyam sutra, which performs multiplication using vertical and crosswise computation.

- Parallel combinational architecture
- High-speed multiplication
- Single-cycle combinational latency
- Suitable for performance-oriented applications

### Hybrid Multiplier Selection

The `mul_mode` signal selects the multiplier architecture:

| mul_mode | Selected Multiplier |
|---|---|
| 0 | Booth Multiplier |
| 1 | Vedic Multiplier |

## Polynomial Evaluator Application

The integrated ALU is demonstrated using a second-order polynomial:

P(x) = Ax² + Bx + C

Horner's Rule is used to simplify the computation:

P(x) = (Ax + B)x + C

The polynomial evaluator sequences multiplication and addition operations using an FSM.

## Tools and Technologies

- Verilog HDL
- Xilinx Vivado
- FPGA Synthesis
- RTL Simulation
- Digital Design
- Booth Multiplication
- Vedic Mathematics

## Performance Results

The following results are reported in the mini-project report:

| Architecture | Delay (ns) | Power (W) | Area (LUTs) |
|---|---:|---:|---:|
| Conventional ALU | 13.330 | 44.0923 | 1226 |
| ALU with Booth Multiplier | 10.280 | 38.105 | 429 |
| ALU with Vedic Multiplier | 16.578 | 50.839 | 1967 |
| ALU with Hybrid Multipliers | 9.286 | 57.417 | 1967 |

*Note: These are the reported synthesis results. Actual performance depends on the FPGA target, constraints, and implementation settings.*

## Repository Structure

```text
32-bit-Hybrid-ALU-Booth-Vedic/
│
├── README.md
├── rtl/
├── testbench/
├── simulation/
├── results/
├── docs/
└── .gitignore
```

## Verification

The design is verified using Verilog testbenches and Vivado simulation.

Verification includes:
- Arithmetic and logical operations
- Signed multiplication
- Booth and Vedic multiplier modes
- Zero and corner-case inputs
- Polynomial evaluator functionality
- Simulation waveform analysis

## Applications

- RISC processor datapaths
- Digital Signal Processing (DSP)
- Embedded systems
- FPGA-based arithmetic processing
- High-performance digital systems

## Future Scope

- Further optimization of power, performance, and area (PPA)
- FPGA hardware implementation
- Pipelined multiplier architecture
- Improved control and scheduling mechanisms
- Integration into a processor datapath

## Authors

- Nishanth B
- Nithish C
- Pavan Rao C P
- Poojitha M R

Department of Electronics and Communication Engineering

JSS Academy of Technical Education, Bengaluru

Academic Year: 2025–2026

## Acknowledgement

We express our sincere gratitude to our project guide, Mrs. Anu H, and the Department of Electronics and Communication Engineering, JSSATEB, for their valuable guidance and support throughout this mini project.

---

If you find this project useful, feel free to explore the repository and learn more about hybrid multiplier architectures and Verilog-based digital design.
