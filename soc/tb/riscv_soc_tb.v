`timescale 1ns/1ps

module riscv_soc_tb;

    reg clk = 0;
    reg resetn = 0;

    reg cfg_done = 0;
    reg cfg_error = 0;

    wire cfg_start;
    wire [31:0] cfg_data;
    wire cfg_valid;
    wire trap;

    integer start_seen = 0;
    integer data_seen = 0;

    always #5 clk = ~clk;

    riscv_soc_top #(
        .MEM_WORDS(1024),
        .INIT_FILE("soc/programs/efpga_test.hex")
    ) dut (
        .clk(clk),
        .resetn(resetn),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .cfg_start(cfg_start),
        .cfg_data(cfg_data),
        .cfg_valid(cfg_valid),
        .trap(trap)
    );

    always @(posedge clk) begin
        if (resetn) begin

            if (cfg_start) begin
                start_seen <= 1;
                $display("PASS: CFG_START detected at time %0t", $time);
            end

            if (cfg_valid) begin
                if (cfg_data !== 32'h12345678)
                    $fatal(1, "FAIL: Wrong configuration data: %h", cfg_data);

                data_seen <= 1;
                $display("PASS: CFG_DATA = %h at time %0t",
                         cfg_data, $time);
            end

            if (trap)
                $fatal(1, "FAIL: CPU entered trap state");
        end
    end

    initial begin
        $dumpfile("soc/results/riscv_soc.vcd");
        $dumpvars(0, riscv_soc_tb);

        $display("Starting RISC-V SoC simulation...");

        #30;
        resetn = 1;

        wait(start_seen && data_seen);

        $display("--------------------------------");
        $display("ALL RISC-V SoC TESTS PASSED");
        $display("--------------------------------");

        #20;
        $finish;
    end

    initial begin
        #5000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
