# DDCA five-stage MIPS processor

32-bit, in-order SystemVerilog implementation of Harris & Harris Figure 7.58 on slide 87 of *DDCA Lecture 12, Pipelined Processor Design II*. F fetches the sequential instruction. D compares the operands of `beq` and computes its target. A taken branch discards one fetched instruction.

![Five pipeline stages, four rising-edge register banks, the branch return path and the M/W bypasses.](docs/figures/datapath.svg)

**Follow a load through the RTL.** F reads the instruction at `PCF`. D reads its base register and sign-extends the offset. E adds base and offset. M reads the addressed word. W selects that word as `ResultW` and writes the destination register. The M bypass in the diagram carries `ALUOutM`, which is the **address** for a load. [Datapath wiring](rtl/datapath.sv) · [Execute-stage muxes](rtl/execute.sv)

## Run

From the repository root on Linux, macOS or WSL, run

```sh
sh run.sh
```

Use Icarus Verilog (`iverilog` and `vvp`) or Verilator 5 with Make and a C++ compiler. The script runs four self-checking benches, stops on failure, and writes executables to `build/` and pipeline waveforms to `sim/`. The three `tb/*.hex` programs include byte-PC labels and assembly.

For a short program to trace by hand, start at byte PC 72 in the [annotated branch program](tb/branch.hex). It initializes `$10` to 2, counts down to zero and stores the result at byte address 20.

## Instruction set

| Instructions | Hex encoding | Operation |
|---|---|---|
| `add`, `sub`, `and`, `or`, `slt` | `Op=00`, `Funct=20/22/24/25/2A` | Two register operands, result in `rd`. Signed comparison for `slt`. |
| `addi` | `Op=08` | `rt = rs + sign_ext(imm16)`. |
| `lw`, `sw` | `Op=23/2B` | Load or store `rt` at byte address `rs + sign_ext(imm16)`. |
| `beq` | `Op=04` | On equality select `PCPlus4D + (SignImmD << 2)`. |

The instruction examples on slides 6, 54, 65, 72 and 80–82 supply this subset. Figure 7.58 has two next-PC inputs, `PCPlus4F` and `PCBranchD`. The jump mentioned on slides 97–99 belongs to the separate CPI exercise.

## Module hierarchy

Each module has its own file in `rtl/`. Start at the system top, then open the core and datapath to follow the wires. [System top](rtl/top.sv) · [Core](rtl/mips.sv) · [Datapath](rtl/datapath.sv)

| Parent | Children | Hardware responsibility |
|---|---|---|
| `top` | `mips`, `imem`, `dmem` | Connect the core and separate memories. |
| `mips` | `controller`, `datapath` | Connect `Op`, `Funct` and D-stage controls. |
| `controller` | `maindec`, `aludec` | Decode the opcode and select the ALU operation. |
| `datapath` | `fetch`, `decode`, `execute`, four register banks, `hazard`, W-stage `mux2` | Connect F through W. M exposes the data-memory pins. W selects `ResultW`. |
| `fetch` | `adder`, `mux2`, `flopenrc` | PC + 4, next PC and PC enable. |
| `decode` | `regfile`, `signext`, `sl2`, `adder`, two `mux2`, `eqcmp` | Branch target and comparison. Only the comparator uses the D bypasses. |
| `execute` | two `mux3`, two `mux2`, `alu` | E bypasses, ALU inputs and destination. Store data leaves the B bypass mux before immediate selection. |
| `if_id`, `id_ex`, `ex_mem`, `mem_wb` | One `flopenrc` per field | Explicit rising-edge boundaries with a common clock and reset. |

| Boundary | Fields entering the bank | Normal edge behavior |
|---|---|---|
| IF/ID | `InstrF`, `PCPlus4F` | `StallD` holds both. Otherwise `PCSrcD` clears both, or F advances. |
| ID/EX | Raw `RD1D`, `RD2D`, `SignImmD`, `RsD`, `RtD`, `RdD`. Controls `RegWriteD`, `MemtoRegD`, `MemWriteD`, `ALUControlD`, `ALUSrcD`, `RegDstD`. | `FlushE` clears every field. |
| EX/MEM | `ALUOutE`, `WriteDataE`, `WriteRegE`, `RegWriteE`, `MemtoRegE`, `MemWriteE` | Advances every cycle. |
| MEM/WB | `ReadDataM`, `ALUOutM`, `WriteRegM`, `RegWriteM`, `MemtoRegM` | Advances every cycle. |

## Hazard unit

![Decode comparator circuit showing the two forwarding muxes and the AND gate that produces PCSrcD.](docs/figures/branch-resolution.svg)

D computes the target and tests register equality in parallel. The two D bypass muxes feed the comparator. ID/EX takes the raw register-file outputs for the separate E-stage bypass muxes. [Decode circuit](rtl/decode.sv) · [Hazard equations](rtl/hazard.sv) · [IF/ID bank](rtl/if_id.sv)

