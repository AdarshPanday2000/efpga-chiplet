`timescale 1ns/1ps

module lut4_tile_tb;

    reg clk = 0;
    reg rst = 1;
    reg cfg_we = 0;
    reg [15:0] cfg_data = 0;
    reg [3:0] lut_in = 0;
    wire lut_out;

    integer mode, i;
    integer passed = 0;
    integer failed = 0;
    reg expected;

    always #5 clk = ~clk;

    lut4_tile dut (
        .clk(clk),
        .rst(rst),
        .cfg_we(cfg_we),
        .cfg_data(cfg_data),
        .lut_in(lut_in),
        .lut_out(lut_out)
    );

    function [15:0] make_cfg;
        input integer m;
        integer k;
        reg [3:0] x;
        begin
            make_cfg = 0;
            for (k = 0; k < 16; k = k + 1) begin
                x = k;
                case(m)
                    0: make_cfg[k] = &x;
                    1: make_cfg[k] = |x;
                    2: make_cfg[k] = ^x;
                    3: make_cfg[k] = ~(&x);
                endcase
            end
        end
    endfunction

    initial begin
        $dumpfile("fabric/results/lut4_tile_waveform.vcd");
        $dumpvars(0, lut4_tile_tb);

        repeat(2) @(posedge clk);
        #1 rst = 0;

        for (mode = 0; mode < 4; mode = mode + 1) begin
            @(negedge clk);
            cfg_data = make_cfg(mode);
            cfg_we = 1;

            @(negedge clk);
            cfg_we = 0;

            for (i = 0; i < 16; i = i + 1) begin
                lut_in = i;

                case(mode)
                    0: expected = &lut_in;
                    1: expected = |lut_in;
                    2: expected = ^lut_in;
                    3: expected = ~(&lut_in);
                endcase

                #1;
                if (lut_out === expected)
                    passed = passed + 1;
                else begin
                    failed = failed + 1;
                    $display("FAIL mode=%0d input=%b", mode, lut_in);
                end

                @(negedge clk);
            end
        end

        $display("TILE TESTS: %0d", passed + failed);
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);

        if (failed == 0)
            $display("RESULT: ALL TILE TESTS PASSED");
        else
            $display("RESULT: TILE TEST FAILED");

        $finish;
    end

endmodule
