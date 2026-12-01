// Synchronous FIFO with valid/ready handshake on both sides.
// Push: wr_valid && wr_ready. Pop: rd_valid && rd_ready.
module sync_fifo #(
  parameter W = 32,
  parameter DEPTH_LOG2 = 3          // depth = 2**DEPTH_LOG2
) (
  input  wire         clk,
  input  wire         rst_n,
  input  wire         wr_valid,
  output wire         wr_ready,
  input  wire [W-1:0] wr_data,
  output wire         rd_valid,
  input  wire         rd_ready,
  output wire [W-1:0] rd_data,
  output wire [DEPTH_LOG2:0] level
);
  localparam DEPTH = 1 << DEPTH_LOG2;
  reg [W-1:0] mem [0:DEPTH-1];
  reg [DEPTH_LOG2:0] wptr, rptr;

  assign level    = wptr - rptr;
  assign wr_ready = (level != DEPTH);
  assign rd_valid = (level != 0);
  assign rd_data  = mem[rptr[DEPTH_LOG2-1:0]];

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wptr <= 0;
      rptr <= 0;
    end else begin
      if (wr_valid && wr_ready) begin
        mem[wptr[DEPTH_LOG2-1:0]] <= wr_data;
        wptr <= wptr + 1'b1;
      end
      if (rd_valid && rd_ready)
        rptr <= rptr + 1'b1;
    end
  end
endmodule
