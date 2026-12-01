`timescale 1ns/1ps
// Protocol adapter: SoC control registers (efpga_control_regs) -> secure loader.
// SoC words are buffered in a sync_fifo and handed to the loader only while it
// is not busy. done/reject are latched so 1-cycle pulses are not missed.
// FIFO overflow is reported through cfg_error (the SoC side has no ready).
module chiplet_adapter #(
  parameter DEPTH_LOG2 = 3
) (
  input  wire        clk,
  input  wire        resetn,
  // SoC side
  input  wire        cfg_start,
  input  wire        cfg_valid,
  input  wire [31:0] cfg_data,
  output wire        cfg_done,
  output wire        cfg_error,
  // security side (secure_efpga_top)
  output wire        in_strobe,
  output wire [31:0] in_data,
  input  wire        sec_busy,
  input  wire        sec_done,
  input  wire        sec_reject,
  input  wire        sec_reject_tag,
  input  wire        sec_reject_replay
);
  wire wr_ready, rd_valid;
  wire [DEPTH_LOG2:0] level;
  wire rd_ready = !sec_busy;

  sync_fifo #(.W(32), .DEPTH_LOG2(DEPTH_LOG2)) u_fifo (
    .clk(clk), .rst_n(resetn),
    .wr_valid(cfg_valid), .wr_ready(wr_ready), .wr_data(cfg_data),
    .rd_valid(rd_valid), .rd_ready(rd_ready), .rd_data(in_data),
    .level(level));

  assign in_strobe = rd_valid && rd_ready;

  wire any_reject = sec_reject | sec_reject_tag | sec_reject_replay;
  wire overflow   = cfg_valid && !wr_ready;

  reg done_q, err_q;
  always @(posedge clk or negedge resetn) begin
    if (!resetn) begin
      done_q <= 1'b0;
      err_q  <= 1'b0;
    end else begin
      if (cfg_start) begin done_q <= 1'b0; err_q <= 1'b0; end
      if (sec_done)                 done_q <= 1'b1;
      if (any_reject || overflow)   err_q  <= 1'b1;
    end
  end

  assign cfg_done  = done_q;
  assign cfg_error = err_q;
endmodule
