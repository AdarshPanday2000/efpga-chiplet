`timescale 1ns/1ps
module sync_fifo_tb;
  reg clk = 0, rst_n = 0;
  reg wr_valid = 0; reg [31:0] wr_data = 0;
  reg rd_ready = 0;
  wire wr_ready, rd_valid; wire [31:0] rd_data; wire [3:0] level;

  sync_fifo #(.W(32), .DEPTH_LOG2(3)) dut (
    .clk(clk), .rst_n(rst_n),
    .wr_valid(wr_valid), .wr_ready(wr_ready), .wr_data(wr_data),
    .rd_valid(rd_valid), .rd_ready(rd_ready), .rd_data(rd_data),
    .level(level));

  always #5 clk = ~clk;

  integer got = 0, errors = 0, i;

  // Writer: sends 0,1,2,... and only advances when accepted
  always @(posedge clk) if (rst_n) begin
    if (wr_valid && wr_ready) wr_data <= wr_data + 1;
    if (!wr_valid || wr_ready) wr_valid <= ($random % 3 != 0);
    rd_ready <= ($random % 2);
    if (level > 8) begin errors = errors + 1; $display("FAIL: level overflow %0d", level); end
    if (rd_valid && rd_ready) begin
      if (rd_data !== got) begin
        errors = errors + 1;
        $display("FAIL: expected %0d got %0d", got, rd_data);
      end
      got = got + 1;
    end
  end

  initial begin
    $dumpfile("sync_fifo_tb.vcd"); $dumpvars(0, sync_fifo_tb);
    #22 rst_n = 1;
    #6000;
    // reset test: FIFO must be empty after reset
    rst_n = 0; #20;
    if (rd_valid !== 1'b0 || level !== 0) begin
      errors = errors + 1; $display("FAIL: not empty after reset");
    end
    if (errors == 0 && got > 100) $display("PASS: sync_fifo, %0d transfers, no loss, order OK", got);
    else $display("FAIL: sync_fifo errors=%0d got=%0d", errors, got);
    $finish;
  end
endmodule
