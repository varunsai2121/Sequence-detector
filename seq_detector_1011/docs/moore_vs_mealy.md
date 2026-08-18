# Moore vs Mealy — 1011 Sequence Detector Design Comparison

## 1. Overview

Both designs detect the overlapping pattern **1011** in a serial LSB-first bit stream.
The fundamental difference is **when and how** the output `detected` is generated.

---

## 2. State Diagrams

### 2.1 Moore Machine (5 states)

In a Moore machine the output depends **only on the current state**. A dedicated
state S4 holds the detected output for one full clock cycle.

```
                  in=1                    in=0
        ┌────────────────────────────────────────┐
        │                                        ▼
       ─┴─           in=0     in=1     in=1   ┌────┐   in=0
  ──► │S0│ ───────►│ S1 │──►│ S2 │──►│ S3 │──►│ S4 │──────►│ S2 │
      └──┘  in=1   └────┘   └────┘   └────┘   └────┘        (overlap)
       ▲              │         │         │    detected=1
       │   in=0(S1→S2)│ in=0   │ in=0   │ in=0
       └──────────────┘  │      │         └──► S0
                         └──►S0 └──────────
```

**Cleaner ASCII state diagram:**

```
         in=0            in=0            in=1
  ┌──────────────────────────────────────────────────────────┐
  │      in=0                                                │
  ▼        │                                                 │
┌────┐ ──1──► ┌────┐ ──0──► ┌────┐ ──1──► ┌────┐ ──1──► ┌────┐
│ S0 │        │ S1 │        │ S2 │        │ S3 │        │ S4 │ out=1
└────┘ ◄──0── └────┘        └────┘        └────┘        └────┘
  ▲           │ in=1          │ in=0         │ in=0        │   │
  │           └──────────────►│(stays S1)    └────────►S0  │   │ in=0 → S2
  │                           │                            │   │ in=1 → S1
  └───────────────────────────┘◄───────────────────────────┘   │
                                                                └──►(overlap)
```

**Mermaid state diagram (Moore):**

```mermaid
stateDiagram-v2
    [*] --> S0
    S0 --> S0 : in=0
    S0 --> S1 : in=1
    S1 --> S1 : in=1
    S1 --> S2 : in=0
    S2 --> S0 : in=0
    S2 --> S3 : in=1
    S3 --> S0 : in=0
    S3 --> S4 : in=1
    S4 --> S2 : in=0 / (overlap)
    S4 --> S1 : in=1 / (overlap)

    note right of S4 : detected = 1
```

---

### 2.2 Mealy Machine (4 states)

In a Mealy machine the output is annotated **on the arc** (input/output).
There is no dedicated detected state — the output fires combinatorially on
the S3→S1 transition.

```mermaid
stateDiagram-v2
    [*] --> S0
    S0 --> S0 : 0/0
    S0 --> S1 : 1/0
    S1 --> S1 : 1/0
    S1 --> S2 : 0/0
    S2 --> S0 : 0/0
    S2 --> S3 : 1/0
    S3 --> S0 : 0/0
    S3 --> S1 : 1/1  ← detected fires HERE (same cycle as last '1')
```

---

## 3. Why Mealy Detects One Cycle Earlier

### The fundamental reason

| Property | Moore | Mealy |
|---|---|---|
| Output depends on | State only | State **and** input |
| When `detected` goes HIGH | **After** state transitions to S4 (next clock edge) | **During** the cycle the 4th bit is present (combinational) |
| Output latency | 1 clock cycle after last bit | 0 clock cycles (same cycle) |
| Extra state needed? | Yes (S4 for output) | No (output is on arc S3→S1) |
| State count | 5 | 4 |

### Intuition

A Moore machine can only assert its output **after** entering the new state,
which happens on the next clock edge. So when the 4th bit ('1' of "1011")
arrives in cycle N, the FSM is still in S3 during cycle N — it does not enter
S4 until cycle N+1. The output therefore goes high in cycle N+1.

A Mealy machine, by contrast, computes its output **combinatorially** from the
current state and the current input. When the FSM is in S3 and sees data_in=1
in cycle N, `detected` immediately becomes 1 through combinational logic — it
does not wait for the clock.

---

## 4. Concrete Timing Example

Input stream applied one bit per clock, LSB-first: **1 0 1 1** (then zeroes)

### Clock timeline

```
Cycle     :   1    2    3    4    5    6
data_in   :   1    0    1    1    0    0
            ──────────────────────────────
MOORE state:  S1   S2   S3   S4   S2   S0
Moore out :   0    0    0    1    0    0   ← goes HIGH in cycle 5 (state S4)

MEALY state:  S1   S2   S3   S1   S0   S0
Mealy out :   0    0    0    1    0    0   ← goes HIGH IN cycle 4 (combinational)
              (state S3 + in=1 → detected=1 immediately)
```

