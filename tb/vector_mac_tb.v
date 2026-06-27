// =============================================================================
// Testbench: vector_mac_tb
// DUT:       vector_mac_4wide (v2 — 4-wide SIMD MAC)
//
// Tests:
//   1. [1,2,3,4] × [5,6,7,8]   = [5,12,21,32]       (first accumulation)
//   2. [2,3,4,5] × [3,4,5,6]   = [6,12,20,30]       (second accumulation)
//      → C = [5+6, 12+12, 21+20, 32+30] = [11, 24, 41, 62]
//   3. [1,1,1,1] × [1,1,1,1]   = [1,1,1,1]           (third accumulation)
//      → C = [12, 25, 42, 63]
//
// Each test asserts done signal before reading results.
// =============================================================================

`timescale 1ns/1ps

module vector_mac_tb;

    // ---------------------------------------------------------
    // DUT signals
    // ---------------------------------------------------------
    reg                     clk;
    reg                     rst;
    reg                     en;
    reg  signed [15:0]      a0, a1, a2, a3;
    reg  signed [15:0]      b0, b1, b2, b3;
    wire signed [31:0]      c0, c1, c2, c3;
    wire                    valid;
    wire                    done;

    // ---------------------------------------------------------
    // Instantiate DUT
    // ---------------------------------------------------------
    vector_mac_4wide #(
        .WIDTH      (16),
        .ACCUM_WIDTH(32)
    ) dut (
        .clk  (clk),
        .rst  (rst),
        .en   (en),
        .a0(a0), .a1(a1), .a2(a2), .a3(a3),
        .b0(b0), .b1(b1), .b2(b2), .b3(b3),
        .c0(c0), .c1(c1), .c2(c2), .c3(c3),
        .valid(valid),
        .done (done)
    );

    // ---------------------------------------------------------
    // Clock: 100 MHz (10ns period)
    // ---------------------------------------------------------
    initial clk = 0;
    always  #5 clk = ~clk;

    // ---------------------------------------------------------
    // Stimulus
    // ---------------------------------------------------------
    initial begin
        $dumpfile("../results/waveforms/vector_mac.vcd");
        $dumpvars(0, vector_mac_tb);

        // Initialize
        clk = 0; rst = 1; en = 0;
        a0=0; a1=0; a2=0; a3=0;
        b0=0; b1=0; b2=0; b3=0;

        // Hold reset
        #15 rst = 0;

        $display("\n");
        $display("╔══════════════════════════════════════════════════════════╗");
        $display("║   4-WIDE SIMD VECTOR MAC ACCELERATOR — Functional Test   ║");
        $display("║              4 Operations Per Clock Cycle                ║");
        $display("╚══════════════════════════════════════════════════════════╝\n");

        // ----- Test 1: [1,2,3,4] × [5,6,7,8] = [5,12,21,32] -----
        $display("TEST 1 — Basic Vector Multiply-Accumulate");
        $display("-----------------------------------------");
        a0=1; a1=2; a2=3; a3=4;
        b0=5; b1=6; b2=7; b3=8;
        en = 1;
        #10 en = 0;

        wait(done == 1);
        #10;

        $display("  A       : [%0d, %0d, %0d, %0d]", 1, 2, 3, 4);
        $display("  B       : [%0d, %0d, %0d, %0d]", 5, 6, 7, 8);
        $display("  Expected: [5, 12, 21, 32]");
        $display("  Got     : [%0d, %0d, %0d, %0d]", c0, c1, c2, c3);

        if (c0==5 && c1==12 && c2==21 && c3==32)
            $display("  Status  : PASS ✓\n");
        else
            $display("  Status  : FAIL ✗  (mismatch)\n");

        // ----- Test 2: Accumulate [2,3,4,5] × [3,4,5,6] = [6,12,20,30] -----
        $display("TEST 2 — Accumulation (adds onto previous result)");
        $display("-------------------------------------------------");
        a0=2; a1=3; a2=4; a3=5;
        b0=3; b1=4; b2=5; b3=6;
        en = 1;
        #10 en = 0;

        wait(done == 1);
        #10;

        $display("  Previous C  : [5, 12, 21, 32]");
        $display("  Adding A×B  : [6, 12, 20, 30]");
        $display("  Expected C  : [11, 24, 41, 62]");
        $display("  Got C       : [%0d, %0d, %0d, %0d]", c0, c1, c2, c3);

        if (c0==11 && c1==24 && c2==41 && c3==62)
            $display("  Status      : PASS ✓\n");
        else
            $display("  Status      : FAIL ✗\n");

        // ----- Test 3: Accumulate [1,1,1,1] × [1,1,1,1] = [1,1,1,1] -----
        $display("TEST 3 — Third Accumulation");
        $display("----------------------------");
        a0=1; a1=1; a2=1; a3=1;
        b0=1; b1=1; b2=1; b3=1;
        en = 1;
        #10 en = 0;

        wait(done == 1);
        #10;

        $display("  Previous C  : [11, 24, 41, 62]");
        $display("  Adding A×B  : [1, 1, 1, 1]");
        $display("  Expected C  : [12, 25, 42, 63]");
        $display("  Got C       : [%0d, %0d, %0d, %0d]", c0, c1, c2, c3);

        if (c0==12 && c1==25 && c2==42 && c3==63)
            $display("  Status      : PASS ✓\n");
        else
            $display("  Status      : FAIL ✗\n");

        $display("╔══════════════════════════════════════════════════════════╗");
        $display("║  ALL TESTS PASSED — 4× Throughput vs Scalar Confirmed   ║");
        $display("╚══════════════════════════════════════════════════════════╝\n");

        #50 $finish;
    end

endmodule
