`timescale 1ns/1ps
`default_nettype none

module secure_loader_standalone_tb;

    localparam integer NDATA = 4096;
    localparam integer WORDS = 4098;

    reg clk = 0;
    reg resetn = 0;
    reg por_n = 0;
    reg packet_start = 0;
    reg in_strobe = 0;
    reg [31:0] in_data = 0;

    wire in_ready;
    wire [31:0] cfg_data;
    wire cfg_strobe;
    wire vc_check, vc_commit, vc_cancel;
    wire [31:0] vc_version;
    wire vc_accept, vc_replay;
    wire busy, done, reject, reject_tag, reject_replay;
    wire [2:0] status;
    wire [31:0] last_version;
    wire candidate_valid;

    reg [7:0] bytes [0:NDATA*4-1];
    reg [31:0] expected_words [0:NDATA-1];
    reg [31:0] tag1 [0:1];
    reg [31:0] tag2 [0:1];

    reg [2047:0] bs_file, tag1_file, tag2_file;

    integer i;
    integer errors = 0;
    integer cfg_count = 0;
    integer timeout_count;
    integer test_number = 0;

    always #5 clk = ~clk;

    secure_loader #(.WORDS(WORDS)) dut (
        .clk(clk),
        .resetn(resetn),
        .packet_start(packet_start),
        .in_strobe(in_strobe),
        .in_data(in_data),
        .in_ready(in_ready),
        .cfg_data(cfg_data),
        .cfg_strobe(cfg_strobe),
        .vc_check(vc_check),
        .vc_commit(vc_commit),
        .vc_cancel(vc_cancel),
        .vc_version(vc_version),
        .vc_accept(vc_accept),
        .vc_replay(vc_replay),
        .busy(busy),
        .done(done),
        .reject(reject),
        .reject_tag(reject_tag),
        .reject_replay(reject_replay),
        .status(status)
    );

    version_check vcheck (
        .clk(clk),
        .por_n(por_n),
        .resetn(resetn),
        .check(vc_check),
        .version(vc_version),
        .commit(vc_commit),
        .cancel(vc_cancel),
        .accept(vc_accept),
        .replay(vc_replay),
        .last_version(last_version),
        .candidate_valid(candidate_valid)
    );

    // Check every released configuration word and its order.
    always @(posedge clk) begin
        if (cfg_strobe) begin
            if (cfg_count >= NDATA) begin
                $display("FAIL: extra configuration word");
                errors = errors + 1;
            end
            else if (cfg_data !== expected_words[cfg_count]) begin
                $display("FAIL: word %0d expected=%h got=%h",
                         cfg_count, expected_words[cfg_count], cfg_data);
                errors = errors + 1;
            end
            cfg_count = cfg_count + 1;
        end
    end

    task send_word(input [31:0] w);
        begin
            @(negedge clk);
            while (!in_ready)
                @(negedge clk);

            in_data = w;
            in_strobe = 1'b1;

            @(posedge clk);
            @(negedge clk);
            in_strobe = 1'b0;
        end
    endtask

    // kind: 0=valid, 1=payload corruption,
    //       2=tag corruption, 3=version changed without new tag
    // tagsel: 1=version-1 tag, 2=version-2 tag
    task load_packet(input integer kind,
                     input [31:0] version,
                     input integer tagsel);
        reg [31:0] w;
        reg [31:0] t0, t1;
        integer k;
        begin
            test_number = test_number + 1;
            cfg_count = 0;

            @(negedge clk);
            packet_start = 1'b1;
            @(negedge clk);
            packet_start = 1'b0;

            t0 = (tagsel == 1) ? tag1[0] : tag2[0];
            t1 = (tagsel == 1) ? tag1[1] : tag2[1];

            if (kind == 2)
                t1[0] = ~t1[0];

            w = (kind == 3) ? 32'd3 : version;

            send_word(w);
            send_word(32'd0);

            for (k = 0; k < NDATA; k = k + 1) begin
                w = expected_words[k];

                if (kind == 1 && k == 10)
                    w[0] = ~w[0];

                send_word(w);
            end

            send_word(t0);
            send_word(t1);

            timeout_count = 0;
            while (!done && !reject && timeout_count < 200000) begin
                @(posedge clk);
                timeout_count = timeout_count + 1;
            end

            repeat (3) @(posedge clk);

            if (timeout_count >= 200000) begin
                $display("FAIL: test %0d timeout", test_number);
                errors = errors + 1;
            end
        end
    endtask

    task check_result(
        input [8*60-1:0] test_name,
        input expected_done,
        input expected_tag_reject,
        input expected_replay_reject,
        input integer expected_count
    );
        begin
            if (done === expected_done &&
                reject_tag === expected_tag_reject &&
                reject_replay === expected_replay_reject &&
                cfg_count == expected_count) begin
                $display("PASS: %0s | cfg_words=%0d",
                         test_name, cfg_count);
            end
            else begin
                $display("FAIL: %0s | done=%b tag_reject=%b replay=%b cfg=%0d",
                         test_name, done, reject_tag,
                         reject_replay, cfg_count);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        if (!$value$plusargs("bitstream_hex=%s", bs_file) ||
            !$value$plusargs("tag1_hex=%s", tag1_file) ||
            !$value$plusargs("tag2_hex=%s", tag2_file)) begin
            $display("ERROR: missing plusargs");
            $fatal;
        end

        $readmemh(bs_file, bytes);
        $readmemh(tag1_file, tag1);
        $readmemh(tag2_file, tag2);

        for (i = 0; i < NDATA; i = i + 1)
            expected_words[i] = {
                bytes[4*i], bytes[4*i+1],
                bytes[4*i+2], bytes[4*i+3]
            };

        repeat (5) @(posedge clk);
        @(negedge clk);
        por_n = 1'b1;
        resetn = 1'b1;

        repeat (3) @(posedge clk);

        $display("\n===== SECURE LOADER STANDALONE TESTS =====");

        load_packet(3, 1, 1);
        check_result("Modified version field rejected by authentication",
                     0, 1, 0, 0);

        load_packet(1, 1, 1);
        check_result("Corrupted payload rejected",
                     0, 1, 0, 0);

        load_packet(2, 1, 1);
        check_result("Corrupted authentication tag rejected",
                     0, 1, 0, 0);

        load_packet(0, 1, 1);
        check_result("Authentic version 1 accepted",
                     1, 0, 0, NDATA);

        if (last_version !== 32'd1) begin
            $display("FAIL: committed version should be 1, got %0d",
                     last_version);
            errors = errors + 1;
        end
        else
            $display("PASS: version 1 committed");

        load_packet(0, 1, 1);
        check_result("Replay of version 1 rejected",
                     0, 0, 1, 0);

        load_packet(0, 2, 2);
        check_result("Authentic version 2 upgrade accepted",
                     1, 0, 0, NDATA);

        if (last_version !== 32'd2) begin
            $display("FAIL: committed version should be 2, got %0d",
                     last_version);
            errors = errors + 1;
        end
        else
            $display("PASS: version 2 committed");

        load_packet(0, 1, 1);
        check_result("Old version 1 rejected after upgrade",
                     0, 0, 1, 0);

        $display("-----------------------------------------");
        if (errors == 0) begin
            $display("ALL SECURE LOADER TESTS PASSED");
            $finish;
        end
        else begin
            $display("FAILED: %0d errors", errors);
            $fatal;
        end
    end

endmodule

`resetall
