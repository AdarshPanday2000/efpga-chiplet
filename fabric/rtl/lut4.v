`timescale 1ns/1ps

// 4-input Look-Up Table
// cfg[0] to cfg[15] store the programmable truth table.

module lut4 (
    input  wire [3:0]  in,
    input  wire [15:0] cfg,
    output wire        out
);

    assign out = cfg[in];

endmodule
