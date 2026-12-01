`timescale 1ns/1ps

module soc_memory_tb;

    reg clk = 0;
    reg mem_valid = 0;
    reg [31:0] mem_addr = 0;
    reg [31:0] mem_wdata = 0;
    reg [3:0] mem_wstrb = 0;
    wire mem_ready;
    wire [31:0] mem_rdata;

    integer passed = 0;

    always #5 clk = ~clk;

    soc_memory #(
        .MEM_WORDS(16),
        .INIT_FILE("")
    ) dut (
        .clk(clk),
        .mem_valid(mem_valid),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_ready(mem_ready),
        .mem_rdata(mem_rdata)
    );

    task write_word;
        input [31:0] address;
        input [31:0] data;
        input [3:0] strobe;
        begin
            @(negedge clk);
            mem_valid = 1;
            mem_addr = address;
            mem_wdata = data;
            mem_wstrb = strobe;
            @(posedge clk);
            #1;
            @(negedge clk);
            mem_valid = 0;
            mem_wstrb = 0;
        end
    endtask

    task check_read;
        input [31:0] address;
        input [31:0] expected;
        begin
            @(negedge clk);
            mem_valid = 1;
            mem_addr = address;
            mem_wstrb = 0;
            #1;
            if (mem_ready !== 1'b1 || mem_rdata !== expected)
                $fatal(1, "FAIL: Read %h expected %h got %h",
                       address, expected, mem_rdata);
            passed = passed + 1;
            $display("PASS: Read address=%h data=%h", address, mem_rdata);
            @(negedge clk);
            mem_valid = 0;
        end
    endtask

    initial begin
        $dumpfile("soc/results/soc_memory.vcd");
        $dumpvars(0, soc_memory_tb);
        $display("Starting memory tests");

        write_word(32'h00000000, 32'h12345678, 4'b1111);
        check_read(32'h00000000, 32'h12345678);

        // Byte lane 0 update only
        write_word(32'h00000000, 32'h000000AA, 4'b0001);
        check_read(32'h00000000, 32'h123456AA);

        // Byte lane 2 update only
        write_word(32'h00000000, 32'h00BB0000, 4'b0100);
        check_read(32'h00000000, 32'h12BB56AA);

        // Another word
        write_word(32'h00000004, 32'hDEADBEEF, 4'b1111);
        check_read(32'h00000004, 32'hDEADBEEF);

        // Invalid address: word index 16 is outside 16-word memory
        @(negedge clk);
        mem_valid = 1;
        mem_addr = 32'h00000040;
        mem_wstrb = 0;
        #1;
        if (mem_ready !== 1'b0)
            $fatal(1, "FAIL: Invalid address was accepted");
        passed = passed + 1;
        $display("PASS: Invalid address rejected");

        @(negedge clk);
        mem_valid = 0;

        $display("MEMORY TESTS PASSED: %0d", passed);
        $finish;
    end

    initial begin
        #2000;
        $fatal(1, "FAIL: Memory test timeout");
    end

endmodule
