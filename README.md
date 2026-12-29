# Superscalar Processor in Verilog

A 32-bit processor that can launch up to two instructions per cycle, built with three
scheduling policies and compared with a five-stage scalar baseline.

Nile University, ECE447 Advanced Computer Architecture, Fall 2026.
Instructor: Dr. Ibrahim Qamar.

## Cores

`top_cpu` selects the core with its `POLICY` parameter.

| `POLICY` | Core | Issue | Completion |
|---|---|---|---|
| 3 | Scalar | One, in order | In order |
| 0 | Policy A | Up to two, in order | In order |
| 1 | Policy B | Up to two, in order | Out of order |
| 2 | Policy C | Up to two, out of order | Out of order, retires in order |

Policy C uses register renaming and an eight-entry reorder buffer. C4 is Policy C with
`WINDOW=4`. A, B and C all have two integer ALUs, one two-stage Q16.16 fixed-point unit
and one load/store unit.

## Results

Total cycles on the six main workloads (904 instructions each):

| Core | Cycles | IPC | Speedup |
|---|---|---|---|
| Scalar | 1299 | 0.696 | 1.000 |
| A | 1126 | 0.803 | 1.154 |
| **B** | **1121** | **0.806** | **1.159** |
| C | 1332 | 0.679 | 0.975 |
| C4 | 1357 | 0.666 | 0.957 |

These are simulated cycle counts and assume equal clock periods. Timing, area and power
were not measured.

## Layout

```
rtl/
  isa.vh          opcode map
  top_cpu.v       selects a core
  common/         ALU, fixed-point unit, decoder, dual fetch, data memory
  scalar/         five-stage baseline (Milestone 1)
  in_order/       Policies A and B (Milestone 2)
  out_of_order/   Policy C (Milestone 3)
tb/               one self-checking testbench per milestone
rtl.f             list of design files for the simulator
```

## Running the tests

Install [Icarus Verilog](https://steveicarus.github.io/iverilog/), then run from this folder:

```
make        # every testbench
make m4     # one of m1, m2a, m2b, m3, m4
```

Without `make` (for example on Windows):

```
iverilog -g2012 -I rtl -s tb -o m4.out -c rtl.f tb/tb_m4_benchmark.v
vvp m4.out
```

| Target | Testbench | Expected last line |
|---|---|---|
| `m1` | `tb_m1_scalar.v` | `PASS t01_raw  POLICY=3  cycles=9  commits=5` |
| `m2a` | `tb_m2_in_order.v` | `PASS interlocks  POLICY=0  cycles=30  commits=24` |
| `m2b` | `tb_m2_in_order.v` with `-P tb.POLICY=1` | `PASS interlocks  POLICY=1  cycles=29  commits=24` |
| `m3` | `tb_m3_out_of_order.v` | `PASS false_deps  POLICY=2  cycles=16  commits=9` |
| `m4` | `tb_m4_benchmark.v` | `PASS M4 programs=22 runs=110` |

Each run writes `dump.vcd`, which opens in GTKWave.

## Team

- Abdelrahman Hisham: Milestone 1 verification
- Ahmad Nasr: Milestone 2 verification
- Farah Ashraf: Milestone 3 verification
- Mohamed Ashraf: Milestone 4 verification

OpenAI ChatGPT/Codex assisted with RTL and testbench generation, scripts, simulation and
analysis.