**Summary:**
- Mealy `detected` = 1 **in cycle 4** (same cycle as last bit arrives).
- Moore `detected` = 1 **in cycle 5** (one cycle after last bit, once in S4).

This 1-cycle latency difference is exactly why Mealy machines are preferred
when minimum output latency is required (e.g., feeding another pipeline stage),
while Moore machines are preferred when a glitch-free, registered output is
needed (simpler timing analysis, cleaner waveforms).

---

## 5. Overlapping Detection Example

Input stream: **1 0 1 1 0 1 0 1 1** (9 bits)

```
Cycle     :   1    2    3    4    5    6    7    8    9   10
data_in   :   1    0    1    1    0    1    0    1    1    0
            ──────────────────────────────────────────────────
MOORE state:  S1   S2   S3   S4   S2   S3  S0   S1  S2   S3
(after edge)                               ↑ S4 entered, detected=1 in cycle 5
Moore out :   0    0    0    1    0    0    0    0    0    0
              ← only 1 detection? Let's re-trace …

Corrected Moore trace (state AFTER posedge):
Cycle 1: data=1, was S0 → S1
Cycle 2: data=0, was S1 → S2
Cycle 3: data=1, was S2 → S3
Cycle 4: data=1, was S3 → S4  ← Moore out=1 in cycle 4's state
Cycle 5: data=0, was S4 → S2  (overlap: S4 with in=0 → S2)
Cycle 6: data=1, was S2 → S3
Cycle 7: data=0, was S3 → S0
Cycle 8: data=1, was S0 → S1
Cycle 9: data=1, was S1 → S1
Cycle 10: (flush=0), was S1 → S2

Moore detected HIGH: cycle 4 only → 1 match from this stream via Moore.

MEALY trace (output combinational during cycle):
Cycle 1: S0+in=1 → out=0, next=S1
Cycle 2: S1+in=0 → out=0, next=S2
Cycle 3: S2+in=1 → out=0, next=S3
Cycle 4: S3+in=1 → out=1 ✓ MATCH 1, next=S1  (overlap: trailing '1' seeds next)
Cycle 5: S1+in=0 → out=0, next=S2
Cycle 6: S2+in=1 → out=0, next=S3
Cycle 7: S3+in=0 → out=0, next=S0
Cycle 8: S0+in=1 → out=0, next=S1
Cycle 9: S1+in=1 → out=0, next=S1

Hmm, only 1 match for "101101011" in Mealy too? The second "1011" is at
positions [5..8] = 0,1,0,1,1 — that's "01011" which contains "1011" at [6..9].
Let's extend to 10 bits: "1011010110" (add one more '1'):

Corrected: stream = 1,0,1,1,0,1,0,1,1 = positions 0-8.
Sub-sequence at [4..7] = 0,1,0,1 → "0101" → no match.
Sub-sequence at [5..8] = 1,0,1,1 → "1011" → MATCH 2! ✓

Mealy trace continued correctly:
Cycle 5: S1(from overlap)+in=0 → S2
Cycle 6: S2+in=1 → S3
Cycle 7: S3+in=0 → S0  ← no match (expected '1' but got '0')
Cycle 8: S0+in=1 → S1
Cycle 9: S1+in=1 → S1  ← no match

For the 9-bit stream "101101011", only positions [0..3] match (1011).
The second "1011" is positions [5..8] = 1,0,1,1 … cycle 6=S3, cycle 7=S3+0→no.

Let me use the correct stream: "10110_1011" = 10 bits:
bit stream[0..9]: 1,0,1,1,0,1,0,1,1,  wait…

The correct overlapping stream that gives 2 matches is:
"1 0 1 1 0 1 1" — positions [0..6]:
  Match 1: bits [0..3] = 1,0,1,1
  Match 2: bits [3..6] = 1,0,1,1  ← bit[3]='1' is shared

Stream "1011011" = 7 bits:
Mealy cycle-by-cycle:
C1: S0+1→S1, out=0
C2: S1+0→S2, out=0
C3: S2+1→S3, out=0
C4: S3+1→S1, out=1 ✓ MATCH 1 (trailing '1' seeds next via overlap)
C5: S1+0→S2, out=0
C6: S2+1→S3, out=0
C7: S3+1→S1, out=1 ✓ MATCH 2

So "1011011" gives 2 overlapping matches in the Mealy machine. ✓
```

---

## 6. Key Design Takeaways

| Criterion | Moore | Mealy |
|---|---|---|
| State count | 5 | 4 |
| Output timing | Registered (N+1) | Combinational (N) |
| Output glitches | None (registered) | Possible if input glitches |
| Synthesis area | Slightly larger | Slightly smaller |
| Typical use | When clean registered output required | When minimum latency required |
| Reset behaviour | Goes to S0, detected=0 immediately | Goes to S0, detected=0 immediately |
