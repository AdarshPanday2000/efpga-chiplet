`timescale 1ns/1ps

module multi_tile_fabric_tb;

    reg clk = 0;
    reg rst = 1;
    reg cfg_we = 0;

    reg [1:0] cfg_tile = 0;
    reg [23:0] cfg_data = 0;
    reg [11:0] ext_inputs = 0;

    wire [3:0] tile_outputs;

    integer i;
    integer passed = 0;
    integer failed = 0;

    reg expected_t00;
    reg expected_t01;
    reg expected_t10;
    reg expected_t11;

    always #5 clk = ~clk;

    multi_tile_fabric dut (
        .clk(clk),
        .rst(rst),
        .cfg_we(cfg_we),
        .cfg_tile(cfg_tile),
        .cfg_data(cfg_data),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs)
    );

    // Configure one selected tile.
    task configure_tile;
        input [1:0] address;
        input [15:0] lut_config;
        begin
            @(negedge clk);
            cfg_tile = address;
            cfg_data = {8'hE4, lut_config};
            cfg_we = 1;

            @(negedge clk);
            cfg_we = 0;
            #1;
        end
    endtask

    initial begin

        $dumpfile("fabric/results/multi_tile_fabric_waveform.vcd");
        $dumpvars(0, multi_tile_fabric_tb);

        // Reset
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        // Configure all four tiles independently.
        $display("CONFIGURING FOUR TILES");

        configure_tile(2'b00, 16'hAAAA); // T00: A[0]
        configure_tile(2'b01, 16'h5555); // T01: NOT A[0]
        configure_tile(2'b10, 16'hAAAA); // T10: A[0]
        configure_tile(2'b11, 16'h6666); // T11: A[0] XOR A[1]


        // Verify that each tile received its own configuration.
        $display("");
        $display("CONFIGURATION MEMORY VERIFICATION");

        $display("T00 cfg_mem = %h", dut.u_tile00.cfg_mem);
        $display("T01 cfg_mem = %h", dut.u_tile01.cfg_mem);
        $display("T10 cfg_mem = %h", dut.u_tile10.cfg_mem);
        $display("T11 cfg_mem = %h", dut.u_tile11.cfg_mem);

        if (dut.u_tile00.cfg_mem === 24'hE4AAAA)
            $display("T00 CONFIG PASS");
        else
            $fatal(1, "T00 CONFIG FAIL");

        if (dut.u_tile01.cfg_mem === 24'hE45555)
            $display("T01 CONFIG PASS");
        else
            $fatal(1, "T01 CONFIG FAIL");

        if (dut.u_tile10.cfg_mem === 24'hE4AAAA)
            $display("T10 CONFIG PASS");
        else
            $fatal(1, "T10 CONFIG FAIL");

        if (dut.u_tile11.cfg_mem === 24'hE46666)
            $display("T11 CONFIG PASS");
        else
            $fatal(1, "T11 CONFIG FAIL");


        $display("All four tiles configured.");

        // Exhaustive external input verification.
        $display("TEST: 4096 EXTERNAL INPUT COMBINATIONS");

        for (i = 0; i < 4096; i = i + 1) begin

            @(negedge clk);
            ext_inputs = i[11:0];
            #1;

            expected_t00 = ext_inputs[0];
            expected_t01 = ~expected_t00;
            expected_t10 = expected_t00;
            expected_t11 = expected_t01 ^ expected_t10;

            if (tile_outputs === {
                expected_t11,
                expected_t10,
                expected_t01,
                expected_t00
            }) begin
                passed = passed + 1;
            end
            else begin
                failed = failed + 1;

                if (failed <= 10)
                    $display(
                        "FAIL input=%h got=%b expected=%b",
                        ext_inputs,
                        tile_outputs,
                        {
                            expected_t11,
                            expected_t10,
                            expected_t01,
                            expected_t00
                        }
                    );
            end

        end

        $display("------------------------------------");
        $display("MULTI TILE FABRIC TEST SUMMARY");
        $display("TOTAL  : %0d", passed + failed);
        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);
        $display("------------------------------------");

        if (failed == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TEST FAILED");

        $finish;

    end

endmodule
