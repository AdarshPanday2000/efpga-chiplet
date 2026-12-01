`timescale 1ns/1ps

module soc_memory #(
    parameter integer MEM_WORDS = 1024,
    parameter INIT_FILE = ""
)(
    input wire clk,
    input wire mem_valid,
    input wire [31:0] mem_addr,
    input wire [31:0] mem_wdata,
    input wire [3:0] mem_wstrb,
    output wire mem_ready,
    output wire [31:0] mem_rdata
);

    reg [31:0] mem [0:MEM_WORDS-1];
    integer i;

    wire [29:0] word_addr = mem_addr[31:2];
    wire addr_valid = (word_addr < MEM_WORDS);

    initial begin
        for (i = 0; i < MEM_WORDS; i = i + 1)
            mem[i] = 32'h00000013; // RISC-V NOP

        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem, 0, 6);
    end

    assign mem_ready = mem_valid && addr_valid;
    assign mem_rdata = addr_valid ? mem[word_addr] : 32'b0;

    always @(posedge clk) begin
        if (mem_valid && mem_ready && (|mem_wstrb)) begin
            if (mem_wstrb[0])
                mem[word_addr][7:0] <= mem_wdata[7:0];

            if (mem_wstrb[1])
                mem[word_addr][15:8] <= mem_wdata[15:8];

            if (mem_wstrb[2])
                mem[word_addr][23:16] <= mem_wdata[23:16];

            if (mem_wstrb[3])
                mem[word_addr][31:24] <= mem_wdata[31:24];
        end
    end

endmodule
