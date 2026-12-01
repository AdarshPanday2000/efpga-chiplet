`timescale 1ns/1ps

module riscv_soc_top #(
    parameter integer MEM_WORDS = 1024,
    parameter INIT_FILE = ""
)(
    input wire clk,
    input wire resetn,

    input wire cfg_done,
    input wire cfg_error,
    input wire cfg_ready,

    output wire cfg_start,
    output wire [31:0] cfg_data,
    output wire cfg_valid,

    output wire trap
);

    // PicoRV32 memory interface
    wire mem_valid;
    wire mem_instr;
    wire mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    wire [31:0] mem_rdata;

    // Address decoding
    wire ram_sel = (mem_addr < 32'h00001000);

    wire cfg_sel =
        (mem_addr >= 32'h10000000) &&
        (mem_addr <= 32'h10000008);

    // RAM interface
    wire ram_valid;
    wire ram_ready;
    wire [31:0] ram_rdata;

    assign ram_valid = mem_valid && ram_sel;

    soc_memory #(
        .MEM_WORDS(MEM_WORDS),
        .INIT_FILE(INIT_FILE)
    ) memory (
        .clk(clk),
        .mem_valid(ram_valid),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_ready(ram_ready),
        .mem_rdata(ram_rdata)
    );

    // eFPGA control register interface
    wire [31:0] cfg_rdata;
    wire cfg_data_write = cfg_sel && (mem_addr[3:2] == 2'b01) && (|mem_wstrb);

    efpga_control_regs control_regs (
        .clk(clk),
        .resetn(resetn),
        .sel(mem_valid && cfg_sel && (!cfg_data_write || cfg_ready)),
        .addr(mem_addr),
        .wstrb(mem_wstrb),
        .wdata(mem_wdata),
        .rdata(cfg_rdata),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .cfg_start(cfg_start),
        .cfg_data(cfg_data),
        .cfg_valid(cfg_valid)
    );

    // Read-data and ready response multiplexer
    assign mem_rdata =
        ram_sel ? ram_rdata :
        cfg_sel ? cfg_rdata :
        32'b0;

    // Unmapped addresses return zero for this initial prototype

    assign mem_ready =
        !mem_valid ? 1'b0 :
        ram_sel ? ram_ready :
        cfg_data_write ? cfg_ready :
        1'b1;

    // PicoRV32 processor
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(0),
        .COMPRESSED_ISA(0),
        .ENABLE_MUL(0),
        .ENABLE_DIV(0),
        .ENABLE_IRQ(0),
        .PROGADDR_RESET(32'h00000000),
        .STACKADDR(32'h00001000)
    ) cpu (
        .clk(clk),
        .resetn(resetn),
        .trap(trap),

        .mem_valid(mem_valid),
        .mem_instr(mem_instr),
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),

        .pcpi_wr(1'b0),
        .pcpi_rd(32'b0),
        .pcpi_wait(1'b0),
        .pcpi_ready(1'b0),
        .irq(32'b0)
    );

endmodule
