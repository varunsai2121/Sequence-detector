// =============================================================================
// Module  : seq_detector_moore
// Pattern : 1011 (overlapping, LSB-first serial input)
// Type    : Moore machine  -- output depends ONLY on current state
//
// State Encoding: Binary (3-bit), chosen for compactness over one-hot because
//   the state count (5 states) fits in 3 bits and the synthesis tool can
//   optimise the next-state logic more aggressively with binary encoding.
//
// Overlapping strategy: after detecting "1011", the FSM rewinds to S2 (one
//   '1' already seen) rather than S0, so that the trailing '1' of one match
//   can serve as the leading '1' of the next match (e.g. "101101011").
//
// States:
//   S0 : IDLE  - no bits matched
//   S1 : GOT1  - matched prefix "1"
//   S2 : GOT10 - matched prefix "10"
//   S3 : GOT101- matched prefix "101"
//   S4 : FOUND - full pattern "1011" detected  -> detected = 1 (Moore output)
//
// State Transition Table:
//   State  | Input=0 | Input=1
//   -------+---------+---------
//   S0     |  S0     |  S1
//   S1     |  S2     |  S1
//   S2     |  S0     |  S3
//   S3     |  S0     |  S4   (wait for second '1')
//   S4     |  S2     |  S1   (overlap: trailing '1' of "1011" restarts)
//
// Note: In Moore, detected is asserted ONE CYCLE after the last bit arrives
//       because the output is registered with the state.
// =============================================================================

module seq_detector_moore (
    input  wire clk,
    input  wire rst_n,   // active-low synchronous reset
    input  wire data_in,
    output wire detected  // '1' only in state S4
);

    // -------------------------------------------------------------------------
    // State encoding
    // -------------------------------------------------------------------------
    localparam [2:0]
        S0 = 3'd0,   // Idle
        S1 = 3'd1,   // Got "1"
        S2 = 3'd2,   // Got "10"
        S3 = 3'd3,   // Got "101"
        S4 = 3'd4;   // Got "1011" → detected!

    reg [2:0] state, next_state;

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
            S3: next_state = data_in ? S4 : S0;   // expects second '1' (1011)
            S4: next_state = data_in ? S1 : S2;   // overlap: last '1' of match
            default: next_state = S0;
        endcase
    end

    // -------------------------------------------------------------------------
    // Moore output: depends only on current state
    // detected is HIGH when state == S4
    // -------------------------------------------------------------------------
    assign detected = (state == S4);

endmodule
