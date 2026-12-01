`timescale 1ns / 1ps
`default_nettype none

// Testbench: sends versions and checks the answers
module version_check_tb;
    reg         clk     = 0;
    reg         por_n   = 0;   // start in reset
    reg         check   = 0;
    reg  [31:0] version = 0;
    wire        accept, replay;
    integer     errors  = 0;

    // Connect the module being tested
    version_check dut (
        .clk(clk), .por_n(por_n), .check(check),
        .version(version), .accept(accept), .replay(replay)
    );

    // Clock: toggles every 5 ns
    always #5 clk = ~clk;

    // Send one version. want_accept: 1 = should pass, 0 = should block
    task send(input [31:0] v, input want_accept);
        begin
            @(negedge clk);          // change inputs away from the rising edge
            version = v;
            check   = 1;
            @(negedge clk);          // the module has now answered
            check   = 0;
            if (accept === want_accept && replay === !want_accept)
                $display("PASS: version %0d  accept=%b replay=%b", v, accept, replay);
            else begin
                $display("FAIL: version %0d  accept=%b replay=%b", v, accept, replay);
                errors = errors + 1;
            end
            @(negedge clk);          // pulses must be gone after one cycle
            if (accept !== 0 || replay !== 0) begin
                $display("FAIL: pulse lasted too long");
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("vc.vcd");                  // save waveform
        $dumpvars(0, version_check_tb);

        repeat (3) @(negedge clk);
        por_n = 1;                            // release reset

        send(1, 1);
        send(2, 1);
        send(2, 0);
        send(1, 0);
        send(5, 1);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d ERROR(S)", errors);
        $finish;
    end
endmodule

`resetall
