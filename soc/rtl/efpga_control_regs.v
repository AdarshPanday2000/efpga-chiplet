`timescale 1ns/1ps

module efpga_control_regs (
    input wire clk,
    input wire resetn,

    input wire sel,
    input wire [31:0] addr,
    input wire [3:0] wstrb,
    input wire [31:0] wdata,
    output reg [31:0] rdata,

    input wire cfg_done,
    input wire cfg_error,

    output reg cfg_start,
    output reg [31:0] cfg_data,
    output reg cfg_valid
);

    always @(posedge clk) begin
        if (!resetn) begin
            cfg_start <= 1'b0;
            cfg_data  <= 32'b0;
            cfg_valid <= 1'b0;
        end else begin
            // Default: pulse outputs remain low
            cfg_start <= 1'b0;
            cfg_valid <= 1'b0;

            if (sel && (|wstrb)) begin
                case (addr[3:2])
                    2'b00: begin
                        if (wstrb[0])
                            cfg_start <= wdata[0];
                    end

                    2'b01: begin
                        if (wstrb[0]) cfg_data[7:0]   <= wdata[7:0];
                        if (wstrb[1]) cfg_data[15:8]  <= wdata[15:8];
                        if (wstrb[2]) cfg_data[23:16] <= wdata[23:16];
                        if (wstrb[3]) cfg_data[31:24] <= wdata[31:24];

                        cfg_valid <= 1'b1;
                    end

                    default: begin
                    end
                endcase
            end
        end
    end

    always @(*) begin
        rdata = 32'b0;

        if (sel) begin
            case (addr[3:2])
                2'b00: rdata = {31'b0, cfg_start};
                2'b01: rdata = cfg_data;
                2'b10: rdata = {30'b0, cfg_error, cfg_done};
                default: rdata = 32'b0;
            endcase
        end
    end

endmodule
