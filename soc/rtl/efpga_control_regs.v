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
    output wire [31:0] cfg_data,
    output wire cfg_valid
);
    reg [31:0] cfg_data_reg;

    // Data is presented during the same cycle as the accepted bus write.
    assign cfg_data = wdata;
    assign cfg_valid = resetn && sel && (|wstrb) &&
                       (addr[3:2] == 2'b01);

    always @(posedge clk) begin
        if (!resetn) begin
            cfg_start <= 1'b0;
            cfg_data_reg <= 32'b0;
        end else begin
            cfg_start <= 1'b0;
            if (sel && (|wstrb)) begin
                case (addr[3:2])
                    2'b00: if (wstrb[0] && wdata[0])
                               cfg_start <= 1'b1;
                    2'b01: begin
                        if (wstrb[0]) cfg_data_reg[7:0] <= wdata[7:0];
                        if (wstrb[1]) cfg_data_reg[15:8] <= wdata[15:8];
                        if (wstrb[2]) cfg_data_reg[23:16] <= wdata[23:16];
                        if (wstrb[3]) cfg_data_reg[31:24] <= wdata[31:24];
                    end
                    default: ;
                endcase
            end
        end
    end

    always @* begin
        rdata = 32'b0;
        if (sel) begin
            case (addr[3:2])
                2'b00: rdata = {31'b0, cfg_start};
                2'b01: rdata = cfg_data_reg;
                2'b10: rdata = {30'b0, cfg_error, cfg_done};
                default: rdata = 32'b0;
            endcase
        end
    end
endmodule
