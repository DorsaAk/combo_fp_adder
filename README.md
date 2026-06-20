# IEEE-754 Single-Precision Floating-Point Adder

![Verilog](https://img.shields.io/badge/Verilog-FFFFFF?style=for-the-badge&color=FFBF00)
![SystemVerilog](https://img.shields.io/badge/System%20Verilog-FFFFFF?style=for-the-badge&color=FFBF00)
![ModelSim](https://img.shields.io/badge/ModelSim-white?style=for-the-badge&color=428475)
![CA](https://img.shields.io/badge/Computer%20Architecture-white?style=for-the-badge&color=FF6A1C)
![FPGA](https://img.shields.io/badge/FPGA-39B1D1?style=for-the-badge)
![Zynq SoC](https://img.shields.io/badge/Zynq%20SoC-EF476F?style=for-the-badge&logo=xilinx&logoColor=white)
![Digital Design](https://img.shields.io/badge/Digital%20Design-white?style=for-the-badge&color=4647AE)

A fully combinational floating-point adder written from scratch in Verilog. The design follows the IEEE-754 single-precision standard and in order to challenge my Verilog skills, it is built entirely using combinational statements; no sequential logic, no clocks. It handles all input cases except ±∞ and NaN.
<p align="center">
  <img src="https://github.com/user-attachments/assets/61b49ac1-56ff-450e-a19b-cee55ac79c0b"
       alt="IEEE754"
       width="520" />
   <br>
   <sub>Figure 1 — The IEEE-754 Single-Precision Standard (<a href="https://biomisa.org/uploads/2015/09/Computer%20Organisation%20and%20Design%20(2014).pdf">source</a>)</sub>
</p>


Inline comments in the source provide full documentation. Simulations were run in **ModelSim** to check functionality and the design was later implemented on a **Zynq-7010 SoC board**.

The below figure from *Computer Organization and Design by D. A. Patterson and J. L. Hennessy, 5th edition*, best show the workflow and the background idea behind the datapath coded.

<p align="center">
  <img src="https://github.com/user-attachments/assets/0285e184-f360-491a-a879-ea2466813420"
       alt="IEEE754"
       width="580" />
   <br>
   <sub>Figure 2 — Workflow for Floating Point Addition</sub>
</p>

## Tech Stack

| Layer          | Tool / Device       |
|----------------|---------------------|
| Main Code      | Verilog             |
| Testbench      | SystemVerilog       |
| Verification   | ModelSim            |
| Implementation | Zynq-7010 SoC       |
