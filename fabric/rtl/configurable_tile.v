`timescale 1ns/1ps

// Integrated configurable tile:
// 4x4 switch matrix -> 4-input LUT
// Configuration layout:
// cfg_data[15:0]  = LUT truth table
// cfg_data[23:16] = switch matrix configuration

module configurable_tile (
    input  wire        clk,
    input  wire        rst,
    input  wire        cfg_we,
    input  wire [23:0] cfg_data,
    input  wire [3:0]  tile_in,
    output wire [3:0]  route_out,
    output wire        lut_out
);

    reg [23:0] cfg_mem;

    always @(posedge clk) begin
        if (rst)
            cfg_mem <= 24'b0;
        else if (cfg_we)
            cfg_mem <= cfg_data;
    end

    switch_matrix u_switch_matrix (
        .in  (tile_in),
        .cfg (cfg_mem[23:16]),
        .out (route_out)
    );

    lut4 u_lut (
        .in  (route_out),
        .cfg (cfg_mem[15:0]),
        .out (lut_out)
    );

endmodule
