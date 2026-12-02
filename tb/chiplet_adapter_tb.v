`timescale 1ns/1ps
`default_nettype none

module chiplet_adapter_tb;

    reg clk = 0;
    reg resetn = 0;
    reg cfg_start = 0;
    reg cfg_valid = 0;
    reg [31:0] cfg_data = 0;
    reg fail = 0;

    wire cfg_ready;
    wire cfg_done, cfg_error;
    wire in_strobe;
    wire [31:0] in_data;
    wire sec_ready;
    wire sec_busy, sec_done, sec_reject;
    wire sec_reject_tag, sec_reject_replay;

    chiplet_adapter #(
        .DEPTH_LOG2(3),
        .PKT_WORDS(16)
    ) dut (
        .clk(clk),
        .resetn(resetn),
        .cfg_start(cfg_start),
        .cfg_valid(cfg_valid),
        .cfg_data(cfg_data),
        .cfg_ready(cfg_ready),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .in_strobe(in_strobe),
        .in_data(in_data),
        .sec_ready(sec_ready),
        .sec_busy(sec_busy),
        .sec_done(sec_done),
        .sec_reject(sec_reject),
        .sec_reject_tag(sec_reject_tag),
        .sec_reject_replay(sec_reject_replay)
    );

    sec_mock #(
        .PKT(16),
        .BUSY_CYC(10)
    ) sec (
        .clk(clk),
        .resetn(resetn),
        .packet_start(cfg_start),
        .in_strobe(in_strobe),
        .in_data(in_data),
        .in_ready(sec_ready),
        .fail(fail),
        .busy(sec_busy),
        .done(sec_done),
        .reject(sec_reject),
        .reject_tag(sec_reject_tag),
        .reject_replay(sec_reject_replay)
    );

    always #5 clk = ~clk;

    integer errors = 0;
    integer recv = 0;
    integer total_recv = 0;
    integer expected = 0;

    always @(posedge clk) begin
        if (resetn && in_strobe && sec_ready) begin
            if (in_data !== expected) begin
                $display("FAIL: expected %0d, received %0d",
                         expected, in_data);
                errors = errors + 1;
            end
            expected = expected + 1;
            recv = recv + 1;
            total_recv = total_recv + 1;
        end
    end

    task expect_true;
        input condition;
        input [8*64-1:0] message;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL: %0s", message);
                errors = errors + 1;
            end else begin
                $display("PASS: %0s", message);
            end
        end
    endtask

    task start_packet;
        begin
            @(negedge clk);
            cfg_valid = 0;
            cfg_start = 1;
            @(posedge clk);
            @(negedge clk);
            cfg_start = 0;
            expected = 0;
            recv = 0;
        end
    endtask

    // Source holds valid/data until cfg_ready is observed.
    task send_word;
        input [31:0] word_data;
        begin
            @(negedge clk);
            cfg_data = word_data;
            cfg_valid = 1;

            while (cfg_ready !== 1'b1)
                @(negedge clk);

            @(posedge clk);
            @(negedge clk);
            cfg_valid = 0;
        end
    endtask

    task send_packet;
        input integer count;
        integer k;
        begin
            for (k = 0; k < count; k = k + 1)
                send_word(k);
        end
    endtask

    task wait_status;
        integer timeout;
        begin
            timeout = 0;
            while (!cfg_done && !sec_reject && timeout < 500) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            #1;
            if (timeout >= 500) begin
                $display("FAIL: timeout waiting for status");
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("chiplet_adapter_tb.vcd");
        $dumpvars(0, chiplet_adapter_tb);

        repeat (3) @(posedge clk);
        @(negedge clk);
        resetn = 1;

        // A: slow source writes
        $display("\nTEST A: slow writes");
        start_packet();
        send_packet(16);
        wait_status();
        expect_true(cfg_done, "A: packet completed");
        expect_true(!cfg_error, "A: no error");
        expect_true(recv == 16, "A: all 16 words delivered");

        // B: back-to-back source writes; FIFO must backpressure correctly
        $display("\nTEST B: burst writes with backpressure");
        start_packet();
        send_packet(16);
        wait_status();
        expect_true(cfg_done, "B: packet completed");
        expect_true(!cfg_error, "B: no error");
        expect_true(recv == 16, "B: all 16 words delivered in order");

        // C: extra words are accepted by source but discarded and flagged
        $display("\nTEST C: extra words");
        start_packet();
        send_packet(16);
        send_packet(3);
        wait_status();
        expect_true(cfg_done, "C: original packet completed");
        expect_true(cfg_error, "C: extra words flagged");
        expect_true(recv == 16, "C: only 16 words reached receiver");

        // D: receiver rejects packet
        $display("\nTEST D: receiver rejection");
        fail = 1;
        start_packet();
        send_packet(16);
        wait_status();
        expect_true(cfg_error, "D: rejection reported as error");
        expect_true(!cfg_done, "D: rejected packet not done");

        // E: packet_start must clear status and permit a new packet
        $display("\nTEST E: restart without global reset");
        fail = 0;
        start_packet();
        expect_true(!cfg_error && !cfg_done,
                    "E: packet_start clears previous status");
        send_packet(16);
        wait_status();
        expect_true(cfg_done && !cfg_error,
                    "E: new packet succeeds");
        expect_true(recv == 16,
                    "E: all words delivered after restart");

        if (errors == 0)
            $display("\nPASS: chiplet_adapter handshake tests; total received=%0d",
                     total_recv);
        else
            $display("\nFAIL: chiplet_adapter errors=%0d", errors);

        $finish;
    end

endmodule

`resetall
