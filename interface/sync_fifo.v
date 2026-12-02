`timescale 1ns/1ps
`default_nettype none

// Synchronous FIFO with valid/ready handshake.
// clear synchronously discards all queued entries.
module sync_fifo #(
    parameter integer W = 32,
    parameter integer DEPTH_LOG2 = 3
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  clear,

    input  wire                  wr_valid,
    output wire                  wr_ready,
    input  wire [W-1:0]          wr_data,

    output wire                  rd_valid,
    input  wire                  rd_ready,
    output wire [W-1:0]          rd_data,

    output wire [DEPTH_LOG2:0]   level
);

    localparam integer DEPTH = (1 << DEPTH_LOG2);

    reg [W-1:0] mem [0:DEPTH-1];
    reg [DEPTH_LOG2:0] wptr, rptr;

    assign level    = wptr - rptr;
    assign wr_ready = !clear && (level != DEPTH);
    assign rd_valid = !clear && (level != 0);
    assign rd_data  = mem[rptr[DEPTH_LOG2-1:0]];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wptr <= 0;
            rptr <= 0;
        end else if (clear) begin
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

`resetall
