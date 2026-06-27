// =============================================================================
// Testbench: mac_tb
// DUT:       pipelined_mac (v1 — 3-stage scalar MAC)
//
// Tests:
//   1. Basic multiplication:  5 × 3  = 15  (accum: 15)
//   2. Accumulation:          7 × 2  = 14  (accum: 29)
//   3. Accumulation:          4 × 6  = 24  (accum: 53)
//
// Expected final result: 53
// =============================================================================

`timescale 1ns/1ps

module mac_tb;

    // ---------------------------------------------------------
    // DUT signals
    // ---------------------------------------------------------
    reg                     clk;
    reg                     rst;
    reg                     en;
    reg  signed [15:0]      a;
    reg  signed [15:0]      b;
    wire signed [31:0]      result;
    wire                    valid;

    // ---------------------------------------------------------
    // Instantiate DUT
    // ---------------------------------------------------------
    pipelined_mac #(
        .WIDTH(16)
    ) dut (
        .clk    (clk),
        .rst    (rst),
        .en     (en),
        .a      (a),
        .b      (b),
        .result (result),
        .valid  (valid)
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
        $dumpfile("../results/waveforms/mac.vcd");
        $dumpvars(0, mac_tb);

        // Initialize
        rst = 1; en = 0;
        a = 16'sd0; b = 16'sd0;

        // Hold reset for 1.5 cycles
        #15 rst = 0;

        $display("\n");
        $display("=================================================");
        $display("  Pipelined MAC Unit Test (v1 - Scalar)");
        $display("=================================================");

        // ----- Test 1: 5 × 3 = 15 -----
        #10;
        a = 16'sd5; b = 16'sd3; en = 1;
        #10;
        a = 16'sd0; b = 16'sd0; en = 0;

        // ----- Test 2: 7 × 2 = 14 → accum = 29 -----
        #10;
        a = 16'sd7; b = 16'sd2; en = 1;
        #10;
        a = 16'sd0; b = 16'sd0; en = 0;

        // ----- Test 3: 4 × 6 = 24 → accum = 53 -----
        #10;
        a = 16'sd4; b = 16'sd6; en = 1;
        #10;
        a = 16'sd0; b = 16'sd0; en = 0;

        #50;
        $display("=================================================");
        $display("  Test Complete — Expected Final Accum: 53");
        $display("=================================================\n");
        $finish;
    end

    // ---------------------------------------------------------
    // Monitor
    // ---------------------------------------------------------
    initial begin
        $monitor("Time=%0t | a=%4d | b=%4d | result=%6d | valid=%b",
                 $time, a, b, result, valid);
    end

endmodule
