`timescale 1ns/1ps

// Synchronous SoC-to-eFPGA configuration protocol adapter.
//
// cfg_data format:
// [31:26] : Reserved, must be zero
// [25:24] : Destination tile ID
// [23:0]  : Tile configuration payload
//
// Protocol:
// 1. cfg_start arms the adapter.
// 2. cfg_valid presents one configuration word.
// 3. A valid word generates one cfg_we pulse to the fabric.
// 4. cfg_done or cfg_error reports the result.

module soc_fabric_adapter (
    input  wire        clk,
    input  wire        rst,

    input  wire        cfg_start,
    input  wire [31:0] cfg_data,
    input  wire        cfg_valid,

    output reg         cfg_done,
    output reg         cfg_error,

    output wire        fabric_cfg_we,
    output wire [1:0]  fabric_cfg_tile,
    output wire [23:0] fabric_cfg_data
);

    reg armed;

    assign fabric_cfg_we =
        (!rst) && cfg_valid && armed &&
        (cfg_data[31:26] == 6'b000000);

    assign fabric_cfg_tile = cfg_data[25:24];
    assign fabric_cfg_data = cfg_data[23:0];

    always @(posedge clk) begin
        if (rst) begin
            armed    <= 1'b0;
            cfg_done <= 1'b0;
            cfg_error <= 1'b0;
        end else begin
            cfg_done  <= 1'b0;
            cfg_error <= 1'b0;

            if (cfg_start)
                armed <= 1'b1;

            if (cfg_valid) begin
                if (!armed) begin
                    cfg_error <= 1'b1;
                end else if (cfg_data[31:26] != 6'b000000) begin
                    cfg_error <= 1'b1;
                end else begin
                    cfg_done <= 1'b1;
                end

                armed <= 1'b0;
            end
        end
    end

endmodule
