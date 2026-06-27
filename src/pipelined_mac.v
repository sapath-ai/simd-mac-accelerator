// =============================================================================
// Module:      pipelined_mac
// Description: 3-Stage Pipelined Multiply-Accumulate (MAC) Unit
//              Performs: accum += a * b  every clock cycle (after pipeline fill)
//
// Pipeline Stages:
//   Stage 1: Register inputs (a, b)
//   Stage 2: Multiply (a_reg * b_reg → product_reg)
//   Stage 3: Accumulate (accum_reg += product_reg) → output
//
// Parameters:
//   WIDTH     - Input operand bit width (default: 16)
//
// Ports:
//   clk       - Clock (rising edge triggered)
//   rst       - Synchronous active-high reset
//   en        - Enable signal (gates pipeline advancement)
//   a, b      - Signed input operands [WIDTH-1:0]
//   result    - Accumulated output [2*WIDTH-1:0]
//   valid     - Output valid flag (high when result is meaningful)
//
// Latency:   2 cycles (valid output from cycle 3)
// Throughput: 1 MAC/cycle (steady state)
// Technology: Sky130 130nm (Yosys synthesis)
// =============================================================================

`timescale 1ns/1ps

module pipelined_mac #(
    parameter WIDTH = 16
)(
    input  wire                     clk,
    input  wire                     rst,
    input  wire                     en,
    input  wire signed [WIDTH-1:0]  a,
    input  wire signed [WIDTH-1:0]  b,
    output reg  signed [2*WIDTH-1:0] result,
    output reg                      valid
);

    // ---------------------------------------------------------
    // Internal pipeline registers
    // ---------------------------------------------------------
    reg signed [WIDTH-1:0]    a_reg;        // Stage 1 → Stage 2
    reg signed [WIDTH-1:0]    b_reg;        // Stage 1 → Stage 2
    reg signed [2*WIDTH-1:0]  product_reg;  // Stage 2 → Stage 3
    reg signed [2*WIDTH-1:0]  accum_reg;    // Accumulator (persistent)

    // ---------------------------------------------------------
    // 3-stage pipeline
    // ---------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_reg       <= {WIDTH{1'b0}};
            b_reg       <= {WIDTH{1'b0}};
            product_reg <= {(2*WIDTH){1'b0}};
            accum_reg   <= {(2*WIDTH){1'b0}};
            result      <= {(2*WIDTH){1'b0}};
            valid       <= 1'b0;
        end
        else if (en) begin
            // Stage 1: Sample inputs
            a_reg <= a;
            b_reg <= b;

            // Stage 2: Multiply
            product_reg <= a_reg * b_reg;

            // Stage 3: Accumulate and output
            accum_reg <= accum_reg + product_reg;
            result    <= accum_reg;
            valid     <= 1'b1;
        end
        else begin
            valid <= 1'b0;
        end
    end

endmodule
