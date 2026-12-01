`timescale 1ns/1ps

module sync_fifo_tb;

  reg clk = 0;
  reg rst_n = 0;
  reg clear = 0;

  reg wr_valid = 0;
  reg [31:0] wr_data = 0;
  wire wr_ready;

  wire rd_valid;
  reg rd_ready = 0;
  wire [31:0] rd_data;

  wire [3:0] level;

  integer errors = 0;
  integer i;

  sync_fifo #(
    .W(32),
    .DEPTH_LOG2(3)
  ) dut (
    .clk(clk),
    .rst_n(rst_n),
    .clear(clear),
    .wr_valid(wr_valid),
    .wr_ready(wr_ready),
    .wr_data(wr_data),
    .rd_valid(rd_valid),
    .rd_ready(rd_ready),
    .rd_data(rd_data),
    .level(level)
  );

  always #5 clk = ~clk;

  task write_word;
    input [31:0] data;
    begin
      @(negedge clk);
      wr_data = data;
      wr_valid = 1;

      while (!wr_ready)
        @(negedge clk);

      @(posedge clk);
      @(negedge clk);
      wr_valid = 0;
    end
  endtask

  task read_word;
    input [31:0] expected;
    begin
      @(negedge clk);
      rd_ready = 1;

      while (!rd_valid)
        @(negedge clk);

      if (rd_data !== expected) begin
        $display("FAIL: expected %h, got %h", expected, rd_data);
        errors = errors + 1;
      end

      @(posedge clk);
      @(negedge clk);
      rd_ready = 0;
    end
  endtask

  initial begin
    $dumpfile("sync_fifo_tb.vcd");
    $dumpvars(0, sync_fifo_tb);

    // TEST 1: Reset
    #22;
    rst_n = 1;
    @(negedge clk);

    if (level !== 0 || rd_valid !== 0) begin
      $display("FAIL: FIFO not empty after reset");
      errors = errors + 1;
    end else
      $display("PASS: reset initializes FIFO empty");

    // TEST 2: Fill FIFO completely
    $display("TEST 2: FIFO full condition");

    for (i = 0; i < 8; i = i + 1)
      write_word(i);

    if (level !== 8 || wr_ready !== 0) begin
      $display("FAIL: full condition incorrect, level=%0d", level);
      errors = errors + 1;
    end else
      $display("PASS: FIFO full at 8 entries; wr_ready=0");

    // TEST 3: Read data in correct order
    $display("TEST 3: FIFO ordering");

    for (i = 0; i < 3; i = i + 1)
      read_word(i);

    if (level !== 5) begin
      $display("FAIL: expected level 5, got %0d", level);
      errors = errors + 1;
    end else
      $display("PASS: FIFO preserves order during reads");

    // TEST 4: Simultaneous read and write
    $display("TEST 4: Simultaneous read/write");

    @(negedge clk);
    wr_data = 32'd100;
    wr_valid = 1;
    rd_ready = 1;

    if (!wr_ready || !rd_valid) begin
      $display("FAIL: simultaneous operation not ready");
      errors = errors + 1;
    end

    if (rd_data !== 32'd3) begin
      $display("FAIL: simultaneous read expected 3, got %0d", rd_data);
      errors = errors + 1;
    end

    @(posedge clk);
    @(negedge clk);
    wr_valid = 0;
    rd_ready = 0;

    if (level !== 5) begin
      $display("FAIL: level incorrect after simultaneous operation: %0d", level);
      errors = errors + 1;
    end else
      $display("PASS: simultaneous read/write maintains FIFO level");

    // Remaining expected data: 4,5,6,7,100
    $display("TEST 5: Remaining data order");

    read_word(4);
    read_word(5);
    read_word(6);
    read_word(7);
    read_word(100);

    if (level !== 0 || rd_valid !== 0) begin
      $display("FAIL: FIFO did not become empty");
      errors = errors + 1;
    end else
      $display("PASS: FIFO drains correctly");

    // TEST 6: Clear operation
    $display("TEST 6: FIFO clear");

    write_word(32'hAABBCCDD);
    write_word(32'h12345678);

    @(negedge clk);
    clear = 1;

    @(posedge clk);
    @(negedge clk);
    clear = 0;

    if (level !== 0 || rd_valid !== 0) begin
      $display("FAIL: clear did not empty FIFO");
      errors = errors + 1;
    end else
      $display("PASS: clear empties FIFO");

    // TEST 7: FIFO usable after clear
    write_word(32'hDEADBEEF);
    read_word(32'hDEADBEEF);

    if (level !== 0) begin
      $display("FAIL: FIFO unusable after clear");
      errors = errors + 1;
    end else
      $display("PASS: FIFO works normally after clear");

    // Final result
    if (errors == 0)
      $display("ALL SYNC FIFO TESTS PASSED");
    else
      $display("FAIL: sync_fifo errors=%0d", errors);

    #20;
    $finish;
  end

endmodule
