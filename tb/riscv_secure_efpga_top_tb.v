`timescale 1ns/1ps

module riscv_secure_efpga_top_tb;

    reg clk = 0;
    reg resetn = 0;
    reg por_n = 0;
    reg [11:0] ext_inputs = 12'h000;

    wire [3:0] tile_outputs;
    wire trap;
    wire cfg_done;
    wire cfg_error;
    wire secure_busy;
    wire secure_reject;
    wire [2:0] secure_status;

    integer cycles;
    integer failed = 0;

    always #5 clk = ~clk;

    riscv_secure_efpga_top #(
        .MEM_WORDS(1024),
        .INIT_FILE("soc/programs/efpga_test.hex"),
        .FIFO_DEPTH_LOG2(3),
        .PACKET_WORDS(8)
    ) dut (
        .clk(clk),
        .resetn(resetn),
        .por_n(por_n),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs),
        .trap(trap),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .secure_busy(secure_busy),
        .secure_reject(secure_reject),
        .secure_status(secure_status)
    );

    initial begin
        $display("--------------------------------------------");
        $display(" RISC-V TO SECURE eFPGA END-TO-END TEST");
        $display("--------------------------------------------");

        repeat (5) @(negedge clk);
        por_n = 1;
        resetn = 1;

        $display("INFO: CPU released from reset.");

        cycles = 0;

        while (cycles < 100000 &&
               !cfg_done && !cfg_error && !trap) begin
            @(posedge clk);
            cycles = cycles + 1;
        end

        #2;

        if (trap) begin
            $display("FAIL: RISC-V CPU trapped.");
            failed = 1;
        end
        else if (cfg_error || secure_reject) begin
            $display("FAIL: Secure packet rejected.");
            $display("cfg_error=%b secure_reject=%b status=%b",
                     cfg_error, secure_reject, secure_status);
            failed = 1;
        end
        else if (!cfg_done) begin
            $display("FAIL: Timeout waiting for configuration.");
            $display("status=%b busy=%b", secure_status, secure_busy);
            failed = 1;
        end
        else begin
            $display("PASS: CPU completed secure configuration.");
        end

        if (!failed) begin
            if (dut.u_secure.fabric.u_tile00.cfg_mem !== 24'hE4AAAA ||
                dut.u_secure.fabric.u_tile01.cfg_mem !== 24'hE45555 ||
                dut.u_secure.fabric.u_tile10.cfg_mem !== 24'hE4AAAA ||
                dut.u_secure.fabric.u_tile11.cfg_mem !== 24'hE46666) begin

                $display("FAIL: Tile configuration mismatch.");
                $display("T00=%h T01=%h T10=%h T11=%h",
                    dut.u_secure.fabric.u_tile00.cfg_mem,
                    dut.u_secure.fabric.u_tile01.cfg_mem,
                    dut.u_secure.fabric.u_tile10.cfg_mem,
                    dut.u_secure.fabric.u_tile11.cfg_mem);
                failed = 1;
            end
            else begin
                $display("PASS: All four tile memories match.");
                $display("T00=%h T01=%h T10=%h T11=%h",
                    dut.u_secure.fabric.u_tile00.cfg_mem,
                    dut.u_secure.fabric.u_tile01.cfg_mem,
                    dut.u_secure.fabric.u_tile10.cfg_mem,
                    dut.u_secure.fabric.u_tile11.cfg_mem);
            end
        end

        if (!failed)
            $display("END-TO-END TEST: ALL TESTS PASSED");
        else
            $display("END-TO-END TEST: FAILED");

        $display("Cycles=%0d CPU_trap=%b cfg_done=%b cfg_error=%b",
                 cycles, trap, cfg_done, cfg_error);

        $finish;
    end

    initial begin
        #2000000;
        $display("FAIL: Global simulation timeout.");
        $finish;
    end

endmodule
