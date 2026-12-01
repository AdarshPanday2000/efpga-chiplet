`timescale 1ns/1ps
// Protocol adapter: SoC control registers (efpga_control_regs) -> secure_loader.
// secure_loader takes every in_strobe in its first PKT_WORDS words after reset
// (no backpressure) and ignores strobes afterwards, so the adapter counts words.
// done/reject are levels held by the loader until resetn. FIFO overflow and
// extra words (beyond PKT_WORDS) are latched into cfg_error until resetn.
// cfg_start and sec_busy are unused: a new packet needs a loader reset.
module chiplet_adapter #(
  parameter DEPTH_LOG2 = 3,
  parameter PKT_WORDS  = 4100   // secure_loader WORDS (4098) + 2 tag words
) (
  input  wire        clk,
  input  wire        resetn,
  input  wire        cfg_start,
  input  wire        cfg_valid,
  input  wire [31:0] cfg_data,
  output wire        cfg_done,
  output wire        cfg_error,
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
  reg  [15:0] sent;
  reg         err_q;

  wire can_send = (sent < PKT_WORDS);

  sync_fifo #(.W(32), .DEPTH_LOG2(DEPTH_LOG2)) u_fifo (
    .clk(clk), .rst_n(resetn),
    .wr_valid(cfg_valid), .wr_ready(wr_ready), .wr_data(cfg_data),
    .rd_valid(rd_valid), .rd_ready(1'b1), .rd_data(in_data),
    .level(level));

  assign in_strobe = rd_valid && can_send;

  wire extra    = rd_valid && !can_send;
  wire overflow = cfg_valid && !wr_ready;

  always @(posedge clk or negedge resetn) begin
    if (!resetn) begin
      sent  <= 16'd0;
      err_q <= 1'b0;
    end else begin
      if (in_strobe)          sent  <= sent + 1'b1;
      if (extra || overflow)  err_q <= 1'b1;
    end
  end

  assign cfg_done  = sec_done;
  assign cfg_error = err_q | sec_reject | sec_reject_tag | sec_reject_replay;
endmodule
