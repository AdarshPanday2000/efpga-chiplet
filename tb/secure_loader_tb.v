`timescale 1ns / 1ps
`default_nettype none
module secure_loader_tb;
    localparam integer NDATA = 4096, WORDS = 4098;
    reg CLK = 0, resetn = 1, por_n = 0, in_strobe = 0;
    reg [31:0] in_data = 0;
    reg [27:0] O_top = 0;
    wire [27:0] I_top, T_top, I_gold, oeb_gold, T_gold;
    wire busy, done, reject, reject_tag, reject_replay, cfg_strobe_dbg;
    wire [2:0] status;

    secure_efpga_top #(.WORDS(WORDS)) dut (
        .CLK(CLK), .resetn(resetn), .por_n(por_n), .in_strobe(in_strobe), .in_data(in_data),
        .I_top(I_top), .T_top(T_top), .O_top(O_top),
        .busy(busy), .done(done), .reject(reject),
        .reject_tag(reject_tag), .reject_replay(reject_replay), .status(status), .cfg_strobe_dbg(cfg_strobe_dbg));

    sequential_16bit_en gold (.clk(CLK), .io_out(I_gold), .io_oeb(oeb_gold), .io_in(O_top));
    assign T_gold = ~oeb_gold;

    always #5 CLK = ~CLK;

    reg [7:0]  bitstream [0:NDATA*4-1];
    reg [31:0] tag1 [0:1];
    reg [31:0] tag2 [0:1];
    reg [2047:0] bs_arg, tag1_arg, tag2_arg, wave_arg;
    integer i, t, strobes = 0, errors = 0;
    always @(posedge CLK) if (cfg_strobe_dbg) strobes <= strobes + 1;

    task send_word(input [31:0] w);
        begin
            in_data <= w; in_strobe <= 1; @(posedge CLK); in_strobe <= 0; @(posedge CLK);
        end
    endtask

    // kind: 0 good, 1 payload bit flipped, 2 tag bit flipped, 3 version field altered to 3
    // tagsel: 1 = tag made for version 1, 2 = tag made for version 2
    task load(input integer kind, input [31:0] ver, input integer tagsel);
        reg [31:0] w, t0, t1;
        begin
            resetn = 0; repeat (5) @(posedge CLK); resetn = 1; repeat (5) @(posedge CLK);
            strobes = 0;
            if (status !== 3'd0) begin $display("FAIL: status not IDLE after reset (%0d)", status); errors = errors + 1; end
            t0 = (tagsel == 1) ? tag1[0] : tag2[0];
            t1 = (tagsel == 1) ? tag1[1] : tag2[1];
            if (kind == 2) t1[0] = ~t1[0];
            w = (kind == 3) ? 32'd3 : ver;
            send_word(w);
            send_word(32'd0);
            if (status !== 3'd1) begin $display("FAIL: status not BUSY while receiving (%0d)", status); errors = errors + 1; end
            for (i = 0; i < NDATA; i = i + 1) begin
                w = {bitstream[4*i], bitstream[4*i+1], bitstream[4*i+2], bitstream[4*i+3]};
                if (kind == 1 && i == 10) w[3] = ~w[3];
                send_word(w);
            end
            send_word(t0);
            send_word(t1);
            t = 0;
            while (!done && !reject && t < 200000) begin @(posedge CLK); t = t + 1; end
            repeat (20) @(posedge CLK);
        end
    endtask

    task expect_result(input [8*48-1:0] name, input e_done, input e_rt, input e_rr, input integer e_str);
        begin
            if (done === e_done && reject_tag === e_rt && reject_replay === e_rr && strobes == e_str &&
                status === (e_done ? 3'd2 : e_rt ? 3'd3 : 3'd4))
                $display("PASS: %0s", name);
            else begin
                $display("FAIL: %0s (done=%b reject_tag=%b reject_replay=%b strobes=%0d)",
                         name, done, reject_tag, reject_replay, strobes);
                errors = errors + 1;
            end
        end
    endtask

    task check_fabric;
        integer k;
        begin
            repeat (100) @(posedge CLK);
            O_top = 28'b11; repeat (5) @(posedge CLK);
            O_top = 28'b10;
            for (k = 0; k < 100; k = k + 1) begin
                @(negedge CLK);
                if (I_top !== I_gold || T_top !== T_gold) errors = errors + 1;
            end
            O_top = 0;
            if (errors == 0) $display("PASS: configured fabric matches reference design");
        end
    endtask

    initial begin
        if ($value$plusargs("output_waveform=%s", wave_arg)) begin
            $dumpfile(wave_arg);
            $dumpvars(0, secure_loader_tb.dut.loader);
            $dumpvars(0, secure_loader_tb.dut.vcheck);
        end
        if (!$value$plusargs("bitstream_hex=%s", bs_arg) ||
            !$value$plusargs("tag1_hex=%s", tag1_arg) ||
            !$value$plusargs("tag2_hex=%s", tag2_arg)) begin
            $display("Need +bitstream_hex= +tag1_hex= +tag2_hex="); $fatal;
        end
        $readmemh(bs_arg, bitstream);
        $readmemh(tag1_arg, tag1);
        $readmemh(tag2_arg, tag2);

        repeat (5) @(posedge CLK); por_n = 1;

        load(3, 1, 1); expect_result("version field altered -> tag mismatch", 0, 1, 0, 0);
        load(1, 1, 1); expect_result("payload bit flipped -> tag mismatch", 0, 1, 0, 0);
        load(2, 1, 1); expect_result("tag bit flipped -> tag mismatch", 0, 1, 0, 0);
        load(0, 1, 1); expect_result("authentic v1 accepted", 1, 0, 0, NDATA); check_fabric;
        load(0, 1, 1); expect_result("replay of v1 rejected", 0, 0, 1, 0);
        load(0, 2, 2); expect_result("authentic v2 (upgrade) accepted", 1, 0, 0, NDATA); check_fabric;
        load(0, 1, 1); expect_result("older v1 after v2 rejected", 0, 0, 1, 0);

        if (errors == 0) begin $display("ALL TESTS PASSED"); $finish; end
        else begin $display("%0d ERROR(S)", errors); $fatal; end
    end
endmodule
`resetall
