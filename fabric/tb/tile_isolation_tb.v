`timescale 1ns/1ps

module tile_isolation_tb;

    reg clk = 0;
    reg rst = 1;
    reg cfg_we = 0;

    reg [1:0] cfg_tile = 0;
    reg [23:0] cfg_data = 0;
    reg [11:0] ext_inputs = 0;

    wire [3:0] tile_outputs;

    integer passed = 0;
    integer failed = 0;
    integer i;

    multi_tile_fabric dut (
        .clk(clk),
        .rst(rst),
        .cfg_we(cfg_we),
        .cfg_tile(cfg_tile),
        .cfg_data(cfg_data),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs)
    );

    always #5 clk = ~clk;

    task check_tile;
        input [23:0] expected;
        input [1:0] address;
        begin
            case (address)
                2'b00:
                    if (dut.u_tile00.cfg_mem === expected)
                        passed = passed + 1;
                    else failed = failed + 1;

                2'b01:
                    if (dut.u_tile01.cfg_mem === expected)
                        passed = passed + 1;
                    else failed = failed + 1;

                2'b10:
                    if (dut.u_tile10.cfg_mem === expected)
                        passed = passed + 1;
                    else failed = failed + 1;

                2'b11:
                    if (dut.u_tile11.cfg_mem === expected)
                        passed = passed + 1;
                    else failed = failed + 1;
            endcase
        end
    endtask

    task configure_one;
        input [1:0] address;
        input [23:0] data;
        begin
            @(negedge clk);
            cfg_tile = address;
            cfg_data = data;
            cfg_we = 1;

            @(negedge clk);
            cfg_we = 0;
            #1;
        end
    endtask

    initial begin

        $dumpfile("fabric/results/tile_isolation_waveform.vcd");
        $dumpvars(0, tile_isolation_tb);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        $display("TILE CONFIGURATION ISOLATION TEST");

        configure_one(2'b00, 24'hE4AAAA);
        check_tile(24'hE4AAAA, 2'b00);
        check_tile(24'h000000, 2'b01);
        check_tile(24'h000000, 2'b10);
        check_tile(24'h000000, 2'b11);

        configure_one(2'b01, 24'hE45555);
        check_tile(24'hE4AAAA, 2'b00);
        check_tile(24'hE45555, 2'b01);
        check_tile(24'h000000, 2'b10);
        check_tile(24'h000000, 2'b11);

        configure_one(2'b10, 24'hE4CCCC);
        check_tile(24'hE4AAAA, 2'b00);
        check_tile(24'hE45555, 2'b01);
        check_tile(24'hE4CCCC, 2'b10);
        check_tile(24'h000000, 2'b11);

        configure_one(2'b11, 24'hE46666);
        check_tile(24'hE4AAAA, 2'b00);
        check_tile(24'hE45555, 2'b01);
        check_tile(24'hE4CCCC, 2'b10);
        check_tile(24'hE46666, 2'b11);

        $display("--------------------------------");
        $display("ISOLATION TEST SUMMARY");
        $display("TOTAL  : %0d", passed + failed);
        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);
        $display("--------------------------------");

        if (failed == 0) begin
            $display("RESULT: ALL ISOLATION TESTS PASSED");
            $finish;
        end else begin
            $display("RESULT: ISOLATION TEST FAILED");
            $fatal(1, "Tile isolation verification failed: %0d failures", failed);
        end
    end

endmodule
