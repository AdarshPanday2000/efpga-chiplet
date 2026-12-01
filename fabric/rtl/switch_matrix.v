`timescale 1ns/1ps

// 4-input, 4-output configurable switch matrix
// Each output independently selects one of four inputs.
// 2 configuration bits per output.

module switch_matrix (
    input  wire [3:0] in,
    input  wire [7:0] cfg,
    output wire [3:0] out
);

    assign out[0] = in[cfg[1:0]];
    assign out[1] = in[cfg[3:2]];
    assign out[2] = in[cfg[5:4]];
    assign out[3] = in[cfg[7:6]];

endmodule
