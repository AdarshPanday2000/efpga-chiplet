`timescale 1ns/1ps
`default_nettype none

// Handshake-aware stand-in for secure_loader.
module sec_mock #(
    parameter integer PKT = 16,
    parameter integer BUSY_CYC = 10
) (
    input  wire        clk,
    input  wire        resetn,
    input  wire        packet_start,
    input  wire        in_strobe,
    input  wire [31:0] in_data,
    output wire        in_ready,
    input  wire        fail,
    output wire        busy,
    output wire        done,
    output wire        reject,
    output wire        reject_tag,
    output wire        reject_replay
);

    localparam RX = 0, BUSY = 1, DONE = 2, REJ = 3;

    reg [1:0] st;
    integer cnt, bc;

    assign in_ready      = (st == RX);
    assign busy          = (st == BUSY);
    assign done          = (st == DONE);
    assign reject_replay = (st == REJ);
    assign reject_tag    = 1'b0;
    assign reject        = reject_tag | reject_replay;

    always @(posedge clk) begin
        if (!resetn || packet_start) begin
            st <= RX;
            cnt <= 0;
            bc <= 0;
        end else begin
            case (st)
                RX: if (in_strobe && in_ready) begin
                    if (cnt == PKT-1) begin
                        cnt <= 0;
                        bc <= 0;
                        st <= BUSY;
                    end else begin
                        cnt <= cnt + 1;
                    end
                end

                BUSY: begin
                    bc <= bc + 1;
                    if (bc == BUSY_CYC-1)
                        st <= fail ? REJ : DONE;
                end

                default: ;
            endcase
        end
    end

endmodule

`resetall
