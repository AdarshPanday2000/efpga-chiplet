`timescale 1ns/1ps

module lut4_tile (
    input wire clk,
    input wire rst,
    input wire cfg_we,
    input wire [15:0] cfg_data,
    input wire [3:0] lut_in,
    output wire lut_out
);

    reg [15:0] cfg_mem;

    always @(posedge clk) begin
        if (rst)
            cfg_mem <= 16'b0;
        else if (cfg_we)
            cfg_mem <= cfg_data;
    end

    lut4 u_lut (
        .in(lut_in),
        .cfg(cfg_mem),
        .out(lut_out)
    );

endmodule
