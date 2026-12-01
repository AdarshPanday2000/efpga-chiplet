`timescale 1ns/1ps

// 2x2 feed-forward configurable FPGA fabric
//
// Tile arrangement:
//
//       T00
//      /   \
//    T01   T10
//      \   /
//       T11
//
// Configuration:
// cfg_tile = 00 : Tile 00
// cfg_tile = 01 : Tile 01
// cfg_tile = 10 : Tile 10
// cfg_tile = 11 : Tile 11
//
// Each tile receives 24 configuration bits.
// 12 external inputs and 4 internal connections.

module multi_tile_fabric (
    input  wire        clk,
    input  wire        rst,

    input  wire        cfg_we,
    input  wire [1:0]  cfg_tile,
    input  wire [23:0] cfg_data,

    input  wire [11:0] ext_inputs,

    output wire [3:0]  tile_outputs
);

    wire [3:0] t00_in;
    wire [3:0] t01_in;
    wire [3:0] t10_in;
    wire [3:0] t11_in;

    wire [3:0] tile_cfg_we;

    // Configuration decoder
    assign tile_cfg_we[0] = cfg_we && (cfg_tile == 2'b00);
    assign tile_cfg_we[1] = cfg_we && (cfg_tile == 2'b01);
    assign tile_cfg_we[2] = cfg_we && (cfg_tile == 2'b10);
    assign tile_cfg_we[3] = cfg_we && (cfg_tile == 2'b11);

    // External and internal signal routing

    // Tile 00: Four external inputs
    assign t00_in = ext_inputs[3:0];

    // Tile 01: One internal + three external inputs
    assign t01_in = {
        ext_inputs[6:4],
        tile_outputs[0]
    };

    // Tile 10: One internal + three external inputs
    assign t10_in = {
        ext_inputs[9:7],
        tile_outputs[0]
    };

    // Tile 11: Two internal + two external inputs
    assign t11_in = {
        ext_inputs[11:10],
        tile_outputs[2],
        tile_outputs[1]
    };

    // Tile 00
    configurable_tile u_tile00 (
        .clk(clk),
        .rst(rst),
        .cfg_we(tile_cfg_we[0]),
        .cfg_data(cfg_data),
        .tile_in(t00_in),
        .route_out(),
        .lut_out(tile_outputs[0])
    );

    // Tile 01
    configurable_tile u_tile01 (
        .clk(clk),
        .rst(rst),
        .cfg_we(tile_cfg_we[1]),
        .cfg_data(cfg_data),
        .tile_in(t01_in),
        .route_out(),
        .lut_out(tile_outputs[1])
    );

    // Tile 10
    configurable_tile u_tile10 (
        .clk(clk),
        .rst(rst),
        .cfg_we(tile_cfg_we[2]),
        .cfg_data(cfg_data),
        .tile_in(t10_in),
        .route_out(),
        .lut_out(tile_outputs[2])
    );

    // Tile 11
    configurable_tile u_tile11 (
        .clk(clk),
        .rst(rst),
        .cfg_we(tile_cfg_we[3]),
        .cfg_data(cfg_data),
        .tile_in(t11_in),
        .route_out(),
        .lut_out(tile_outputs[3])
    );

endmodule
