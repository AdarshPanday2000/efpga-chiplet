`timescale 1ns/1ps

module lut4_tb;

    reg  [3:0]  in;
    reg  [15:0] cfg;
    wire        out;

    integer mode;
    integer i;
    integer passed;
    integer failed;
    reg expected;

    lut4 dut (
        .in(in),
        .cfg(cfg),
        .out(out)
    );

    // Generate configuration bits for four Boolean functions.
    function [15:0] make_cfg;
        input integer selected_mode;
        integer k;
        reg [3:0] x;
        begin
            make_cfg = 16'b0;
            for (k = 0; k < 16; k = k + 1) begin
                x = k;
                case (selected_mode)
                    0: make_cfg[k] = &x;  // AND
                    1: make_cfg[k] = |x;  // OR
                    2: make_cfg[k] = ^x;  // XOR
                    3: make_cfg[k] = ~(&x); // NAND
                endcase
            end
        end
    endfunction

    initial begin
        $dumpfile("fabric/results/lut4_waveform.vcd");
        $dumpvars(0, lut4_tb);

        passed = 0;
        failed = 0;
        in = 0;
        cfg = 0;

        $display("==================================");
        $display(" 4-INPUT PROGRAMMABLE LUT TEST");
        $display("==================================");

        for (mode = 0; mode < 4; mode = mode + 1) begin
            cfg = make_cfg(mode);

            case (mode)
                0: $display("\nTesting AND function");
                1: $display("\nTesting OR function");
                2: $display("\nTesting XOR function");
                3: $display("\nTesting NAND function");
            endcase

            for (i = 0; i < 16; i = i + 1) begin
                in = i;

                case (mode)
                    0: expected = &in;
                    1: expected = |in;
                    2: expected = ^in;
                    3: expected = ~(&in);
                endcase

                #10;

                if (out === expected) begin
                    passed = passed + 1;
                end else begin
                    failed = failed + 1;
                    $display("FAIL mode=%0d input=%b expected=%b got=%b",
                             mode, in, expected, out);
                end
            end
        end

        $display("\n==================================");
        $display("TOTAL TESTS : %0d", passed + failed);
        $display("PASSED      : %0d", passed);
        $display("FAILED      : %0d", failed);
        $display("==================================");

        if (failed == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TEST FAILED");

        $finish;
    end

endmodule