- **E forwarding, slide 71.** `ForwardAE/BE` select `00` for latched RF data, `01` for `ResultW`, and `10` for `ALUOutM`. M wins if both stages write the same nonzero source.
- **Load use, slide 86.** `lwstall` compares a load's `RtE` with both `RsD` and `RtD`. This preserves the slide's conservative stall even when the following `addi` only writes that `rt`. A dependent E consumer obtains load data via W.
- **Branch operands, slides 85–86.** `branchstall` waits for a matching E writer or M load. An immediately preceding ALU writer costs one stall, a load costs two. `ForwardAD/BD` select matching M results. W reaches D through the register file.
- **Hold and flush, slides 75 and 87.** Either stall holds PC and IF/ID and clears ID/EX. Older stages advance. The raw `PCSrcD = BranchD && EqualD` drives both next-PC selection and IF/ID clear. IF/ID checks enable before clear, so a provisional equality cannot discard a stalled branch.

### Trace one load-dependent branch

![Four-state simulation from 165 to 195 ns. The compare input changes from address 4 to load value 9, and PCSrcD goes low.](docs/figures/load-branch-trace.svg)

Run `gtkwave sim/branch.vcd` to inspect the [full waveform](sim/branch.vcd). Under `tb_branch.dut.core.dp`, select `PCF`, `InstrD`, `ForwardAD`, `StallD`, `FlushE`, `PCSrcD` and `decode_stage.EqualD`. At PC 48, `lw $8,4($0)` loads **9**. At PC 52, `beq $8,$7,2` compares it with **4**.

| Sample | Load stage | Comparator A | `StallD` | Raw `PCSrcD` | Next rising edge |
|---|---|---:|---:|---:|---|
| C16, 171 ns | E | 4, old `$8` | 1 | 1 | Hold F/D, clear E. |
| C17, 181 ns | M | 4, load address | 1 | 1 | Hold again. |
| C18, 191 ns | W | 9, RF after writeback | 0 | 0 | Accept the store at PC 56. It writes 33. |

At 175–180 ns the second compare input is temporarily unknown (`X`) while `$7` awaits its writeback edge. IF/ID is held throughout that interval. At 190 ns W writes `$8=9`. The next rising edge accepts the fall-through instruction. [Cycle checks](tb/tb_branch.sv) · [Recorded console trace](sim/results.txt)

## Test results

All four benches passed on Verilator and four-state Icarus Verilog/VVP (WebAssembly build). The included VCDs are from Icarus. `sim/results.txt` contains the measured branch trace and both simulators' results.

| Bench and purpose | Expected | Observed |
|---|---|---|
| `tb_decode` instruction scope | Check every opcode/function pair. Only supported combinations can write or branch. | 4,096 checked. 133 register-write, 64 store and 64 branch combinations. |
| `tb_data` ALU and RF | Signed min < max gives 1, reverse gives 0. D reads `$2=14` in its writeback cycle. `$0` stays zero. | All 18 registers and the same-cycle read matched. |
| `tb_data` E bypasses | M beats W on both ports, followed by mixed M/W and W/M selects. | C4–C6 gave `10/10`, `10/01`, `01/10`. C4 produced 14. |
| `tb_data` loads and stores | Three true load dependencies and one destination-field stall. Store data forwarded from M and W. | 4 stalls, 4 stores. Words 4, 5, 6, 9 held 15, 16, 16, 1. |
| `tb_branch` branch interlocks and targets | 8 held cycles, 5 taken, 4 not taken. Backward target 76. | Counts and target matched. Both D forwarding ports were exercised. |
| `tb_branch` wrong-path effects | Clear IF/ID once per redirect. Suppress wrong-path writes to `$20` and byte addresses 16 and 24. | All 5 clears checked. `$20` retained 77, both memory sentinels survived, and 2 intended stores reached M. |
| `tb_reset` cold start and warm restart | Reset overrides a D stall and cancels pending W and M writes. | `$3` retained 91 and word 1 retained `cafef00d` during reset. After restart, words 1 and 2 held 12 and 55. |

## Implementation assumptions and figure labels

- Active-high synchronous reset sets the PC and all pipeline banks to zero. It blocks RF and memory writes and preserves committed register and memory contents.
- Each memory holds 256 words indexed by `A[9:2]`. Use aligned byte addresses 0–1020. Both read combinationally. Data memory writes on the rising edge. The benches load instruction memory with `$readmemh`.
- The RF writes on the falling edge and reads combinationally, implementing the half-cycle timing on slides 46 and 68. Register zero is hardwired. Other registers acquire defined values when written.
- The table above supplies standard MIPS encodings. Add/subtract results wrap to 32 bits. Unrecognized opcodes and R functions have disabled write and branch controls. A cleared, all-zero instruction is inert.
- The figure labels the `[15:11]` wire `RdE` on both sides of ID/EX. The RTL calls them `RdD` and `RdE`. The figure's `PC'` is `PCNextF`, and its IF/ID clear pin is `FlushD`.
