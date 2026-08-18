// =============================================================================
// Testbench : tb_mealy
// DUT       : seq_detector_mealy
// Self-checking with three distinct test vectors:
//   TV1: "00000000"    → no match expected
//   TV2: "10110000"    → single match expected
//   TV3: "101101011"   → overlapping: 2 matches expected
//
// Key difference from Moore TB:
//   Mealy 'detected' is COMBINATIONAL — it goes high in the SAME cycle
//   as the last input bit, so we sample it immediately after applying
//   data_in (before the next clock edge latches the new state).
//
// Waveform : dumped to sim/mealy.vcd
// =============================================================================

`timescale 1ns/1ps

module tb_mealy;

    // -------------------------------------------------------------------------
    // DUT I/O
    // -------------------------------------------------------------------------
    reg  clk, rst_n, data_in;
    wire detected;

    seq_detector_mealy dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .data_in  (data_in),
        .detected (detected)
    );

    // -------------------------------------------------------------------------
    // Clock: 10 ns period
    // -------------------------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // VCD dump
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("sim/mealy.vcd");
        $dumpvars(0, tb_mealy);
    end

    // -------------------------------------------------------------------------
    // Helper task: feed bits and check detected COMBINATORIALLY
    // -------------------------------------------------------------------------
    integer match_count;

    task apply_stream;
        input [63:0] stream;
        input integer len;
        input integer exp_matches;
        input [127:0] label;
        integer i;
        reg    bit_val;
        begin
            match_count = 0;
            rst_n = 0;
            @(posedge clk); #1;
            rst_n = 1;

            for (i = 0; i < len; i = i + 1) begin
                bit_val = stream[i];
                data_in = bit_val;
                // Wait half a clock to let combinational output settle,
                // but still before the next posedge latches the new state
                #4;   // 4 ns after posedge (clock period = 10 ns)
                if (detected) begin
                    match_count = match_count + 1;
                    $display("  [MEALY] Pattern detected at bit index %0d (same-cycle)", i);
                end
                // Now wait for the posedge to advance state
                @(posedge clk); #1;
            end

            if (match_count === exp_matches)
                $display("  [MEALY] %s → PASS  (matches=%0d)", label, match_count);
            else
                $display("  [MEALY] %s → FAIL  (expected=%0d got=%0d)",
                         label, exp_matches, match_count);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main stimulus
    // -------------------------------------------------------------------------
    initial begin
        $display("=================================================");
        $display("  Mealy FSM — 1011 Sequence Detector Testbench  ");
        $display("=================================================");

        data_in = 0;
        rst_n   = 0;
        repeat(2) @(posedge clk);

        // -----------------------------------------------------------------
        // TV1: "00000000" → 0 matches
        // -----------------------------------------------------------------
        $display("\n[TV1] Input: 0000_0000  Expected matches: 0");
        apply_stream(64'h00, 8, 0, "TV1_NoMatch    ");

        // -----------------------------------------------------------------
        // TV2: "1-0-1-1-0-0-0-0" → 1 match (Mealy fires on bit[3])
        // -----------------------------------------------------------------
        $display("\n[TV2] Input: 1-0-1-1-0-0-0-0  Expected matches: 1");
        apply_stream(64'h0D, 8, 1, "TV2_SingleMatch");

        // -----------------------------------------------------------------
        // TV3: "1-0-1-1-0-1-0-1-1" → 2 overlapping matches
        // -----------------------------------------------------------------
        $display("\n[TV3] Input: 1-0-1-1-0-1-0-1-1  Expected matches: 2 (overlapping)");
        apply_stream(64'h11B, 9, 2, "TV3_Overlap    ");

        $display("\n=================================================");
        $display("  Simulation complete. Check PASS/FAIL above.  ");
        $display("=================================================");
        $finish;
    end

endmodule
