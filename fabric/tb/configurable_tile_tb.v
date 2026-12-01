`timescale 1ns/1ps

module configurable_tile_tb;

    reg clk = 0;
    reg rst = 1;
    reg cfg_we = 0;

    reg [23:0] cfg_data = 0;
    reg [3:0] tile_in = 0;

    wire [3:0] route_out;
    wire lut_out;

    integer c, d, mode, i;
    integer passed = 0;
    integer failed = 0;

    reg [3:0] expected_route;
    reg expected_lut;

    always #5 clk = ~clk;

    configurable_tile dut (
        .clk(clk),
        .rst(rst),
        .cfg_we(cfg_we),
        .cfg_data(cfg_data),
        .tile_in(tile_in),
        .route_out(route_out),
        .lut_out(lut_out)
    );

    function [15:0] make_cfg;
        input integer selected_mode;
        integer k;
        reg [3:0] x;
        begin
            make_cfg = 16'b0;
            for (k = 0; k < 16; k = k + 1) begin
                x = k;
                case (selected_mode)
                    0: make_cfg[k] = &x;
                    1: make_cfg[k] = |x;
                    2: make_cfg[k] = ^x;
                    3: make_cfg[k] = ~(&x);
                endcase
            end
        end
    endfunction

    initial begin
        $dumpfile("fabric/results/configurable_tile_waveform.vcd");
        $dumpvars(0, configurable_tile_tb);

        // Reset configuration memory.
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        // ------------------------------------------------
        // Test 1: Exhaustive switch matrix verification.
        // 256 routing configurations x 16 input patterns.
        // LUT truth table is set to zero for this test.
        // ------------------------------------------------

        $display("TEST 1: SWITCH MATRIX ROUTING");

        for (c = 0; c < 256; c = c + 1) begin
            @(negedge clk);
            cfg_data = {c[7:0], 16'h0000};
            cfg_we = 1;

            @(negedge clk);
            cfg_we = 0;

            for (d = 0; d < 16; d = d + 1) begin
                tile_in = d;
                #1;

                for (i = 0; i < 4; i = i + 1)
                    expected_route[i] =
                        tile_in[(c >> (2*i)) & 2'b11];

                if (route_out === expected_route)
                    passed = passed + 1;
                else begin
                    failed = failed + 1;
                    $display(
                        "ROUTE FAIL cfg=%h in=%h got=%h expected=%h",
                        c, tile_in, route_out, expected_route
                    );
                end
            end
        end

        // ------------------------------------------------
        // Test 2: LUT Boolean functions.
        // Identity routing: each output selects same input.
        // ------------------------------------------------

        $display("TEST 2: LUT BOOLEAN FUNCTIONS");

        for (mode = 0; mode < 4; mode = mode + 1) begin
            @(negedge clk);
            cfg_data = {8'hE4, make_cfg(mode)};
            cfg_we = 1;

            @(negedge clk);
            cfg_we = 0;

            for (i = 0; i < 16; i = i + 1) begin
                tile_in = i;

                case (mode)
                    0: expected_lut = &tile_in;
                    1: expected_lut = |tile_in;
                    2: expected_lut = ^tile_in;
                    3: expected_lut = ~(&tile_in);
                endcase

                #1;

                if (lut_out === expected_lut)
                    passed = passed + 1;
                else begin
                    failed = failed + 1;
                    $display(
                        "LUT FAIL mode=%0d input=%b got=%b expected=%b",
                        mode, tile_in, lut_out, expected_lut
                    );
                end

                @(negedge clk);
            end
        end

        $display("----------------------------------");
        $display("CONFIGURABLE TILE TEST SUMMARY");
        $display("TOTAL  : %0d", passed + failed);
        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);
        $display("----------------------------------");

        if (failed == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TEST FAILED");

        $finish;
    end

endmodule
