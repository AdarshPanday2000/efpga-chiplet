`timescale 1ns/1ps
`default_nettype none

module secure_fabric_integration_tb;

    reg clk = 0;
    reg resetn = 0;
    reg por_n = 0;
    reg packet_start = 0;
    reg in_strobe = 0;
    reg [31:0] in_data = 0;
    reg [11:0] ext_inputs = 0;

    wire in_ready;
    wire [3:0] tile_outputs;
    wire busy, done, reject, reject_tag, reject_replay, reject_format;
    wire [2:0] status;
    wire cfg_strobe_dbg;

    reg [31:0] p1 [0:5];
    reg [31:0] p2 [0:5];
    reg [31:0] pbad [0:5];
    reg [31:0] t1 [0:1];
    reg [31:0] t2 [0:1];
    reg [31:0] tbad [0:1];

    integer cfg_count = 0;
    integer errors = 0;
    integer timeout_count;
    integer i;

    always #5 clk = ~clk;

    secure_efpga_top #(.WORDS(6)) dut (
        .CLK(clk),
        .resetn(resetn),
        .por_n(por_n),
        .packet_start(packet_start),
        .in_strobe(in_strobe),
        .in_data(in_data),
        .in_ready(in_ready),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs),
        .busy(busy),
        .done(done),
        .reject(reject),
        .reject_tag(reject_tag),
        .reject_replay(reject_replay),
        .reject_format(reject_format),
        .status(status),
        .cfg_strobe_dbg(cfg_strobe_dbg)
    );

    always @(posedge clk)
        if (cfg_strobe_dbg)
            cfg_count = cfg_count + 1;

    task send_word(input [31:0] w);
        begin
            @(negedge clk);
            while (!in_ready) @(negedge clk);
            in_data = w;
            in_strobe = 1;
            @(negedge clk);
            in_strobe = 0;
        end
    endtask

    task send_packet(input integer which);
        integer k;
        begin
            @(negedge clk);
            packet_start = 1;
            @(negedge clk);
            packet_start = 0;
            cfg_count = 0;

            for (k = 0; k < 6; k = k + 1) begin
                case (which)
                    0: send_word(p1[k]);
                    1: send_word(p2[k]);
                    2: send_word(pbad[k]);
                endcase
            end

            case (which)
                0: begin send_word(t1[0]); send_word(t1[1]); end
                1: begin send_word(t2[0]); send_word(t2[1]); end
                2: begin send_word(tbad[0]); send_word(tbad[1]); end
            endcase

            timeout_count = 0;
            while (!done && !reject && timeout_count < 5000) begin
                @(posedge clk);
                timeout_count = timeout_count + 1;
            end
            repeat (3) @(posedge clk);

            if (timeout_count >= 5000) begin
                $display("FAIL: packet timeout");
                errors = errors + 1;
            end
        end
    endtask

    task check_tiles;
        begin
            if (dut.fabric.u_tile00.cfg_mem !== 24'hE4AAAA ||
                dut.fabric.u_tile01.cfg_mem !== 24'hE45555 ||
                dut.fabric.u_tile10.cfg_mem !== 24'hE4AAAA ||
                dut.fabric.u_tile11.cfg_mem !== 24'hE46666) begin
                $display("FAIL: tile configuration memory mismatch");
                $display("T00=%h T01=%h T10=%h T11=%h",
                    dut.fabric.u_tile00.cfg_mem,
                    dut.fabric.u_tile01.cfg_mem,
                    dut.fabric.u_tile10.cfg_mem,
                    dut.fabric.u_tile11.cfg_mem);
                errors = errors + 1;
            end
            else
                $display("PASS: all four tile configuration memories match");
        end
    endtask

    initial begin
        $readmemh("security/build/tile_v1_packet.hex", p1);
        $readmemh("security/build/tile_v2_packet.hex", p2);
        $readmemh("security/build/tile_bad_v2_packet.hex", pbad);
        $readmemh("security/build/tile_v1_tag.hex", t1);
        $readmemh("security/build/tile_v2_tag.hex", t2);
        $readmemh("security/build/tile_bad_v2_tag.hex", tbad);

        repeat (5) @(negedge clk);
        por_n = 1;
        resetn = 1;

        $display("\n===== SECURE FABRIC INTEGRATION TEST =====");

        // Valid version 1: must configure all four tiles.
        send_packet(0);
        if (done && !reject && cfg_count == 4) begin
            $display("PASS: authenticated v1 released exactly four writes");
            check_tiles();
        end else begin
            $display("FAIL: valid v1 done=%b reject=%b writes=%0d",
                     done, reject, cfg_count);
            errors = errors + 1;
        end

        // Replay version 1: must not write again.
        send_packet(0);
        if (reject_replay && cfg_count == 0)
            $display("PASS: replay rejected; no fabric writes");
        else begin
            $display("FAIL: replay result reject_replay=%b writes=%0d",
                     reject_replay, cfg_count);
            errors = errors + 1;
        end
        check_tiles();

        // Authenticated but malformed v2: must reject before any write.
        send_packet(2);
        if (reject_format && cfg_count == 0)
            $display("PASS: malformed authenticated packet rejected; no writes");
        else begin
            $display("FAIL: format rejection=%b writes=%0d",
                     reject_format, cfg_count);
            errors = errors + 1;
        end
        check_tiles();

        // Valid v2 must still be accepted after malformed candidate cancellation.
        send_packet(1);
        if (done && !reject && cfg_count == 4)
            $display("PASS: valid v2 accepted after malformed packet cancellation");
        else begin
            $display("FAIL: valid v2 done=%b reject=%b writes=%0d",
                     done, reject, cfg_count);
            errors = errors + 1;
        end
        check_tiles();

        if (errors == 0) begin
            $display("\nSECURE FABRIC INTEGRATION: ALL TESTS PASSED");
            $finish;
        end else begin
            $display("\nSECURE FABRIC INTEGRATION: %0d FAILURES", errors);
            $fatal;
        end
    end
endmodule

`resetall
