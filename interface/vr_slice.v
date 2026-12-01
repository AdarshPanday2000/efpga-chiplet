`timescale 1ns/1ps
// One-stage valid/ready register slice. Holds data under backpressure.
module vr_slice #(parameter W = 32) (
  input  wire         clk,
  input  wire         rst_n,
  input  wire         in_valid,
  output wire         in_ready,
  input  wire [W-1:0] in_data,
  output reg          out_valid,
  input  wire         out_ready,
  output reg  [W-1:0] out_data
);
  assign in_ready = !out_valid || out_ready;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) out_valid <= 1'b0;
    else if (in_ready) begin
      out_valid <= in_valid;
      if (in_valid) out_data <= in_data;
    end
  end
endmodule
