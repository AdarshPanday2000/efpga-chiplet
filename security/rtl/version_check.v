`timescale 1ns/1ps
`default_nettype none

module version_check (
    input  wire        clk,
    input  wire        por_n,
    input  wire        resetn,
    input  wire        check,
    input  wire [31:0] version,
    input  wire        commit,
    input  wire        cancel,
    output reg         accept,
    output reg         replay,
    output reg  [31:0] last_version,
    output reg         candidate_valid
);

    reg [31:0] candidate_version;

    always @(posedge clk) begin
        if (!por_n) begin
            last_version    <= 32'd0;
            candidate_version <= 32'd0;
            candidate_valid <= 1'b0;
            accept          <= 1'b0;
            replay          <= 1'b0;
        end else begin
            accept <= 1'b0;
            replay <= 1'b0;

            // Operational reset/cancel discards only the pending candidate.
            // Previously committed version remains protected.
            if (!resetn || cancel) begin
                candidate_valid <= 1'b0;
            end else if (commit) begin
                if (candidate_valid) begin
                    last_version <= candidate_version;
                    candidate_valid <= 1'b0;
                end
            end else if (check) begin
                if (!candidate_valid && version > last_version) begin
                    candidate_version <= version;
                    candidate_valid <= 1'b1;
                    accept <= 1'b1;
                end else begin
                    replay <= 1'b1;
                end
            end
        end
    end

endmodule

`resetall
