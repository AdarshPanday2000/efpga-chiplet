`timescale 1ns/1ps

module switch_matrix_tb;

    reg  [3:0] in;
    reg  [7:0] cfg;
    wire [3:0] out;

    reg [3:0] expected;

    integer c;
    integer d;
    integer i;
    integer passed;
    integer failed;

    switch_matrix dut (
        .in(in),
        .cfg(cfg),
        .out(out)
    );

    initial begin

        passed = 0;
        failed = 0;

        for (c = 0; c < 256; c = c + 1) begin

            for (d = 0; d < 16; d = d + 1) begin

                cfg = c;
                in  = d;

                #1;

                for (i = 0; i < 4; i = i + 1)
                    expected[i] = in[(cfg >> (2*i)) & 2'b11];

                if (out === expected)
                    passed = passed + 1;
                else begin
                    failed = failed + 1;
                    $display(
                        "FAIL cfg=%h in=%h out=%h expected=%h",
                        cfg, in, out, expected
                    );
                end

            end

        end

        $display("==============================");
        $display("SWITCH MATRIX TEST SUMMARY");
        $display("TOTAL  : %0d", passed + failed);
        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);
        $display("==============================");

        if (failed == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TEST FAILED");

        $finish;

    end

endmodule
