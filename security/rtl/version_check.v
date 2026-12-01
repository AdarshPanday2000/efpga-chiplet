`timescale 1ns / 1ps
`default_nettype none   // catch misspelled signal names

// Replay check: accept a bitstream only if its version
// is NEWER than the last accepted one.
module version_check (
    input  wire        clk,      // clock
    input  wire        por_n,    // power-on reset (0 = reset)
    input  wire        check,    // 1 for one cycle: "check this version"
    input  wire [31:0] version,  // version of the new bitstream
    output reg         accept,   // pulses 1 if the version is newer
    output reg         replay    // pulses 1 if it is same or older
);

    // Memory of the last accepted version
    reg [31:0] last_version;

    // Everything happens on the rising edge of the clock
    always @(posedge clk) begin
        if (!por_n) begin
            // Power-on reset: start from version 0
            last_version <= 32'd0;
            accept       <= 1'b0;
            replay       <= 1'b0;
        end else begin
            // Outputs are 0 by default, so they last only one cycle
            accept <= 1'b0;
            replay <= 1'b0;

            if (check) begin
                if (version > last_version) begin
                    accept       <= 1'b1;     // newer: allow it
                    last_version <= version;  // remember it
                end else begin
                    replay <= 1'b1;           // same or older: block it
                end
            end
        end
    end

endmodule

`resetall
