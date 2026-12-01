`timescale 1ns/1ps
`default_nettype none

module version_check_tb;

    reg clk = 0;
    reg por_n = 0;
    reg resetn = 0;
    reg check = 0;
    reg commit = 0;
    reg cancel = 0;
    reg [31:0] version = 0;

    wire accept, replay;
    wire [31:0] last_version;
    wire candidate_valid;

    integer errors = 0;

    version_check dut (
        .clk(clk),
        .por_n(por_n),
        .resetn(resetn),
        .check(check),
        .version(version),
        .commit(commit),
        .cancel(cancel),
        .accept(accept),
        .replay(replay),
        .last_version(last_version),
        .candidate_valid(candidate_valid)
    );

    always #5 clk = ~clk;

    task check_version(input [31:0] v, input expected_accept);
        begin
            @(negedge clk);
            version = v;
            check = 1;
            @(negedge clk);
            check = 0;

            if (accept !== expected_accept ||
                replay !== !expected_accept) begin
                $display("FAIL: version=%0d accept=%b replay=%b",
                         v, accept, replay);
                errors = errors + 1;
            end else begin
                $display("PASS: version=%0d accept=%b replay=%b",
                         v, accept, replay);
            end
        end
    endtask

    task commit_candidate;
        begin
            @(negedge clk);
            commit = 1;
            @(negedge clk);
            commit = 0;
        end
    endtask

    initial begin
        $dumpfile("version_check_tb.vcd");
        $dumpvars(0, version_check_tb);

        repeat (2) @(negedge clk);
        por_n = 1;
        resetn = 1;

        // Approve version 1, but do not commit it yet.
        check_version(1, 1);

        if (last_version !== 0 || !candidate_valid) begin
            $display("FAIL: candidate was committed too early");
            errors = errors + 1;
        end else
            $display("PASS: candidate approval does not commit version");

        // Commit version 1.
        commit_candidate();

        if (last_version !== 1 || candidate_valid) begin
            $display("FAIL: version 1 commit failed");
            errors = errors + 1;
        end else
            $display("PASS: version 1 committed");

        // Same version must be rejected.
        check_version(1, 0);

        // Approve version 2, then cancel it.
        check_version(2, 1);

        @(negedge clk);
        cancel = 1;
        @(negedge clk);
        cancel = 0;

        if (last_version !== 1 || candidate_valid) begin
            $display("FAIL: cancel changed committed version");
            errors = errors + 1;
        end else
            $display("PASS: cancel preserves committed version");

        // Version 2 can now be approved again and committed.
        check_version(2, 1);
        commit_candidate();

        if (last_version !== 2) begin
            $display("FAIL: version 2 commit failed");
            errors = errors + 1;
        end else
            $display("PASS: version 2 committed");

        // Soft operational reset must preserve committed version.
        @(negedge clk);
        resetn = 0;
        @(negedge clk);
        resetn = 1;

        if (last_version !== 2) begin
            $display("FAIL: operational reset cleared committed version");
            errors = errors + 1;
        end else
            $display("PASS: operational reset preserves committed version");

        // Older version must still be rejected.
        check_version(1, 0);

        if (errors == 0)
            $display("ALL VERSION CHECK TESTS PASSED");
        else
            $fatal(1, "VERSION CHECK ERRORS: %0d", errors);

        $finish;
    end

    initial begin
        #5000;
        $fatal(1, "Version checker timeout");
    end

endmodule

`resetall
