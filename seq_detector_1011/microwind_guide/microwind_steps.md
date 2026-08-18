# Microwind Manual Build Guide — 1011 FSM Core Building Blocks

> **⚠️ MANUAL EXECUTION REQUIRED**
> Microwind is a GUI-only Windows application and cannot be scripted or
> automated. This document provides step-by-step instructions that you must
> execute manually in the Microwind application.

---

## Table of Contents

1. [Scope](#1-scope)
2. [D Flip-Flop (State Register)](#2-d-flip-flop-state-register)
3. [2-Input AND Gate (Combinational Logic Example)](#3-2-input-and-gate)
4. [How This Maps Back to the Verilog FSM](#4-mapping-to-verilog-fsm)
5. [Results Table Template](#5-results-table-template)

---

## 1. Scope

The full 1011 FSM requires a **state register** (D flip-flops to hold the
current state bits) and **combinational next-state/output logic** (AND, OR,
NOT gates derived from the Karnaugh-map minimisation of the FSM transitions).

This guide implements the **two fundamental building blocks** at transistor level:

| Block | Role in FSM |
|---|---|
| CMOS Transmission-Gate D Flip-Flop | State register (holds current state) |
| CMOS NAND2 + Inverter (= AND2) | Next-state logic gates |

Microwind is used here to **validate transistor-level implementation** of these
primitives. Building the full FSM (5 states → 3-bit register = 3 DFFs +
combinational logic) at transistor level by hand is impractical at this stage;
the primitives give us confidence that the technology library cells are correct.

---

## 2. D Flip-Flop (State Register)

### 2.1 Architecture: Transmission-Gate Master-Slave D-FF

A **CMOS transmission-gate D flip-flop** consists of:
- **Master latch** (enabled when CLK=0): samples D → internal node M
- **Slave latch** (enabled when CLK=1): captures M → output Q

It uses **transmission gates** (TG) instead of pass transistors to avoid
threshold-voltage loss on both logic levels.

---

### 2.2 Transistor-Level Schematic

**Component list (per single-bit DFF, ~24 transistors total with reset):**

```
MASTER LATCH (CLK=0 transparent):
┌─────────────────────────────────────────────────────────────────┐
│ TG1   — NMOS: gate=CLK,  source=D,   drain=M_in               │
│         PMOS: gate=CLK_B, source=D,   drain=M_in               │
│                                                                  │
│ INV1  — PMOS: gate=M_in,  source=VDD, drain=M                  │
│         NMOS: gate=M_in,  source=GND, drain=M                  │
│                                                                  │
│ TG2   — NMOS: gate=CLK_B, source=M,   drain=M_in  [feedback]  │
│         PMOS: gate=CLK,   source=M,   drain=M_in  [feedback]  │
└─────────────────────────────────────────────────────────────────┘

SLAVE LATCH (CLK=1 transparent):
┌─────────────────────────────────────────────────────────────────┐
│ TG3   — NMOS: gate=CLK_B, source=M,   drain=S_in              │
│         PMOS: gate=CLK,   source=M,   drain=S_in               │
│                                                                  │
│ INV2  — PMOS: gate=S_in,  source=VDD, drain=Q_B               │
│         NMOS: gate=S_in,  source=GND, drain=Q_B               │
│                                                                  │
│ INV3  — PMOS: gate=Q_B,   source=VDD, drain=Q  [output]       │
│         NMOS: gate=Q_B,   source=GND, drain=Q  [output]       │
│                                                                  │
│ TG4   — NMOS: gate=CLK,   source=Q_B, drain=S_in  [feedback]  │
│         PMOS: gate=CLK_B, source=Q_B, drain=S_in  [feedback]  │
└─────────────────────────────────────────────────────────────────┘

CLOCK BUFFER (generate CLK_B = NOT CLK):
│ INV0  — PMOS: gate=CLK,   source=VDD, drain=CLK_B             │
│         NMOS: gate=CLK,   source=GND, drain=CLK_B             │
```

**Reset (active-low, synchronous):**
- Add an additional NAND gate at the D input:
  `D_effective = D NAND (NOT RST_N)`
  When RST_N=0: D_effective=1 → after next clock, Q=1 … actually for
  synchronous reset forcing Q=0, add a 2-input AND: `D_effective = D AND RST_N`.

---

### 2.3 Step-by-Step Microwind Layout Instructions

#### Prerequisites
- Open Microwind 3.x (DSCH2 for schematic entry, Microwind for layout)
- Select technology: **CMOS 0.12 µm** (or closest available: 180 nm)
- Grid: set to **λ = 0.1 µm**

#### Step 1 — Create New Cell
1. File → New → type cell name `dff_tg`
2. Set die area: **60λ × 40λ** (width × height)

#### Step 2 — Place N-Well
1. In the **Layer palette** (left panel), click **N-Well** (pink layer)
2. Draw an N-Well rectangle covering the upper half of the cell
   (rows 20λ to 40λ), full width
3. This will house all PMOS transistors

#### Step 3 — Place PMOS Transistors (inside N-Well)
For each PMOS listed in the schematic:
1. Click **PMOS** icon in the component palette (or press `P`)
2. Click to place; default W/L = 2λ/2λ (W=0.4µm, L=0.2µm for 180nm)
3. Rotate if needed (Edit → Rotate)

**INV0 (Clock buffer PMOS):**  Place at position (4λ, 30λ)

**TG1 PMOS (master input TG):**  Place at (12λ, 30λ)

**INV1 PMOS (master inverter):**  Place at (20λ, 30λ)

**TG2 PMOS (master feedback TG):**  Place at (28λ, 30λ)

**TG3 PMOS (slave input TG):**  Place at (36λ, 30λ)

**INV2 PMOS (slave first inverter):**  Place at (44λ, 30λ)

**INV3 PMOS (slave output inverter):**  Place at (52λ, 30λ)

**TG4 PMOS (slave feedback TG):**  Place at (58λ, 30λ)

#### Step 4 — Place NMOS Transistors (below N-Well, in P-substrate)
Mirror placement of NMOS directly below each PMOS (same x, lower y ~10λ):

**INV0 NMOS:**  (4λ, 10λ)
**TG1 NMOS:**   (12λ, 10λ)
... (continue for all 8 NMOS pairs)

#### Step 5 — Place P-Well Contact (substrate tie)
1. Layer → **P-Well** contact
2. Place in the P-substrate region (bottom), connect to GND rail

#### Step 6 — Place N-Well Contact (well tie)
1. Layer → **N-Well** contact
2. Place inside N-Well, connect to VDD rail

#### Step 7 — Route Metal1 (horizontal power rails)
1. Click **Metal1** in layer palette
2. Draw **VDD rail**: horizontal Metal1 at y = 38λ, full width of cell
3. Draw **GND rail**: horizontal Metal1 at y = 2λ, full width of cell
4. Connect all PMOS sources to VDD rail using vertical Metal1 stubs
5. Connect all NMOS sources to GND rail

#### Step 8 — Route Internal Connections (Metal1)
Connect drain-to-drain pairs to form the inverter outputs:
- INV1: PMOS drain & NMOS drain → Metal1 node `M` at (20λ, 20λ)
- INV2: PMOS drain & NMOS drain → Metal1 node `Q_B`
- INV3: PMOS drain & NMOS drain → Metal1 node `Q`

Route TG source/drain connections using Metal1 short segments.

#### Step 9 — Route Gate Connections (Poly)
1. Click **Poly** (polysilicon) layer
2. Connect CLK gate to all TG1_NMOS, TG3_PMOS, TG4_NMOS gates
3. Connect CLK_B to INV0 output and to TG1_PMOS, TG2_NMOS, TG3_NMOS, TG4_PMOS gates
4. Add **Metal2** (vertical) for CLK signal crossing Metal1 — use via1 to
   connect Metal1 to Metal2 where needed

#### Step 10 — Add I/O Pins
1. Edit → Pins → Add Pin
2. Add pins: `D` (left edge), `CLK` (bottom), `Q` (right edge),
   `VDD` (top), `GND` (bottom)

#### Step 11 — DRC Check
1. Simulation → DRC
2. Fix any flagged violations (see checklist below)

---

### 2.4 DRC Checklist

| Rule | Requirement | Check |
|---|---|---|
| Poly to Poly spacing | ≥ 2λ (0.4 µm) | ☐ |
| NMOS W (min) | ≥ 2λ | ☐ |
| PMOS W (min) | ≥ 2λ (use 3λ for drive strength) | ☐ |
| Poly overlap of active | ≥ 2λ on each side | ☐ |
| N-Well to N-Well spacing | ≥ 6λ | ☐ |
| N-Well contact inside N-Well | Contact within N-Well boundary | ☐ |
| P-Well contact in P-sub | Contact outside N-Well | ☐ |
| Metal1 width | ≥ 2λ | ☐ |
| Metal1 to Metal1 spacing | ≥ 2λ | ☐ |
| Via1 size | 2λ × 2λ | ☐ |
| Via1 Metal1 enclosure | ≥ 1λ on each side | ☐ |
| Metal2 width | ≥ 2λ | ☐ |
| Active to N-Well edge | ≥ 3λ (for PMOS) | ☐ |

---

### 2.5 Microwind Simulation — Transient Analysis

1. **Simulation → Simulate (transient)**
2. Set **simulation time**: 100 ns
3. Set **VDD** = 1.2 V (for 0.12 µm) or 1.8 V (for 180 nm)

**Input waveforms to configure:**
- CLK: square wave, period = 20 ns, duty cycle 50%
- D: apply pattern `0 → 1` transitions at t = 5 ns, 35 ns, 65 ns
- RST_N: HIGH for entire simulation (no reset)

**Expected output waveform:**
```
CLK  :  __|‾|__|‾|__|‾|__|‾|__
D    :  _____|‾‾‾‾‾‾‾‾|___|‾‾‾
Q    :  __________|‾‾‾‾‾‾|____
        (Q follows D one full clock cycle after posedge CLK)
```

Key timing to verify:
- **Setup time (t_su)**: D must be stable ≥ t_su before CLK posedge
- **Hold time (t_h)**: D must stay stable ≥ t_h after CLK posedge
- **Clock-to-Q delay (t_cq)**: time from CLK posedge to Q valid

---

## 3. 2-Input AND Gate (Combinational Logic Example)

### 3.1 Architecture: CMOS NAND2 + Inverter = AND2

A CMOS AND2 is implemented as **NAND2 followed by an INV**:

```
    A ──┬──[PMOS1]─┬── NAND_out ──[INV]──► Y (= A AND B)
    B ──┼──[PMOS2]─┘                    
    A ──┼──[NMOS1]─┐
    B ──┴──[NMOS2]─┴── GND
                  └── NAND_out
```

**Transistor list:**

| Ref | Type | Gate | Source | Drain | Notes |
|---|---|---|---|---|---|
| MP1 | PMOS | A | VDD | NAND_out | Pull-up, A=0 pulls out HIGH |
| MP2 | PMOS | B | VDD | NAND_out | Pull-up, B=0 pulls out HIGH |
| MN1 | NMOS | A | NAND_out | mid_node | Pull-down series stack |
| MN2 | NMOS | B | mid_node | GND | Pull-down series stack |
| MP3 | PMOS | NAND_out | VDD | Y | INV pull-up |
| MN3 | NMOS | NAND_out | GND | Y | INV pull-down |

**Truth table:**

| A | B | NAND_out | Y = AND |
|---|---|---|---|
| 0 | 0 | 1 | 0 |
| 0 | 1 | 1 | 0 |
| 1 | 0 | 1 | 0 |
| 1 | 1 | 0 | 1 |

---

### 3.2 Step-by-Step AND Gate Layout in Microwind

#### Step 1 — New Cell
File → New → name: `and2_gate`
Die area: **25λ × 20λ**

#### Step 2 — N-Well
Draw N-Well from y = 10λ to 20λ, x = 0 to 25λ.

#### Step 3 — Place PMOS Transistors
**MP1 (NAND PMOS, input A):**
- W = 2λ, L = 2λ
- Position: (4λ, 14λ)
- Gate (poly) connects to input A

**MP2 (NAND PMOS, input B):**
- Position: (10λ, 14λ)
- Gate (poly) connects to input B
- Source of MP1 and MP2 both connect to VDD (parallel pull-up)
- Drain of MP1 = Drain of MP2 = NAND_out node

**MP3 (INV PMOS):**
- Position: (18λ, 14λ)
- Gate = NAND_out node
- Source = VDD, Drain = Y

#### Step 4 — Place NMOS Transistors
**MN1 (NAND NMOS, input A, top of series stack):**
- W = 4λ (wider to match PMOS drive strength through series stack), L = 2λ
- Position: (4λ, 6λ)
- Gate connects to A, Drain = NAND_out, Source = mid_node

**MN2 (NAND NMOS, input B, bottom):**
- Position: (10λ, 6λ)
- Gate connects to B, Drain = mid_node, Source = GND

**MN3 (INV NMOS):**
- Position: (18λ, 6λ)
- Gate = NAND_out, Drain = Y, Source = GND

#### Step 5 — Route Metal1
- VDD rail at y = 19λ (connect MP1, MP2, MP3 sources)
- GND rail at y = 1λ (connect MN2, MN3 sources)
- NAND_out: Metal1 horizontal segment connecting MP1/MP2 drains to MP3/MN3 gates
- Y: Metal1 from MP3/MN3 drain → right-edge pin

#### Step 6 — Add I/O Pins
Pins: `A` (left), `B` (left, offset down), `Y` (right), `VDD` (top), `GND` (bottom)

#### Step 7 — DRC + Extract
1. Simulation → DRC → fix violations
2. Simulation → Extract → generates SPICE netlist

---

### 3.3 Voltage Transfer Characteristic (VTC) Analysis

1. **Simulation → DC Simulation**
2. Sweep input A from 0 V to VDD (set B = VDD = constant)
3. **Expected VTC curve:**

```
     Y
  VDD ─────┐
           │
           │  switching region
           │       ╲
           │        ╲
    0 ─────┴─────────╲────────── A
          0     VM     VDD

VM (switching threshold) ≈ VDD/2 for symmetric sizing
```

**Metrics to extract from VTC:**
- **NML** (Noise Margin Low) = VM − VOL_max
- **NMH** (Noise Margin High) = VOH_min − VM
- **Gain at VM** (slope of transition region, should be >> 1 for good logic)

---

## 4. How This Maps Back to the Verilog FSM

### 4.1 Full FSM Hardware Decomposition

The Mealy 1011 detector has:
- **State register**: 2-bit register (S[1:0]) → **2 D flip-flops**
- **Next-state logic**: combinational function of S[1:0] and data_in
- **Output logic**: `detected = (S == S3) AND data_in`

### 4.2 Next-State Equations (Mealy, from truth table)

| S[1] | S[0] | in | NS[1] | NS[0] |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 0 | 1 |
| 0 | 1 | 0 | 1 | 0 |
| 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 0 | 0 |
| 1 | 0 | 1 | 1 | 1 |
| 1 | 1 | 0 | 0 | 0 |
| 1 | 1 | 1 | 0 | 1 |

**Minimised (by K-map):**
```
NS[0] = in
NS[1] = (S[0] AND NOT S[1] AND NOT in) OR (NOT S[0] AND S[1] AND in)
      = S[0] XOR (S[1] AND in)   [simplified]
detected = S[1] AND S[0] AND in  [S3 = 2'b11]
```

### 4.3 Gate-Level Composition

```
data_in ─────────────────────────────────────────────────────► NS[0]
                                                               (direct wire)

S[0] ──┬─── AND2(S[0], NOT S[1], NOT in) ──┐
       │                                    ├─ OR2 ──► NS[1]
S[1] ──┴─── AND2(NOT S[0], S[1], in)   ──┘

S[1] ──┬─── AND3(S[1], S[0], in) ──────────────────────────► detected
S[0] ──┤
in   ──┘
```

**Each of these AND/OR/NOT gates** is exactly what you built in Section 3.
The D flip-flops from Section 2 hold S[1] and S[0] and are clocked by CLK.

### 4.4 Why We Validate Primitives, Not the Full FSM

| Approach | Transistor count | Layout complexity | Practical? |
|---|---|---|---|
| Full Mealy FSM by hand in Microwind | ~100–150 transistors | Weeks of routing | No |
| Validate DFF + AND2 primitives | ~30 transistors | A few hours | Yes ✓ |
| Use Microwind's built-in cell library | — | Auto-placed | Yes (shortcut) |

The primitive validation confirms that:
1. The DFF meets setup/hold timing and has acceptable t_cq
2. The AND2 has correct VTC and acceptable propagation delay
3. These measurements feed into a **timing budget** for the full FSM

---

## 5. Results Table Template

Fill in the following table after running simulations in Microwind.

### 5.1 D Flip-Flop Transient Results

| Parameter | Symbol | Measured | Unit | Notes |
|---|---|---|---|---|
| Clock-to-Q propagation delay | t_cq | ___ | ps | CLK posedge → Q 50% |
| Setup time | t_su | ___ | ps | min D stable time before CLK |
| Hold time | t_h | ___ | ps | min D stable time after CLK |
| Output rise time (10%–90%) | t_r | ___ | ps | Q low→high |
| Output fall time (90%–10%) | t_f | ___ | ps | Q high→low |
| Static power (IDLE) | P_static | ___ | µW | VDD × I_leakage |
| Dynamic power (at 500 MHz) | P_dynamic | ___ | µW | C_load × VDD² × f |
| VDD used | VDD | ___ | V | Technology nominal |
| Technology node | — | ___ | nm | e.g. 120 nm |

### 5.2 2-Input AND Gate Results

| Parameter | Symbol | Measured | Unit | Notes |
|---|---|---|---|---|
| Propagation delay (low→high) | t_pLH | ___ | ps | Y 50% rise |
| Propagation delay (high→low) | t_pHL | ___ | ps | Y 50% fall |
| Average propagation delay | t_p | ___ | ps | (t_pLH + t_pHL)/2 |
| Output rise time | t_r | ___ | ps | 10%–90% |
| Output fall time | t_f | ___ | ps | 90%–10% |
| Switching threshold (VTC) | VM | ___ | V | from DC simulation |
| Noise Margin Low | NML | ___ | mV | |
| Noise Margin High | NMH | ___ | mV | |
| Static power | P_static | ___ | µW | |
| Dynamic power | P_dynamic | ___ | µW | at 500 MHz |

### 5.3 Observations & Conclusions (fill after simulation)

```
D Flip-Flop:
  - t_cq measured: _____ ps (typical target for 120nm: < 200 ps)
  - Setup time met? ☐ Yes ☐ No
  - Waveform screenshot attached: ☐ Yes ☐ No

AND Gate:
  - VTC shape matches expected? ☐ Yes ☐ No
  - VM ≈ VDD/2? ☐ Yes (deviation: ___ mV) ☐ No
  - t_p acceptable for 500 MHz target? ☐ Yes ☐ No

Overall:
  - Are primitive delays consistent with Verilog synthesis timing reports? ☐ Yes ☐ No
  - Notes: _________________________________________________
```
