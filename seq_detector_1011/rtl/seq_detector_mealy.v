// =============================================================================
// Module  : seq_detector_mealy
// Pattern : 1011 (overlapping, LSB-first serial input)
// Type    : Mealy machine  -- output depends on BOTH current state AND input
//
// State Encoding: Binary (2-bit), Mealy needs only 4 states (one fewer than
//   Moore) because the output is generated combinatorially on the arc, so
//   there is no dedicated "detected" state — the output fires on the transition
//   S3 -> S1 (when the 4th bit '1' arrives).
//
// Overlapping strategy: on detection (S3 + input '1'), the FSM goes to S1
//   (one '1' seen) so the final '1' of the detected pattern seeds the next
//   potential match.
//
// States:
//   S0 : IDLE   - no bits matched
//   S1 : GOT1   - matched prefix "1"
//   S2 : GOT10  - matched prefix "10"
//   S3 : GOT101 - matched prefix "101"
//
// State Transition & Output Table (Mealy):
//   State  | Input | Next   | detected
//   -------+-------+--------+---------
//   S0     |  0    |  S0    |  0
//   S0     |  1    |  S1    |  0
//   S1     |  0    |  S2    |  0
//   S1     |  1    |  S1    |  0
//   S2     |  0    |  S0    |  0
//   S2     |  1    |  S3    |  0
//   S3     |  0    |  S0    |  0
//   S3     |  1    |  S1    |  1  ← detected fires HERE (same cycle as last bit)
//
// Key difference from Moore: detected is asserted IN THE SAME CLOCK CYCLE
//   as the final input bit arrives, not one cycle later.
// =============================================================================

module seq_detector_mealy (
    input  wire clk,
    input  wire rst_n,   // active-low synchronous reset
    input  wire data_in,
    output wire detected  // '1' on the clock cycle the 4th bit is presented
);

    // -------------------------------------------------------------------------
    // State encoding (2-bit binary — 4 states only)
    // -------------------------------------------------------------------------
    localparam [1:0]
        S0 = 2'd0,   // Idle
        S1 = 2'd1,   // Got "1"
        S2 = 2'd2,   // Got "10"
        S3 = 2'd3;   // Got "101"

    reg [1:0] state, next_state;

    // -------------------------------------------------------------------------
    // State register (synchronous reset)
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst_n)
            state <= S0;
        else
            state <= next_state;
    end

    // -------------------------------------------------------------------------
    // Next-state logic (combinational)
    // -------------------------------------------------------------------------
    always @(*) begin
        case (state)
            S0: next_state = data_in ? S1 : S0;
            S1: next_state = data_in ? S1 : S2;
            S2: next_state = data_in ? S3 : S0;
            S3: next_state = data_in ? S1 : S0;  // on '1': go S1 (overlap)
            default: next_state = S0;
        endcase
    end

    // -------------------------------------------------------------------------
    // Mealy output: combinational function of state AND input
    // detected fires when in S3 and data_in == 1  (completing "1011")
    // -------------------------------------------------------------------------
    assign detected = (state == S3) && data_in;

endmodule
