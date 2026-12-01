`timescale 1ns/1ps

module efpga_chiplet_top_tb;

    reg clk = 0;
    reg resetn = 0;
    reg [11:0] ext_inputs = 12'h000;

    wire [3:0] tile_outputs;
    wire trap;
    wire cfg_done;
    wire cfg_error;

    integer passed = 0;

    always #5 clk = ~clk;

    efpga_chiplet_top #(
        .MEM_WORDS(1024),
        .INIT_FILE("soc/programs/efpga_test.hex")
    ) dut (
        .clk(clk),
        .resetn(resetn),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs),
        .trap(trap),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error)
    );

    initial begin
        $dumpfile("interface/results/efpga_chiplet_top.vcd");
        $dumpvars(0, efpga_chiplet_top_tb);

        $display("==========================================");
        $display(" RISC-V SOC TO eFPGA CHIPLET TEST");
        $display("==========================================");

        #30;
        resetn = 1;

        // Wait for the actual CPU-driven configuration transaction.
        wait (cfg_done === 1'b1);
        #1;

        if (cfg_error !== 1'b0)
            $fatal(1, "FAIL: Adapter reported configuration error");

        $display("PASS: Configuration transaction completed");

        if (dut.u_fabric.u_tile10.cfg_mem !== 24'h345678)
            $fatal(1, "FAIL: Tile 10 config mismatch: %h",
                   dut.u_fabric.u_tile10.cfg_mem);

        $display("PASS: Tile 10 configured with 24'h345678");
        passed = passed + 1;

        if (dut.u_fabric.u_tile00.cfg_mem !== 24'h000000)
            $fatal(1, "FAIL: Tile 00 unexpectedly modified");

        if (dut.u_fabric.u_tile01.cfg_mem !== 24'h000000)
            $fatal(1, "FAIL: Tile 01 unexpectedly modified");

        if (dut.u_fabric.u_tile11.cfg_mem !== 24'h000000)
            $fatal(1, "FAIL: Tile 11 unexpectedly modified");

        $display("PASS: Other three tiles remain unconfigured");
        passed = passed + 1;

        if (trap !== 1'b0)
            $fatal(1, "FAIL: RISC-V CPU entered trap state");

        $display("PASS: RISC-V CPU did not enter trap");
        passed = passed + 1;

        $display("------------------------------------------");
        $display("END-TO-END TESTS PASSED: %0d", passed);
        $display("END-TO-END TESTS FAILED: 0");
        $display("RESULT: CHIPLET INTEGRATION PASSED");
        $display("------------------------------------------");

        #20;
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "FAIL: End-to-end simulation timeout");
    end

endmodule
