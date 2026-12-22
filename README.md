Asynchronous FIFO Design (Verilog)
An 8-bit wide, 16-location asynchronous FIFO designed in Verilog and
simulated using EDA Playground, Icarus Verilog, and EPWave.

Project Overview

A FIFO (First-In, First-Out) returns data in the same order in which it
was written. An asynchronous FIFO uses separate read and write clocks,
allowing data transfer between independent clock domains.

Design Specifications

- Data width: 8 bits
- FIFO depth: 16 locations
- Address width: 4 bits
- Pointer width: 5 bits (address bits plus wrap bit)
- Independent write and read clocks
- Gray-coded pointer synchronization
- Full and Empty status flags

Main Design Blocks

- fifo_memory: Stores data.
- write_pointer: Tracks write position.
- read_pointer: Tracks read position.
- bin_to_gray: Converts binary pointers to Gray code.
- synchronizer: Uses two clocked stages to synchronize Gray-coded
  pointers.
- fifo_status: Contains Full and Empty comparison logic.
- async_fifo: Connects the main FIFO blocks.

Tools Used

- Verilog HDL
- EDA Playground: https://www.edaplayground.com/
- Icarus Verilog
- EPWave
No physical FPGA hardware was used. This is an RTL simulation project.
Simulation Tests and Observed Results
  Test                                Observed result
  Basic data transfer                 AA, BB, and CC read in order

  Full condition                      Sixteen values 40 through 4F
read back in order; Full asserted

  Empty-read protection               Read pointer stayed at zero while
Empty was asserted

  Simultaneous read/write             Earlier values 10 through 13
read in order while new values were
written
Remaining data                      New values 14 through 17 read
in order; final Empty asserted
These are observed simulation results, not a formal proof of correctness
or hardware validation.

How to Run

1. Open EDA Playground.
2. Select Verilog/SystemVerilog for the design and testbench.
3. Select Icarus Verilog as the simulator.
4. Paste the design modules into design.sv.
5. Paste the selected testbench into testbench.sv.
6. Enable EPWave if waveform inspection is required.
7. Save and run the simulation.
The repository should contain the actual final design.sv,
testbench.sv, the waveform screenshot, and the project report.
Waveform
Add the saved EPWave screenshot to this repository

Limitations and Future Work

This is a learning-level RTL simulation. Before physical FPGA or ASIC
use, perform broader verification, review reset and clock-domain
crossing behavior, apply appropriate timing and Gray-bus skew
constraints, and validate synthesis and target-memory behavior.

Project Report
See
[Asynchronous_FIFO_Project_Report.docx](Asynchronous_FIFO_Project_Report.docx)
for the detailed report.
