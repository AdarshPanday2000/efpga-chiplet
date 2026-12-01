`timescale 1ns/1ps
module chiplet_adapter_tb;
  reg clk = 0, resetn = 0;
  reg cfg_start = 0, cfg_valid = 0; reg [31:0] cfg_data = 0;
  reg fail = 0;
  wire cfg_done, cfg_error;
  wire in_strobe; wire [31:0] in_data;
  wire sec_busy, sec_done, sec_reject, sec_reject_tag, sec_reject_replay;

  chiplet_adapter #(.DEPTH_LOG2(3)) dut (
    .clk(clk), .resetn(resetn),
    .cfg_start(cfg_start), .cfg_valid(cfg_valid), .cfg_data(cfg_data),
    .cfg_done(cfg_done), .cfg_error(cfg_error),
    .in_strobe(in_strobe), .in_data(in_data),
    .sec_busy(sec_busy), .sec_done(sec_done), .sec_reject(sec_reject),
    .sec_reject_tag(sec_reject_tag), .sec_reject_replay(sec_reject_replay));

  sec_mock #(.PKT(16), .BUSY_CYC(10)) sec (
    .clk(clk), .resetn(resetn), .in_strobe(in_strobe), .in_data(in_data),
    .fail(fail), .busy(sec_busy), .done(sec_done), .reject(sec_reject),
    .reject_tag(sec_reject_tag), .reject_replay(sec_reject_replay));

  always #5 clk = ~clk;

  integer errors = 0, recv = 0, sent = 0, total_recv = 0;
  reg [31:0] exp_w = 0;

  // Words must reach the loader in order and never while it is busy
  always @(posedge clk) if (resetn) begin
    if (in_strobe && sec_busy) begin
      errors = errors + 1; $display("FAIL: strobe while loader busy");
    end
    if (in_strobe) begin
      if (in_data !== exp_w) begin
        errors = errors + 1; $display("FAIL: expected %0d got %0d", exp_w, in_data);
      end
      exp_w = exp_w + 1; recv = recv + 1; total_recv = total_recv + 1;
    end
  end

  task expect_true; input cond; input [8*48-1:0] msg; begin
    if (!cond) begin errors = errors + 1; $display("FAIL: %0s", msg); end
  end endtask

  // n back-to-back cfg_valid pulses (data = sent counter)
  task burst; input integer n; integer k; begin
    for (k = 0; k < n; k = k + 1) begin
      @(posedge clk); #1; cfg_valid = 1; cfg_data = sent; sent = sent + 1;
    end
    @(posedge clk); #1; cfg_valid = 0;
  end endtask

  task start_pulse; begin
    @(posedge clk); #1; cfg_start = 1;
    @(posedge clk); #1; cfg_start = 0;
    @(posedge clk); #1;
  end endtask

  task wait_status; integer t; begin
    t = 0;
    while (!cfg_done && !cfg_error && t < 500) begin @(posedge clk); t = t + 1; end
    #1;
  end endtask

  task do_reset; begin
    resetn = 0; cfg_valid = 0; cfg_start = 0;
    repeat (3) @(posedge clk);
    #1 resetn = 1;
    exp_w = 0; sent = 0; recv = 0;
    repeat (2) @(posedge clk);
  end endtask

  initial begin
    $dumpfile("chiplet_adapter_tb.vcd"); $dumpvars(0, chiplet_adapter_tb);

    // A: normal packet, slow SoC writes
    do_reset; start_pulse;
    repeat (16) begin burst(1); repeat ($urandom % 3) @(posedge clk); end
    wait_status; repeat (5) @(posedge clk);
    expect_true(cfg_done === 1'b1, "A: done latched after 1-cycle pulse");
    expect_true(cfg_error === 1'b0, "A: no error");
    expect_true(recv == 16, "A: 16 words delivered");
    start_pulse;
    expect_true(cfg_done === 1'b0, "A: cfg_start clears done");

    // B: words keep arriving while loader is busy (queued, no loss)
    burst(22);
    wait_status; repeat (30) @(posedge clk);
    expect_true(cfg_done === 1'b1, "B: done");
    expect_true(cfg_error === 1'b0, "B: no overflow with queued words");
    expect_true(recv == 38, "B: all 22 words delivered in order");

    // C: too many words while busy -> overflow must be reported
    do_reset; start_pulse;
    burst(28);
    wait_status; repeat (40) @(posedge clk);
    expect_true(cfg_error === 1'b1, "C: FIFO overflow reported as error");
    expect_true(recv >= 16 && recv < 28, "C: overflowed words dropped");
    start_pulse;
    expect_true(cfg_error === 1'b0, "C: cfg_start clears error");

    // D: loader rejects the packet
    do_reset; fail = 1; start_pulse;
    repeat (16) begin burst(1); repeat ($urandom % 3) @(posedge clk); end
    wait_status; repeat (5) @(posedge clk);
    expect_true(cfg_error === 1'b1, "D: reject reported as error");
    expect_true(cfg_done === 1'b0, "D: no done on reject");

    // E: reset clears status
    fail = 0; do_reset;
    expect_true(cfg_error === 1'b0 && cfg_done === 1'b0, "E: reset clears status");

    if (errors == 0)
      $display("PASS: chiplet_adapter, %0d words, order OK, no strobe while busy, overflow and reject flagged", total_recv);
    else
      $display("FAIL: chiplet_adapter errors=%0d", errors);
    $finish;
  end
endmodule
