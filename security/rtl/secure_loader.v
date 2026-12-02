`timescale 1ns / 1ps
`default_nettype none
// Input stream: [version][0][4096 bitstream words][tag hi][tag lo]
// WORDS = words covered by the tag (version + zero + data = 4098).
// Order of checks: tag first, then version (replay). Release only if both pass.
module secure_loader #(
    parameter integer WORDS = 4098,
    parameter [127:0] KEY   = 128'h0f0e0d0c0b0a09080706050403020100,
    parameter integer STRICT_TILE_FORMAT = 0
) (
    input  wire        clk,
    input  wire        resetn,
    input  wire        packet_start,
    input  wire        in_strobe,
    input  wire [31:0] in_data,
    output wire        in_ready,
    output reg  [31:0] cfg_data,
    output reg         cfg_strobe,
    // version_check interface
    output reg         vc_check,
    output reg         vc_commit,
    output reg         vc_cancel,
    output wire [31:0] vc_version,
    input  wire        vc_accept,
    input  wire        vc_replay,
    // status
    output wire        busy,
    output wire        done,
    output wire        reject,
    output wire        reject_tag,
    output wire        reject_replay,
    output wire        reject_format,
    output wire [2:0]  status
);
    localparam integer NBLK = WORDS / 2;
    localparam [7:0]   LENBYTE = (WORDS * 4) % 256;
    localparam [63:0]  LENB = {LENBYTE, 56'd0};
    localparam [63:0]  K0 = KEY[63:0], K1 = KEY[127:64];

    localparam [2:0] ST_IDLE=0, ST_BUSY=1, ST_OK=2,
                     ST_TAGFAIL=3, ST_REPLAY=4, ST_FORMAT=5;

    localparam [4:0] S_RX=0, S_TAG=1, S_LOAD=2, S_R1=3, S_R2=4,
                     S_FIN=5, S_F=6, S_CMP=7, S_VW1=8, S_VW2=9,
                     S_REL=10, S_DONE=11, S_REJT=12, S_REJR=13,
                     S_COMMIT=14, S_CWAIT=15, S_REJF=16;

    reg [4:0]  state;
    reg [31:0] mem [0:WORDS-1];
    reg [15:0] idx;
    reg [2:0]  cnt;
    reg [63:0] v0, v1, v2, v3, tag;
    reg [255:0] tmp;

    assign in_ready      = (state == S_RX) || (state == S_TAG);
    assign done          = (state == S_DONE);
    assign reject_tag    = (state == S_REJT);
    assign reject_replay = (state == S_REJR);
    assign reject_format = (state == S_REJF);
    assign reject        = reject_tag | reject_replay | reject_format;
    assign busy          = (status == ST_BUSY);
    assign vc_version    = mem[0];
    assign status        = done          ? ST_OK     :
                           reject_tag    ? ST_TAGFAIL :
                           reject_replay ? ST_REPLAY  :
                           reject_format ? ST_FORMAT  :
                           (state == S_RX && idx == 0) ? ST_IDLE : ST_BUSY;

    function [31:0] bswap(input [31:0] w);
        bswap = {w[7:0], w[15:8], w[23:16], w[31:24]};
    endfunction

    function [255:0] sipround(input [255:0] s);
        reg [63:0] a, b, c, d;
        begin
            a = s[255:192]; b = s[191:128]; c = s[127:64]; d = s[63:0];
            a = a + b; b = {b[50:0], b[63:51]}; b = b ^ a; a = {a[31:0], a[63:32]};
            c = c + d; d = {d[47:0], d[63:48]}; d = d ^ c;
            a = a + d; d = {d[42:0], d[63:43]}; d = d ^ a;
            c = c + b; b = {b[46:0], b[63:47]}; b = b ^ c; c = {c[31:0], c[63:32]};
            sipround = {a, b, c, d};
        end
    endfunction

    wire [63:0] m_mem = {bswap(mem[{idx[14:0], 1'b1}]), bswap(mem[{idx[14:0], 1'b0}])};
    wire [63:0] m     = (idx == NBLK) ? LENB : m_mem;

    wire tile_cfg_valid =
        (WORDS == 6) &&
        (mem[1] == 32'd0) &&
        (mem[2][31:26] == 6'b0) && (mem[2][25:24] == 2'b00) &&
        (mem[3][31:26] == 6'b0) && (mem[3][25:24] == 2'b01) &&
        (mem[4][31:26] == 6'b0) && (mem[4][25:24] == 2'b10) &&
        (mem[5][31:26] == 6'b0) && (mem[5][25:24] == 2'b11);


    always @(posedge clk) begin
        if (!resetn) begin
            state <= S_RX; idx <= 0; cnt <= 0; cfg_strobe <= 1'b0; cfg_data <= 32'b0;
            vc_check <= 1'b0;
            vc_commit <= 1'b0;
            vc_cancel <= 1'b0;
            v0 <= 0; v1 <= 0; v2 <= 0; v3 <= 0; tag <= 0;
        end else if (packet_start) begin
            state <= S_RX;
            idx <= 0;
            cnt <= 0;
            cfg_strobe <= 1'b0;
            cfg_data <= 0;
            vc_check <= 1'b0;
            vc_commit <= 1'b0;
            vc_cancel <= 1'b1;
            v0 <= 0; v1 <= 0; v2 <= 0; v3 <= 0; tag <= 0;
        end else begin
            cfg_strobe <= 1'b0;
            vc_commit <= 1'b0;
            vc_cancel <= 1'b0;
            case (state)
                S_RX: if (in_strobe && in_ready) begin
                    mem[idx[14:0]] <= in_data;
                    if (idx == WORDS - 1) begin idx <= 0; state <= S_TAG; end
                    else idx <= idx + 1;
                end
                S_TAG: if (in_strobe && in_ready) begin
                    if (idx == 0) begin tag[63:32] <= in_data; idx <= 1; end
                    else begin
                        tag[31:0] <= in_data; idx <= 0; state <= S_LOAD;
                        v0 <= K0 ^ 64'h736f6d6570736575; v1 <= K1 ^ 64'h646f72616e646f6d;
                        v2 <= K0 ^ 64'h6c7967656e657261; v3 <= K1 ^ 64'h7465646279746573;
                    end
                end
                S_LOAD: begin v3 <= v3 ^ m; state <= S_R1; end
                S_R1: begin
                    tmp = sipround({v0, v1, v2, v3});
                    {v0, v1, v2, v3} <= tmp; state <= S_R2;
                end
                S_R2: begin
                    tmp = sipround({v0, v1, v2, v3});
                    {v0, v1, v2, v3} <= {tmp[255:192] ^ m, tmp[191:0]};
                    if (idx == NBLK) state <= S_FIN;
                    else begin idx <= idx + 1; state <= S_LOAD; end
                end
                S_FIN: begin v2 <= v2 ^ 64'hff; cnt <= 0; state <= S_F; end
                S_F: begin
                    tmp = sipround({v0, v1, v2, v3});
                    {v0, v1, v2, v3} <= tmp;
                    cnt <= cnt + 1;
                    if (cnt == 3) state <= S_CMP;
                end
                S_CMP: begin
                    if ((v0 ^ v1 ^ v2 ^ v3) == tag) begin vc_check <= 1'b1; state <= S_VW1; end
                    else state <= S_REJT;
                end
                S_VW1: begin vc_check <= 1'b0; state <= S_VW2; end
                S_VW2: begin
                    if (STRICT_TILE_FORMAT && !tile_cfg_valid) begin
                        vc_cancel <= 1'b1;
                        state <= S_REJF;
                    end
                    else if (vc_accept) begin
                        idx <= 2;
                        cnt <= 0;
                        state <= S_REL;
                    end
                    else state <= S_REJR;
                end
                S_REL: begin
                    case (cnt)
                        0: begin cfg_data <= mem[idx[14:0]]; cnt <= 1; end
                        1: cnt <= 2;
                        2: begin cfg_strobe <= 1'b1; cnt <= 3; end
                        3: cnt <= 4;
                        default: begin
                            cnt <= 0;
                            if (idx == WORDS - 1) state <= S_COMMIT;
                            else idx <= idx + 1;
                        end
                    endcase
                end
                S_COMMIT: begin
                    vc_commit <= 1'b1;
                    state <= S_CWAIT;
                end
                S_CWAIT: state <= S_DONE;

                default: ;
            endcase
        end
    end
endmodule
`resetall
