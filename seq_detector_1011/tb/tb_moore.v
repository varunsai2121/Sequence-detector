// =============================================================================
// Testbench : tb_moore
// DUT       : seq_detector_moore
// Self-checking with three distinct test vectors:
//   TV1: "00000000"    → no match expected
//   TV2: "10110000"    → single match at bit[3]
//   TV3: "10110101 1"  → overlapping: 1011 then 01011 overlapping → 2 matches
//
// Waveform : dumped to sim/moore.vcd
// =============================================================================

`timescale 1ns/1ps

module tb_moore;

    // -------------------------------------------------------------------------
    // DUT I/O
    // -------------------------------------------------------------------------
    reg  clk, rst_n, data_in;
    wire detected;

    seq_detector_moore dut (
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
        $dumpfile("sim/moore.vcd");
        $dumpvars(0, tb_moore);
    end

    // -------------------------------------------------------------------------
    // Helper task: apply one bit and check detected on the NEXT rising edge
    // (Moore output is registered — it follows state by 1 cycle)
    // -------------------------------------------------------------------------
    integer bit_idx;
    integer match_count;
    integer expected_matches;

    // Task: feed a bit stream, count detections, compare with expected
    task apply_stream;
        input [63:0] stream;   // up to 64 bits, padded with 0s
        input integer len;
        input integer exp_matches;
        input [127:0] label;   // test-vector name (16 chars)
        integer i;
        reg    bit_val;
        begin
            match_count = 0;
            rst_n = 0;
            @(posedge clk); #1;
            rst_n = 1;

            for (i = 0; i < len; i = i + 1) begin
                bit_val  = stream[i];   // LSB-first
                data_in  = bit_val;
                @(posedge clk); #1;
                // Moore: sample detected ONE clock after the bit is captured
                if (detected) begin
                    match_count = match_count + 1;
                    $display("  [MOORE] Pattern detected at bit index %0d", i);
                end
            end
            // Flush one extra cycle so the last detection can register
            data_in = 0;
            @(posedge clk); #1;
            if (detected) begin
                match_count = match_count + 1;
                $display("  [MOORE] Pattern detected at flush cycle");
            end

            if (match_count === exp_matches)
                $display("  [MOORE] %s → PASS  (matches=%0d)", label, match_count);
            else
                $display("  [MOORE] %s → FAIL  (expected=%0d got=%0d)",
                         label, exp_matches, match_count);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main stimulus
    // -------------------------------------------------------------------------
    integer all_pass;

    initial begin
        $display("=================================================");
        $display("  Moore FSM — 1011 Sequence Detector Testbench  ");
        $display("=================================================");

        all_pass    = 1;
        data_in     = 0;
        rst_n       = 0;
        repeat(2) @(posedge clk);

        // -----------------------------------------------------------------
        // TV1: Stream "00000000" (8 bits) → 0 matches
        // Bit order: stream[0] sent first (LSB-first)
        // Bit values: 0,0,0,0,0,0,0,0
        // -----------------------------------------------------------------
        $display("\n[TV1] Input: 0000_0000  Expected matches: 0");
        apply_stream(64'h00, 8, 0, "TV1_NoMatch    ");

        // -----------------------------------------------------------------
        // TV2: Stream "10110000" → single "1011" match
        // Sending bits: 1,0,1,1,0,0,0,0  (stream[0]=1 first)
        // Binary literal (LSB first): bit0=1, bit1=0, bit2=1, bit3=1
        // So stream = 8'b0000_1101 in Verilog bit-field notation
        // i.e., stream[0]=1, stream[1]=0, stream[2]=1, stream[3]=1
        // -----------------------------------------------------------------
        $display("\n[TV2] Input: 1-0-1-1-0-0-0-0  Expected matches: 1");
        // Pack: bit0=1,bit1=0,bit2=1,bit3=1 → 64'h0D
        apply_stream(64'h0D, 8, 1, "TV2_SingleMatch");

        // -----------------------------------------------------------------
        // TV3: Stream "1-0-1-1-0-1-0-1-1" (9 bits)
        // Matches: "1011" at positions 0-3, then "01011" contains "1011"
        // at positions 4-8 (overlap — trailing '1' of first match reused).
        // Expected: 2 matches
        // Pack LSB-first: bit0=1,bit1=0,bit2=1,bit3=1,bit4=0,bit5=1,bit6=0,bit7=1,bit8=1
        // → 64'h11B  (binary: 1_0001_1011)
        // -----------------------------------------------------------------
        $display("\n[TV3] Input: 1-0-1-1-0-1-0-1-1  Expected matches: 2 (overlapping)");
        apply_stream(64'h11B, 9, 2, "TV3_Overlap    ");

        $display("\n=================================================");
        $display("  Simulation complete. Check PASS/FAIL above.  ");
        $display("=================================================");
        $finish;
    end

endmodule
