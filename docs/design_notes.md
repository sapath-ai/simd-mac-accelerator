# Design Notes — SIMD MAC Accelerator

*These notes document the design decisions, trade-offs, and observations from this project. They are intended as a reference when writing up a formal research paper.*

---

## 1. Motivation

Multiply-Accumulate (MAC) operations are the computational bottleneck in:
- Convolutional Neural Networks (CNNs)
- Transformer attention mechanisms
- Digital Signal Processing (FIR/IIR filters)
- BLAS Level-1/2 operations (dot products)

A scalar pipelined MAC achieves 1 operation per cycle. Modern neural network inference engines use SIMD (Single Instruction, Multiple Data) datapaths to compute multiple MACs per cycle, amortizing the control overhead across parallel lanes.

This project implements and compares a **scalar pipelined baseline** (v1) with a **4-wide SIMD variant** (v2), targeting the SkyWater Sky130 130nm open-source PDK.

---

## 2. Design Decision: Why 4-wide?

The width of 4 was chosen to:
1. Demonstrate the SIMD principle clearly with minimal control complexity
2. Match common neural network weight shapes (4-element dot products appear in 4×1 filter kernels)
3. Remain synthesizable and verifiable on a simple open-source toolchain
4. Allow exact comparison: 4 lanes × 2,117 cells = 8,468 (expected) vs 8,484 (measured) — the tiny delta comes from shared control logic

Wider variants (8-wide, 16-wide) are straightforward extensions and listed in the roadmap.

---

## 3. Pipeline Structure

### v1 — Scalar MAC Pipeline

```
Cycle 0: a, b → a_reg, b_reg          (Stage 1: latch inputs)
Cycle 1: a_reg * b_reg → product_reg  (Stage 2: multiply)
Cycle 2: accum_reg += product_reg      (Stage 3: accumulate)
         result = accum_reg
         valid = 1
```

**Pipeline fill latency:** 2 cycles  
**Steady-state throughput:** 1 MAC/cycle

### v2 — SIMD MAC Pipeline

The v2 design uses a micro-FSM (4-state, encoded in `cycle_count`) rather than a free-running pipeline. This was chosen because:
- The `computing` flag prevents spurious re-entry during multi-cycle computation
- Output is stable for a full cycle before `done` is deasserted (clean handshake)
- The FSM adds only 1 flip-flop overhead (3-bit `cycle_count` + 1-bit `computing`)

```
Cycle 0: en asserted → latch A[0..3], B[0..3]
Cycle 1: p[0..3] = A_reg[i] * B_reg[i]  (4 parallel multipliers)
Cycle 2: acc[0..3] += p[i]               (4 parallel adders)
Cycle 3: C[0..3] = acc[0..3]; valid=done=1
```

**Throughput:** 4 MACs every 4 cycles = **1 MAC/cycle per lane** = **4 MACs/cycle aggregate**

> Note: compared to the scalar pipeline (which achieves 1 MAC/cycle in steady state), the SIMD unit achieves the same per-lane efficiency but delivers 4× aggregate throughput. For workloads requiring sustained vector operations, the SIMD unit is strictly better.

---

## 4. Synthesis Observations

### Cell Type Breakdown Analysis

| Cell Type | v1 Count | v2 Count | Ratio | Notes |
|-----------|----------|----------|-------|-------|
| `$_XOR_` | 488 | 1,955 | 4.00× | Adder sum bits |
| `$_ANDNOT_` | 594 | 2,383 | 4.01× | Adder carry chain |
| `$_DFFE_PP0P_` | 128 | 512 | 4.00× | D flip-flops (pipeline regs) |
| `$_AND_` | 195 | 779 | 3.99× | General logic |
| `$_OR_` | 257 | 1,037 | 4.04× | General logic |

Every cell type scales at almost exactly 4×. This confirms:
- The 4 MAC lanes are structurally independent (no resource sharing)
- Control overhead is negligible
- Yosys correctly inferred 4 independent multiplier trees

### Flip-Flop Count

- v1: 128 DFFs + 1 DFF = 129 total flip-flops
  - Breakdown: 16 (a_reg) + 16 (b_reg) + 32 (product_reg) + 32 (accum_reg) + 32 (result) + 1 (valid) = 129 ✓
- v2: 512 DFFs + 4 DFFs + 1 DFF = 517 total flip-flops
  - 4 × (16+16+32+32+32) = 4 × 128 = 512 data FFs
  - Plus: 4 (valid/done/computing/cycle_count) = 517 ✓

### ABC Retiming

Yosys uses ABC (A System for Sequential Synthesis and Verification) as its optimization backend. The `abc -dff` flag enables **retiming**, which redistributes flip-flops across combinational logic to balance stage delays. The professor's observation of ~20% timing improvement is consistent with ABC's documented retiming gains on multiplier-heavy datapaths.

---

## 5. Area Efficiency

**Area efficiency** = (Theoretical area for N lanes) / (Actual area for N lanes)

For v2 vs v1:
- Theoretical: 4 × 2,117 = 8,468 cells
- Actual: 8,484 cells
- Efficiency: 8,468 / 8,484 = **99.81%**

This is near-ideal. The ~16-cell overhead comes from the FSM control logic (`computing`, `cycle_count`, `done`) that is shared across all 4 lanes.

---

## 6. Verification Strategy

Both designs were verified using directed test vectors. A proper verification plan for a production design would include:
- **Directed tests** (done ✓) — corner cases: zero operands, max positive/negative values
- **Randomized simulation** — constrained-random stimulus with functional coverage
- **Formal verification** — property checking (e.g., `accum[n] = Σ a[i]*b[i]` for all i ≤ n)
- **Gate-level simulation** — simulate the post-synthesis netlist to catch X-propagation

Items 2–4 are future work.

---

## 7. Potential Research Extensions

These are framed as research questions for paper writing:

1. **Scalability study**: How does area and timing scale for 8-wide and 16-wide SIMD variants? Is the scaling still linear?

2. **Data format sensitivity**: Replace 16-bit INT with INT8 and BF16. What is the area reduction? Does synthesis quality change?

3. **Timing closure**: Run OpenSTA after place-and-route. What is the maximum achievable clock frequency on Sky130?

4. **Power analysis**: Use OpenLane's power reports to estimate dynamic and leakage power. What is the energy-per-MAC metric?

5. **Comparison with industry**: Compare cell count and estimated area against published NVDLA MAC array reports.

---

## 8. Tool Versions Used

| Tool | Version | Purpose |
|------|---------|---------|
| Icarus Verilog | 12.0 | RTL Simulation |
| Yosys | 0.33 | Logic Synthesis |
| GTKWave | — | Waveform Viewer |
| OpenLane | 1.1.1 | Physical Design (planned) |
| Magic | 8.3 | DRC (planned) |
| Netgen | 6.2 | LVS (planned) |
| Sky130 PDK | 1.0 | Target Technology |
