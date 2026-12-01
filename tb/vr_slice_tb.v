`timescale 1ns/1ps
module vr_slice_tb;
  reg clk = 0, rst_n = 0;
  reg in_valid = 0; reg [31:0] in_data = 0;
  wire in_ready, out_valid; wire [31:0] out_data;
  reg out_ready = 0;

  vr_slice #(.W(32)) dut (
    .clk(clk), .rst_n(rst_n),
    .in_valid(in_valid), .in_ready(in_ready), .in_data(in_data),
    .out_valid(out_valid), .out_ready(out_ready), .out_data(out_data));

  always #5 clk = ~clk;

  integer got = 0, errors = 0;
  always @(posedge clk) if (rst_n) begin
    out_ready <= ($random % 2);
    if (in_valid && in_ready) in_data <= in_data + 1;
    if (!in_valid || in_ready) in_valid <= ($random % 4 != 0);
    if (out_valid && out_ready) begin
      if (out_data !== got) begin
        errors = errors + 1;
        $display("FAIL: expected %0d got %0d", got, out_data);
      end
      got = got + 1;
    end
  end

  initial begin
    $dumpfile("vr_slice_tb.vcd"); $dumpvars(0, vr_slice_tb);
    #22 rst_n = 1;
    #5000;
    if (errors == 0 && got > 100) $display("PASS: vr_slice, %0d transfers, no loss", got);
    else $display("FAIL: vr_slice errors=%0d got=%0d", errors, got);
    $finish;
  end
endmodule
